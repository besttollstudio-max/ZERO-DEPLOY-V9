import Foundation
import SwiftUI
import UIKit

extension DeployViewModel {
    // MARK: - V10.3: Dynamic macOS Runners (Auto-Sync GitHub) + 1-Tap Hot Switch & Rebuild

    var activeRunnerDisplayLabel: String {
        let clean = iosSelectedRunner.trimmingCharacters(in: .whitespacesAndNewlines)
        if !clean.isEmpty { return clean }
        return "Giữ file (\(iosDetectedRunnerInZip))"
    }

    var runnersSyncStatusText: String {
        guard let dt = runnersLastSyncedAt else {
            return "\(availableMacOSRunners.count) cụm sẵn có"
        }
        let mins = Int(Date().timeIntervalSince(dt) / 60)
        if mins < 1 { return "\(availableMacOSRunners.count) cụm · Vừa cập nhật" }
        if mins < 60 { return "\(availableMacOSRunners.count) cụm · \(mins)p trước" }
        let hrs = mins / 60
        if hrs < 24 { return "\(availableMacOSRunners.count) cụm · \(hrs)g trước" }
        return "\(availableMacOSRunners.count) cụm · GitHub live"
    }

    func loadCachedMacOSRunners() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsCachedRunnersKey),
           let decoded = try? JSONDecoder().decode([MacOSRunnerItem].self, from: data),
           !decoded.isEmpty {
            availableMacOSRunners = decoded
        } else {
            availableMacOSRunners = MacOSRunnerItem.defaults
        }
        let ts = UserDefaults.standard.double(forKey: Self.defaultsRunnersSyncTsKey)
        if ts > 0 {
            runnersLastSyncedAt = Date(timeIntervalSince1970: ts)
        }
    }

    func selectIOSRunnerLabel(_ raw: String) {
        let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        ZeroHaptics.selection()
        iosSelectedRunner = clean
        UserDefaults.standard.set(clean, forKey: Self.defaultsSelectedRunnerKey)
    }

    func refreshAvailableMacOSRunnersIfStale() {
        if let last = runnersLastSyncedAt, Date().timeIntervalSince(last) < 6 * 3600 {
            return
        }
        refreshAvailableMacOSRunners(silent: true)
    }

    func refreshAvailableMacOSRunners(silent: Bool = false) {
        guard let acc = activeAccount else {
            if !silent {
                showToast("Đăng nhập GitHub Token trước để quét cụm mới", kind: .info)
            }
            return
        }
        guard !isRefreshingRunners else { return }
        isRefreshingRunners = true
        if !silent { ZeroHaptics.light() }
        let token = acc.token

        Task { [weak self] in
            let res = await GitHubAPIClient.shared.fetchAvailableMacOSRunners(token: token)
            guard let self else { return }
            self.isRefreshingRunners = false

            switch res {
            case .success(let liveItems):
                let prevIDs = Set(self.availableMacOSRunners.map(\.id))
                let newlyAdded = liveItems.filter { !prevIDs.contains($0.id) }
                withAnimation(.easeOut(duration: 0.2)) {
                    self.availableMacOSRunners = liveItems
                    self.runnersLastSyncedAt = Date()
                }
                if let encoded = try? JSONEncoder().encode(liveItems) {
                    UserDefaults.standard.set(encoded, forKey: Self.defaultsCachedRunnersKey)
                    UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.defaultsRunnersSyncTsKey)
                }
                if !silent {
                    ZeroHaptics.success()
                    if !newlyAdded.isEmpty {
                        let names = newlyAdded.map(\.id).joined(separator: ", ")
                        self.showToast("✓ Phát hiện cụm mới: \(names)!", kind: .ok, duration: 3.4)
                    } else {
                        self.showToast("✓ Đã đồng bộ \(liveItems.count) cụm macOS đang hoạt động", kind: .ok, duration: 2.4)
                    }
                }
            case .failure(let err):
                if !silent {
                    ZeroHaptics.error()
                    self.showToast(err.message, kind: .error, duration: 3.0)
                }
            }
        }
    }

    /// Sửa nóng dòng `runs-on:` trong `.github/workflows/` ngay trên GitHub rồi tự kích hoạt & theo dõi phiên đúc mới (khỏi cần đẩy lại .zip!)
    func switchRunnerAndRebuildOnGitHub(to explicitRunner: String? = nil) {
        guard let acc = activeAccount else {
            showAccountManager = true
            return
        }
        guard let repo = iosSelectedRepo else {
            ZeroHaptics.error()
            showToast("Chọn kho GitHub iOS trước", kind: .error)
            return
        }
        guard !isBuildingIPA && !isSwitchingRunner else {
            showToast("Đang có phiên chạy — dừng trước rồi đổi cụm nhé", kind: .info)
            return
        }

        let chosenRunner = (explicitRunner ?? iosSelectedRunner)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !chosenRunner.isEmpty else {
            ZeroHaptics.error()
            showToast("Chọn một cụm cụ thể (vd: macos-15) trước khi Đổi & Đúc", kind: .error, duration: 3.0)
            return
        }

        selectIOSRunnerLabel(chosenRunner)

        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            ipaSubTab = .build
        }

        isSwitchingRunner = true
        isBuildingIPA = true
        iosProgress = 0.08
        iosElapsedSec = 0
        iosStatusLabel = "Đang chuyển cụm sang \(chosenRunner) trên GitHub..."
        iosLogs = []
        clearActionLogsCard()
        appendIOSLog("🔄 Chuyển cụm máy ảo kho \(repo.name) -> \(chosenRunner)...", level: .info)
        ZeroHaptics.medium()

        let startDate = Date()
        activeBuildStartDate = startDate
        activeBuildRepo = repo
        activeBuildRunId = nil
        activeBuildCommitSha = nil
        startIOSTimer(from: startDate)

        let token = acc.token
        let branch = repo.defaultBranch
        let injectConc = iosInjectConcurrency

        iosBuildTask?.cancel()
        iosBuildTask = Task { [weak self] in
            let listRes = await GitHubAPIClient.shared.listContents(
                token: token,
                owner: repo.owner,
                repo: repo.name,
                path: ".github/workflows",
                branch: branch
            )
            guard let self, !Task.isCancelled else { return }

            var workflowPath = ".github/workflows/build-ipa.yml"
            if case .success(let items) = listRes {
                let ymls = items.filter {
                    !$0.isDirectory && ($0.name.lowercased().hasSuffix(".yml") || $0.name.lowercased().hasSuffix(".yaml"))
                }
                if let picked = ymls.first(where: { $0.name.lowercased().contains("ipa") || $0.name.lowercased().contains("build") }) ?? ymls.first {
                    workflowPath = picked.path
                }
            }

            let fileRes = await GitHubAPIClient.shared.getFileTextAndSha(
                token: token,
                owner: repo.owner,
                repo: repo.name,
                path: workflowPath,
                branch: branch
            )
            guard !Task.isCancelled else { return }

            switch fileRes {
            case .failure(let err):
                self.isSwitchingRunner = false
                self.finishIOSBuildWithError("Không đọc được \(workflowPath): \(err.message)")
                return

            case .success(let payload):
                let patched = TurboBuildOptimizer.replaceRunnerInWorkflowText(
                    payload.text,
                    runnerName: chosenRunner,
                    ensureConcurrency: injectConc
                )

                if !patched.changed {
                    self.isSwitchingRunner = false
                    self.appendIOSLog("Kho đã dùng sẵn \(chosenRunner) — Đang kích hoạt chạy lại...", level: .ok)
                    let runsRes = await GitHubAPIClient.shared.listWorkflowRuns(token: token, owner: repo.owner, repo: repo.name)
                    if case .success(let runs) = runsRes, let latest = runs.first {
                        let rerunRes = await GitHubAPIClient.shared.rerunWorkflowRun(token: token, owner: repo.owner, repo: repo.name, runId: latest.id)
                        if case .failure(let err) = rerunRes {
                            self.finishIOSBuildWithError(err.message)
                            return
                        }
                        self.iosProgress = 0.34
                        self.iosStatusLabel = "Đã kích hoạt lại trên \(chosenRunner)..."
                        try? await Task.sleep(nanoseconds: 3_500_000_000)
                        guard !Task.isCancelled else { return }
                        await self.watchAndFetchIPA(token: token, repo: repo, targetCommitSha: nil, resumeRunId: latest.id)
                    } else {
                        self.finishIOSBuildWithError("Chưa có phiên nào để chạy lại trên \(chosenRunner)")
                    }
                    return
                }

                self.iosProgress = 0.24
                self.appendIOSLog("Đang lưu \(workflowPath) (runs-on: \(chosenRunner))...", level: .info)
                let saveRes = await GitHubAPIClient.shared.saveFileText(
                    token: token,
                    owner: repo.owner,
                    repo: repo.name,
                    path: workflowPath,
                    branch: branch,
                    content: patched.updated,
                    sha: payload.sha,
                    commitMessage: "Switch macOS runner to \(chosenRunner) via ZERO DEPLOY v10"
                )
                guard !Task.isCancelled else { return }
                self.isSwitchingRunner = false

                switch saveRes {
                case .failure(let err):
                    self.finishIOSBuildWithError(err.message)
                    return
                case .success:
                    self.iosDetectedRunnerInZip = chosenRunner
                    self.iosProgress = 0.34
                    self.iosStatusLabel = "Đã đổi sang \(chosenRunner) · Chờ máy ảo..."
                    self.appendIOSLog("✓ Đã đổi cụm sang \(chosenRunner) — Chờ GitHub Actions nhận lệnh...", level: .ok)
                    var newestSha: String? = nil
                    if case .success(let commits) = await GitHubAPIClient.shared.listCommits(token: token, owner: repo.owner, repo: repo.name, branch: branch) {
                        newestSha = commits.first?.sha
                    }
                    self.activeBuildCommitSha = newestSha
                    await self.watchAndFetchIPA(token: token, repo: repo, targetCommitSha: newestSha, resumeRunId: nil)
                }
            }
        }
    }

    func inspectRunDeeply(runId explicitRunId: Int? = nil, switchToInspectTab: Bool = true) {
        guard let acc = activeAccount else {
            showAccountManager = true
            return
        }
        guard let repo = iosSelectedRepo else {
            ZeroHaptics.error()
            showToast("Chọn kho GitHub iOS trước", kind: .error)
            return
        }
        guard !isFetchingDiagnostics else { return }

        if switchToInspectTab {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                ipaSubTab = .inspect
            }
        }
        isFetchingDiagnostics = true
        ZeroHaptics.light()

        Task { [weak self] in
            guard let self else { return }
            var targetId = explicitRunId ?? self.latestActionRunId
            if targetId == nil {
                let runsRes = await GitHubAPIClient.shared.listWorkflowRuns(token: acc.token, owner: repo.owner, repo: repo.name)
                if case .success(let runs) = runsRes {
                    self.recentWorkflowRuns = Array(runs.prefix(15))
                    targetId = runs.first?.id
                }
            }
            guard let rid = targetId else {
                self.isFetchingDiagnostics = false
                self.showToast("Chưa có phiên Actions nào trên kho \(repo.name)", kind: .info)
                return
            }

            await self.fetchDiagnosticsForRun(token: acc.token, repo: repo, runId: rid)
            if self.runDiagnostics?.status == "completed" {
                await self.downloadAndAnalyzeLogs(token: acc.token, repo: repo, runId: rid, isAutoFromFailure: false)
            }
            self.isFetchingDiagnostics = false
        }
    }

    func fetchDiagnosticsForRun(token: String, repo: GitHubRepo, runId: Int) async {
        let diagRes = await GitHubAPIClient.shared.fetchRunDiagnostics(
            token: token,
            owner: repo.owner,
            repo: repo.name,
            runId: runId
        )
        switch diagRes {
        case .success(let snap):
            self.runDiagnostics = snap
            self.latestActionRunId = snap.runId
            self.latestActionRunRepo = snap.repoFullName
            if !snap.annotations.isEmpty {
                self.appendIOSLog("🔍 GitHub Annotations: \(snap.quickVietnameseDiagnosis)", level: .warn)
            }
        case .failure(let err):
            self.appendIOSLog("Không đọc được Jobs/Annotations #\(runId): \(err.message)", level: .warn)
        }
    }

    func copyAIBugReport() {
        var lines: [String] = []
        let repoName = runDiagnostics?.repoFullName ?? iosSelectedRepo?.fullName ?? latestActionRunRepo
        let branch = iosSelectedRepo?.defaultBranch ?? "main"
        let isPriv = iosSelectedRepo?.isPrivate == true ? "Private" : "Public"
        let runId = runDiagnostics?.runId ?? latestActionRunId ?? 0

        lines.append("=== ZERO DEPLOY v10 · BÁO LỖI BUILD GỬI AI ===")
        lines.append("Kho: \(repoName) (\(branch) · \(isPriv))")
        lines.append("Run ID: #\(runId)")
        if let diag = runDiagnostics {
            lines.append("Workflow: \(diag.runName) · Commit: \(String(diag.headSha.prefix(7)))")
            lines.append("Trạng thái: \(diag.status) / \(diag.conclusion.isEmpty ? "-" : diag.conclusion) · Lúc: \(diag.createdAt)")
            lines.append("Chẩn đoán nhanh: \(diag.quickVietnameseDiagnosis)")
        }
        lines.append("Runner cấu hình: \(activeRunnerDisplayLabel)")

        if let diag = runDiagnostics, !diag.jobs.isEmpty {
            lines.append("")
            lines.append("--- JOBS & STEPS ---")
            for job in diag.jobs {
                lines.append("Job: \(job.name) [\(job.status)/\(job.conclusion)] · Runner: \(job.labelsText)")
                for step in job.steps {
                    let mark = step.conclusion == "success" ? "OK" : (step.conclusion.isEmpty ? step.status : step.conclusion.uppercased())
                    lines.append("  \(step.number). [\(mark)] \(step.name)")
                }
            }
        }

        if let diag = runDiagnostics, !diag.annotations.isEmpty {
            lines.append("")
            lines.append("--- GITHUB ANNOTATIONS (\(diag.annotations.count)) ---")
            for ann in diag.annotations {
                let loc = ann.path.isEmpty ? "" : " (\(ann.path):\(ann.startLine))"
                lines.append("[\(ann.level.uppercased())] \(ann.jobName)\(loc): \(ann.message)")
            }
        }

        if !extractedErrorLines.isEmpty {
            lines.append("")
            lines.append("--- LOG LỖI TRÍCH XUẤT (\(extractedErrorLines.count) dòng) ---")
            lines.append(contentsOf: extractedErrorLines.prefix(40))
        } else if !fullBuildLogText.isEmpty {
            lines.append("")
            lines.append("--- ĐOẠN LOG CUỐI ---")
            let tail = fullBuildLogText.components(separatedBy: .newlines).suffix(30)
            lines.append(contentsOf: tail)
        } else {
            lines.append("")
            lines.append("--- LOG ---")
            lines.append("(Không có tệp .txt log — khả năng cao job chưa kịp nhận máy ảo macOS)")
        }

        UIPasteboard.general.string = lines.joined(separator: "\n")
        ZeroHaptics.success()
        showToast("✓ Đã copy trọn bộ Báo Lỗi Gửi AI — Dán phát ăn ngay!", kind: .ok, duration: 3.0)
    }

    func cleanStuckGitHubQueue(for explicitRepo: GitHubRepo? = nil) {
        guard let acc = activeAccount else {
            showAccountManager = true
            return
        }
        guard let repo = explicitRepo ?? iosSelectedRepo else {
            showToast("Chọn kho GitHub trước khi dọn Queue", kind: .error)
            return
        }
        guard !isCleaningCloudQueue else { return }
        isCleaningCloudQueue = true
        ZeroHaptics.medium()

        Task { [weak self] in
            guard let self else { return }
            let runsRes = await GitHubAPIClient.shared.listWorkflowRuns(token: acc.token, owner: repo.owner, repo: repo.name)
            guard case .success(let runs) = runsRes else {
                self.isCleaningCloudQueue = false
                if case .failure(let err) = runsRes {
                    ZeroHaptics.error()
                    self.showToast(err.message, kind: .error)
                }
                return
            }

            let activeRuns = runs.filter { $0.status != "completed" }
            if activeRuns.isEmpty {
                self.isCleaningCloudQueue = false
                ZeroHaptics.success()
                self.showToast("✓ Hàng chờ kho \(repo.name) đã sạch bóng!", kind: .ok)
                return
            }

            var cancelledCount = 0
            for run in activeRuns {
                if case .success = await GitHubAPIClient.shared.cancelWorkflowRun(token: acc.token, owner: repo.owner, repo: repo.name, runId: run.id) {
                    cancelledCount += 1
                }
            }

            self.isCleaningCloudQueue = false
            self.recentWorkflowRuns = Array(runs.prefix(15))
            ZeroHaptics.success()
            self.showToast("✓ Đã hủy \(cancelledCount)/\(activeRuns.count) phiên đang treo trên \(repo.name)", kind: .ok, duration: 3.2)
            self.loadRecentWorkflowRuns()
        }
    }

    func cleanOldGitHubArtifacts(for explicitRepo: GitHubRepo? = nil, keepLatest: Int = 1) {
        guard let acc = activeAccount else {
            showAccountManager = true
            return
        }
        guard let repo = explicitRepo ?? iosSelectedRepo else {
            showToast("Chọn kho GitHub trước", kind: .error)
            return
        }
        guard !isCleaningCloudArtifacts else { return }
        isCleaningCloudArtifacts = true
        ZeroHaptics.medium()

        Task { [weak self] in
            guard let self else { return }
            let res = await GitHubAPIClient.shared.listRepoArtifacts(token: acc.token, owner: repo.owner, repo: repo.name)
            guard case .success(let arts) = res else {
                self.isCleaningCloudArtifacts = false
                if case .failure(let err) = res {
                    ZeroHaptics.error()
                    self.showToast(err.message, kind: .error)
                }
                return
            }

            let toDelete = Array(arts.dropFirst(max(0, keepLatest)))
            if toDelete.isEmpty {
                self.isCleaningCloudArtifacts = false
                self.repoArtifactsCount = arts.count
                self.repoArtifactsTotalBytes = arts.reduce(0) { $0 + $1.sizeInBytes }
                ZeroHaptics.success()
                self.showToast("✓ Không có Artifact thừa để dọn trên \(repo.name)", kind: .ok)
                return
            }

            var deleted = 0
            var freedBytes = 0
            for art in toDelete {
                if case .success = await GitHubAPIClient.shared.deleteRepoArtifact(token: acc.token, owner: repo.owner, repo: repo.name, artifactId: art.id) {
                    deleted += 1
                    freedBytes += art.sizeInBytes
                }
            }

            self.isCleaningCloudArtifacts = false
            self.repoArtifactsCount = max(0, arts.count - deleted)
            self.repoArtifactsTotalBytes = max(0, arts.reduce(0) { $0 + $1.sizeInBytes } - freedBytes)
            ZeroHaptics.success()
            self.showToast("✓ Đã dọn \(deleted) Artifact cũ (\(ByteFormatter.format(freedBytes))) trên Cloud!", kind: .ok, duration: 3.2)
        }
    }

    func effectiveExplorerBranch(for repo: GitHubRepo) -> String {
        explorerSelectedBranch.isEmpty ? repo.defaultBranch : explorerSelectedBranch
    }

    func loadExplorerBranchesAndMeta() {
        guard let acc = activeAccount, let repo = explorerRepo else { return }
        let br = effectiveExplorerBranch(for: repo)
        isLoadingCommits = true

        Task { [weak self] in
            async let brReq = GitHubAPIClient.shared.listBranches(token: acc.token, owner: repo.owner, repo: repo.name)
            async let cmReq = GitHubAPIClient.shared.listCommits(token: acc.token, owner: repo.owner, repo: repo.name, branch: br)
            async let artReq = GitHubAPIClient.shared.listRepoArtifacts(token: acc.token, owner: repo.owner, repo: repo.name)
            let (brRes, cmRes, artRes) = await (brReq, cmReq, artReq)

            guard let self, self.explorerRepoFullName == repo.fullName else { return }
            self.isLoadingCommits = false

            if case .success(let branches) = brRes { self.explorerBranches = branches }
            if case .success(let commits) = cmRes { self.explorerCommits = commits }
            if case .success(let arts) = artRes {
                self.repoArtifactsCount = arts.count
                self.repoArtifactsTotalBytes = arts.reduce(0) { $0 + $1.sizeInBytes }
            }
        }
    }

    func switchExplorerBranch(_ branchName: String) {
        ZeroHaptics.selection()
        explorerSelectedBranch = branchName
        explorerPath = ""
        loadExplorerContents()
        loadExplorerBranchesAndMeta()
        showToast("✓ Đang xem nhánh \(branchName)", kind: .ok, duration: 1.8)
    }

    func openExplorerFileForEditing(_ item: GitHubContentItem) {
        guard let acc = activeAccount, let repo = explorerRepo, !item.isDirectory else { return }
        guard !isOpeningEditorFile else { return }

        let ext = (item.name as NSString).pathExtension.lowercased()
        let binaryExts: Set<String> = ["png", "jpg", "jpeg", "gif", "webp", "heic", "ipa", "zip", "pdf", "mp4", "mov", "ttf", "otf", "ico"]
        if binaryExts.contains(ext) {
            showToast("Tệp nhị phân (.\(ext)) — bấm nút tải xuống để xem", kind: .info)
            return
        }

        isOpeningEditorFile = true
        let br = effectiveExplorerBranch(for: repo)
        ZeroHaptics.light()

        Task { [weak self] in
            let res = await GitHubAPIClient.shared.getFileTextAndSha(
                token: acc.token,
                owner: repo.owner,
                repo: repo.name,
                path: item.path,
                branch: br
            )
            guard let self else { return }
            self.isOpeningEditorFile = false

            switch res {
            case .success(let payload):
                self.editingGitHubFile = EditableGitHubFile(
                    owner: repo.owner,
                    repoName: repo.name,
                    repoFullName: repo.fullName,
                    branch: br,
                    path: item.path,
                    sha: payload.sha,
                    content: payload.text
                )
            case .failure(let err):
                ZeroHaptics.error()
                self.showToast(err.message, kind: .error, duration: 3.4)
            }
        }
    }

    func openNewFileEditor(fileName: String) {
        guard let repo = explorerRepo else { return }
        let cleanName = fileName.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !cleanName.isEmpty else {
            showToast("Nhập tên tệp mới (vd: requirements.txt)", kind: .error)
            return
        }
        let fullPath = explorerPath.isEmpty ? cleanName : "\(explorerPath)/\(cleanName)"
        let br = effectiveExplorerBranch(for: repo)
        ZeroHaptics.light()
        editingGitHubFile = EditableGitHubFile(
            owner: repo.owner,
            repoName: repo.name,
            repoFullName: repo.fullName,
            branch: br,
            path: fullPath,
            sha: nil,
            content: ""
        )
    }

    func saveEditedGitHubFile(_ file: EditableGitHubFile, commitMessage: String, onDone: @escaping () -> Void) {
        guard let acc = activeAccount else { return }
        guard !isSavingEditorFile else { return }
        isSavingEditorFile = true
        ZeroHaptics.medium()

        Task { [weak self] in
            let res = await GitHubAPIClient.shared.saveFileText(
                token: acc.token,
                owner: file.owner,
                repo: file.repoName,
                path: file.path,
                branch: file.branch,
                content: file.content,
                sha: file.sha,
                commitMessage: commitMessage
            )
            guard let self else { return }
            self.isSavingEditorFile = false

            switch res {
            case .success:
                ZeroHaptics.success()
                self.showToast("✓ Đã lưu & commit \(file.fileName) lên \(file.branch)!", kind: .ok, duration: 3.0)
                self.loadExplorerContents()
                self.loadExplorerBranchesAndMeta()
                onDone()
            case .failure(let err):
                ZeroHaptics.error()
                self.showToast(err.message, kind: .error, duration: 3.8)
            }
        }
    }

    func redeployRenderClearCache() {
        guard let key = DeployKeychain.loadRenderApiKey(),
              let svc = selectedRenderService,
              !isMutatingRender else { return }
        isMutatingRender = true
        ZeroHaptics.medium()

        Task { [weak self] in
            let res = await RenderAPIClient.shared.triggerDeployWithCacheOption(
                apiKey: key,
                serviceId: svc.id,
                clearCache: true
            )
            guard let self else { return }
            self.isMutatingRender = false
            switch res {
            case .success:
                ZeroHaptics.success()
                self.renderDeployStatus = "build_in_progress"
                self.showToast("✓ Đã xóa Cache & kích hoạt Build sạch \(svc.name)!", kind: .ok, duration: 3.2)
                self.loadRenderDeploysAndConfig(silent: true)
            case .failure(let err):
                ZeroHaptics.error()
                self.showToast(err.message, kind: .error)
            }
        }
    }

    func loadRenderDeploysAndConfig(silent: Bool = false) {
        guard let key = DeployKeychain.loadRenderApiKey(),
              let svc = selectedRenderService else { return }
        let targetId = svc.id
        isLoadingRenderDeploys = true
        isLoadingRenderConfig = true

        Task { [weak self] in
            async let depReq = RenderAPIClient.shared.listDeploys(apiKey: key, serviceId: targetId, limit: 10)
            async let cfgReq = RenderAPIClient.shared.getServiceConfig(apiKey: key, serviceId: targetId)
            let (depRes, cfgRes) = await (depReq, cfgReq)

            guard let self, self.selectedRenderServiceId == targetId else { return }
            self.isLoadingRenderDeploys = false
            self.isLoadingRenderConfig = false

            if case .success(let deps) = depRes {
                self.renderDeploys = deps
            } else if !silent, case .failure(let err) = depRes {
                self.showToast(err.message, kind: .error)
            }

            if case .success(let cfg) = cfgRes {
                self.renderServiceConfig = cfg
            }
        }
    }

    func saveRenderServiceConfig(
        branch: String,
        buildCommand: String,
        startCommand: String,
        autoDeploy: Bool,
        onDone: @escaping () -> Void
    ) {
        guard let key = DeployKeychain.loadRenderApiKey(),
              let svc = selectedRenderService,
              !isMutatingRender else { return }
        isMutatingRender = true
        ZeroHaptics.medium()

        Task { [weak self] in
            let res = await RenderAPIClient.shared.updateServiceConfig(
                apiKey: key,
                serviceId: svc.id,
                branch: branch,
                buildCommand: buildCommand,
                startCommand: startCommand,
                autoDeploy: autoDeploy
            )
            guard let self else { return }
            self.isMutatingRender = false
            switch res {
            case .success:
                ZeroHaptics.success()
                self.showToast("✓ Đã cập nhật cấu hình \(svc.name)!", kind: .ok, duration: 2.8)
                self.loadRenderDeploysAndConfig(silent: true)
                onDone()
            case .failure(let err):
                ZeroHaptics.error()
                self.showToast(err.message, kind: .error, duration: 3.6)
            }
        }
    }

    func copyRenderLogsForAI(errorsOnly: Bool = false) {
        guard let svc = selectedRenderService else {
            showToast("Chưa chọn dịch vụ Render", kind: .info)
            return
        }
        let pool = errorsOnly ? renderLogs.filter { $0.isError } : renderLogs
        let chosen = pool.isEmpty ? renderLogs : pool

        var lines: [String] = []
        lines.append("=== ZERO DEPLOY v10 · RENDER LOGS GỬI AI ===")
        lines.append("Service: \(svc.name) (\(svc.region) · \(svc.plan))")
        lines.append("URL: \(svc.url)")
        lines.append("Branch: \(svc.branch) · Deploy mới nhất: \(renderDeployStatus)")
        if let cfg = renderServiceConfig {
            lines.append("Build: \(cfg.buildCommand)")
            lines.append("Start: \(cfg.startCommand)")
        }
        lines.append("")
        lines.append("--- LOGS (\(chosen.count) dòng) ---")
        if chosen.isEmpty {
            lines.append("(Chưa tải log — hãy bấm Tải lại Logs)")
        } else {
            for e in chosen.prefix(45) {
                let prefix = e.shortTime.isEmpty ? "" : "[\(e.shortTime)] "
                lines.append("\(prefix)\(e.message)")
            }
        }
        UIPasteboard.general.string = lines.joined(separator: "\n")
        ZeroHaptics.success()
        showToast("✓ Đã copy Logs Render gửi AI!", kind: .ok, duration: 2.8)
    }

    func loadNeonQuotaAndBranches(silent: Bool = false) {
        guard let key = DeployKeychain.loadNeonApiKey(),
              let proj = selectedNeonProject else { return }
        let targetId = proj.id
        isLoadingNeonExtras = true

        Task { [weak self] in
            async let qReq = NeonAPIClient.shared.fetchProjectQuota(apiKey: key, projectId: targetId)
            async let bReq = NeonAPIClient.shared.listBranches(apiKey: key, projectId: targetId)
            let (qRes, bRes) = await (qReq, bReq)

            guard let self, self.selectedNeonProjectId == targetId else { return }
            self.isLoadingNeonExtras = false

            if case .success(let q) = qRes { self.neonQuota = q }
            if case .success(let brs) = bRes {
                self.neonBranches = brs
            } else if !silent, case .failure(let err) = bRes {
                self.showToast(err.message, kind: .error)
            }
        }
    }

    func createNeonBranch(name: String, onDone: @escaping () -> Void) {
        guard let key = DeployKeychain.loadNeonApiKey(),
              let proj = selectedNeonProject,
              !isMutatingNeon else { return }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else {
            ZeroHaptics.error()
            showToast("Tên nhánh Neon tối thiểu 2 ký tự", kind: .error)
            return
        }
        isMutatingNeon = true
        ZeroHaptics.medium()

        Task { [weak self] in
            let res = await NeonAPIClient.shared.createBranch(apiKey: key, projectId: proj.id, name: clean)
            guard let self else { return }
            self.isMutatingNeon = false
            switch res {
            case .success(let br):
                withAnimation(.easeOut(duration: 0.2)) {
                    self.neonBranches.append(br)
                }
                ZeroHaptics.success()
                self.showToast("✓ Đã tạo nhánh backup '\(br.name)'!", kind: .ok)
                onDone()
            case .failure(let err):
                ZeroHaptics.error()
                self.showToast(err.message, kind: .error)
            }
        }
    }

    func deleteNeonBranch(_ branch: NeonBranchItem) {
        guard !safeDeleteLockEnabled else {
            ZeroHaptics.error()
            showToast("🔒 Mở Khóa Xóa An Toàn ở góc trên để xóa nhánh", kind: .info)
            return
        }
        guard !branch.isDefault && !branch.isPrimary else {
            ZeroHaptics.error()
            showToast("Không thể xóa nhánh mặc định của Neon DB", kind: .error)
            return
        }
        guard let key = DeployKeychain.loadNeonApiKey(),
              let proj = selectedNeonProject,
              !isMutatingNeon else { return }
        isMutatingNeon = true
        ZeroHaptics.medium()

        Task { [weak self] in
            let res = await NeonAPIClient.shared.deleteBranch(apiKey: key, projectId: proj.id, branchId: branch.id)
            guard let self else { return }
            self.isMutatingNeon = false
            switch res {
            case .success:
                withAnimation(.easeOut(duration: 0.2)) {
                    self.neonBranches.removeAll { $0.id == branch.id }
                }
                ZeroHaptics.success()
                self.showToast("✓ Đã xóa nhánh '\(branch.name)'", kind: .info)
            case .failure(let err):
                ZeroHaptics.error()
                self.showToast(err.message, kind: .error)
            }
        }
    }
}
