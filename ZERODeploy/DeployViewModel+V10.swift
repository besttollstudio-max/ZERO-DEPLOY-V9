import Foundation
import SwiftUI
import UIKit

extension DeployViewModel {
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
        lines.append("Runner cấu hình: \(iosRunnerOption == .keepFromZip ? iosDetectedRunnerInZip : iosRunnerOption.rawValue)")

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
