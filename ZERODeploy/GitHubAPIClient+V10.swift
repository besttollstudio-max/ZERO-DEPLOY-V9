import Foundation

extension GitHubAPIClient {
    func listRunJobs(token: String, owner: String, repo: String, runId: Int) async -> Result<[GitHubActionJob], GitHubAPIError> {
        let res = await jsonRequest(
            token: token,
            method: "GET",
            path: "/repos/\(owner)/\(repo)/actions/runs/\(runId)/jobs?per_page=30",
            retries: 2
        )
        guard res.code == 200,
              let dict = res.json as? [String: Any],
              let arr = dict["jobs"] as? [[String: Any]] else {
            return .failure(GitHubAPIError(statusCode: res.code, message: extractMessage(res.json, fallback: "Không tải được danh sách Jobs")))
        }
        return .success(arr.compactMap { GitHubActionJob.parse($0) })
    }

    func listCheckRunAnnotations(token: String, owner: String, repo: String, checkRunId: Int, jobName: String) async -> [GitHubCheckAnnotation] {
        let res = await jsonRequest(
            token: token,
            method: "GET",
            path: "/repos/\(owner)/\(repo)/check-runs/\(checkRunId)/annotations?per_page=50",
            retries: 1
        )
        guard res.code == 200, let arr = res.json as? [[String: Any]] else {
            return []
        }
        return arr.enumerated().compactMap { GitHubCheckAnnotation.parse($0.element, jobName: jobName, idx: $0.offset) }
    }

    func fetchRunDiagnostics(token: String, owner: String, repo: String, runId: Int) async -> Result<RunDiagnosticSnapshot, GitHubAPIError> {
        async let runReq = getWorkflowRun(token: token, owner: owner, repo: repo, runId: runId)
        async let jobsReq = listRunJobs(token: token, owner: owner, repo: repo, runId: runId)
        let (runRes, jobsRes) = await (runReq, jobsReq)

        let run: GitHubWorkflowRun
        switch runRes {
        case .success(let r): run = r
        case .failure(let err): return .failure(err)
        }

        let jobs: [GitHubActionJob]
        switch jobsRes {
        case .success(let j): jobs = j
        case .failure: jobs = []
        }

        var allAnnotations: [GitHubCheckAnnotation] = []
        for job in jobs.prefix(6) {
            let anns = await listCheckRunAnnotations(token: token, owner: owner, repo: repo, checkRunId: job.id, jobName: job.name)
            allAnnotations.append(contentsOf: anns)
        }

        if allAnnotations.isEmpty && !run.headSha.isEmpty {
            let csRes = await jsonRequest(
                token: token,
                method: "GET",
                path: "/repos/\(owner)/\(repo)/commits/\(run.headSha)/check-runs?per_page=20",
                retries: 1
            )
            if csRes.code == 200,
               let dict = csRes.json as? [String: Any],
               let checkRuns = dict["check_runs"] as? [[String: Any]] {
                for cr in checkRuns.prefix(5) {
                    guard let crId = cr["id"] as? Int else { continue }
                    let crName = (cr["name"] as? String) ?? "Check"
                    let anns = await listCheckRunAnnotations(token: token, owner: owner, repo: repo, checkRunId: crId, jobName: crName)
                    allAnnotations.append(contentsOf: anns)
                }
            }
        }

        return .success(RunDiagnosticSnapshot(
            runId: run.id,
            repoFullName: "\(owner)/\(repo)",
            runName: run.name,
            status: run.status,
            conclusion: run.conclusion,
            headSha: run.headSha,
            createdAt: run.createdAt,
            jobs: jobs,
            annotations: allAnnotations
        ))
    }

    func listRepoArtifacts(token: String, owner: String, repo: String) async -> Result<[GitHubArtifact], GitHubAPIError> {
        let res = await jsonRequest(
            token: token,
            method: "GET",
            path: "/repos/\(owner)/\(repo)/actions/artifacts?per_page=50",
            retries: 2
        )
        guard res.code == 200,
              let dict = res.json as? [String: Any],
              let arr = dict["artifacts"] as? [[String: Any]] else {
            return .failure(GitHubAPIError(statusCode: res.code, message: extractMessage(res.json, fallback: "Không tải được danh sách Artifact")))
        }
        return .success(arr.compactMap { GitHubArtifact.parse($0) })
    }

    func deleteRepoArtifact(token: String, owner: String, repo: String, artifactId: Int) async -> Result<Void, GitHubAPIError> {
        let res = await jsonRequest(
            token: token,
            method: "DELETE",
            path: "/repos/\(owner)/\(repo)/actions/artifacts/\(artifactId)",
            retries: 1
        )
        if res.code == 204 || res.code == 200 {
            return .success(())
        }
        return .failure(GitHubAPIError(statusCode: res.code, message: extractMessage(res.json, fallback: "Không xóa được Artifact #\(artifactId)")))
    }

    func listBranches(token: String, owner: String, repo: String) async -> Result<[GitHubBranchItem], GitHubAPIError> {
        let res = await jsonRequest(
            token: token,
            method: "GET",
            path: "/repos/\(owner)/\(repo)/branches?per_page=50",
            retries: 2
        )
        guard res.code == 200, let arr = res.json as? [[String: Any]] else {
            return .failure(GitHubAPIError(statusCode: res.code, message: extractMessage(res.json, fallback: "Không tải được danh sách nhánh")))
        }
        return .success(arr.compactMap { GitHubBranchItem.parse($0) })
    }

    func listCommits(token: String, owner: String, repo: String, branch: String) async -> Result<[GitHubCommitItem], GitHubAPIError> {
        let br = branch.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? branch
        let res = await jsonRequest(
            token: token,
            method: "GET",
            path: "/repos/\(owner)/\(repo)/commits?sha=\(br)&per_page=15",
            retries: 2
        )
        guard res.code == 200, let arr = res.json as? [[String: Any]] else {
            return .failure(GitHubAPIError(statusCode: res.code, message: extractMessage(res.json, fallback: "Không tải được lịch sử commit")))
        }
        return .success(arr.compactMap { GitHubCommitItem.parse($0) })
    }

    func getFileTextAndSha(
        token: String,
        owner: String,
        repo: String,
        path: String,
        branch: String
    ) async -> Result<(text: String, sha: String), GitHubAPIError> {
        let encodedPath = encodeRepoPath(path)
        let br = branch.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? branch
        let res = await jsonRequest(
            token: token,
            method: "GET",
            path: "/repos/\(owner)/\(repo)/contents/\(encodedPath)?ref=\(br)",
            retries: 2
        )
        guard res.code == 200, let dict = res.json as? [String: Any], let sha = dict["sha"] as? String else {
            return .failure(GitHubAPIError(statusCode: res.code, message: extractMessage(res.json, fallback: "Không mở được tệp \(path)")))
        }
        if let b64 = dict["content"] as? String {
            let clean = b64.replacingOccurrences(of: "\n", with: "").replacingOccurrences(of: "\r", with: "")
            if let data = Data(base64Encoded: clean),
               let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) {
                return .success((text: text, sha: sha))
            }
        }
        let rawRes = await downloadFileRaw(token: token, owner: owner, repo: repo, path: path, branch: branch)
        switch rawRes {
        case .success(let data):
            guard let text = String(data: data, encoding: .utf8) else {
                return .failure(GitHubAPIError(statusCode: 0, message: "Tệp nhị phân — không sửa dạng văn bản được"))
            }
            return .success((text: text, sha: sha))
        case .failure(let err):
            return .failure(err)
        }
    }

    func saveFileText(
        token: String,
        owner: String,
        repo: String,
        path: String,
        branch: String,
        content: String,
        sha: String?,
        commitMessage: String
    ) async -> Result<String, GitHubAPIError> {
        let encodedPath = encodeRepoPath(path)
        guard let data = content.data(using: .utf8) else {
            return .failure(GitHubAPIError(statusCode: 0, message: "Không mã hóa được UTF-8"))
        }
        var body: [String: Any] = [
            "message": commitMessage.isEmpty ? "Edit \(path) via ZERO DEPLOY v10" : commitMessage,
            "content": data.base64EncodedString(),
            "branch": branch
        ]
        if let sha = sha, !sha.isEmpty {
            body["sha"] = sha
        }
        let res = await jsonRequest(
            token: token,
            method: "PUT",
            path: "/repos/\(owner)/\(repo)/contents/\(encodedPath)",
            body: body,
            retries: 2
        )
        guard res.code == 200 || res.code == 201 else {
            let rawMsg = extractMessage(res.json, fallback: "Lưu tệp thất bại (HTTP \(res.code))")
            let low = rawMsg.lowercased()
            if low.contains("workflow") || res.code == 403 {
                return .failure(GitHubAPIError(statusCode: res.code, message: "Token thiếu quyền 'workflow' để sửa tệp trong .github/workflows/"))
            }
            if res.code == 409 {
                return .failure(GitHubAPIError(statusCode: 409, message: "Tệp vừa bị thay đổi trên GitHub — hãy mở lại rồi lưu"))
            }
            return .failure(GitHubAPIError(statusCode: res.code, message: rawMsg))
        }
        var newSha = sha ?? ""
        if let dict = res.json as? [String: Any],
           let contentDict = dict["content"] as? [String: Any],
           let s = contentDict["sha"] as? String {
            newSha = s
        }
        return .success(newSha)
    }

    // MARK: - Auto-Discover Live macOS Runners from actions/runner-images

    func fetchAvailableMacOSRunners(token: String) async -> Result<[MacOSRunnerItem], GitHubAPIError> {
        let rawRes = await downloadFileRaw(
            token: token,
            owner: "actions",
            repo: "runner-images",
            path: "README.md",
            branch: "main"
        )
        switch rawRes {
        case .failure(let err):
            return .failure(err)
        case .success(let data):
            guard let markdown = String(data: data, encoding: .utf8) else {
                return .failure(GitHubAPIError(statusCode: 0, message: "Không đọc được danh sách cụm từ GitHub"))
            }
            let parsed = MacOSRunnerItem.parseFromRunnerImagesReadme(markdown)
            guard !parsed.isEmpty else {
                return .failure(GitHubAPIError(statusCode: 0, message: "Chưa tìm thấy bảng cụm macOS mới"))
            }
            return .success(parsed)
        }
    }
}
