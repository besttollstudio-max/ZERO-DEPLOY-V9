import Foundation

// MARK: - Sub-Tabs Navigation Enums (V10)

enum IPABuilderSubTab: String, CaseIterable, Identifiable {
    case build   = "Đẩy & Đúc"
    case inspect = "Soi Lỗi"
    case history = "Lịch Sử"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .build:   return "bolt.fill"
        case .inspect: return "stethoscope"
        case .history: return "clock.arrow.circlepath"
        }
    }
}

enum RenderSubTab: String, CaseIterable, Identifiable {
    case overview = "Tổng Quan"
    case envVars  = "Biến & Cấu Hình"
    case logs     = "Logs & Deploy"

    var id: String { rawValue }
}

enum NeonSubTab: String, CaseIterable, Identifiable {
    case connect  = "Kết Nối & DB"
    case branches = "Nhánh & Hạn Mức"

    var id: String { rawValue }
}

enum RepoDetailSubTab: String, CaseIterable, Identifiable {
    case files   = "Tệp"
    case commits = "Commits"
    case cloud   = "Cloud"

    var id: String { rawValue }
}

// MARK: - GitHub Actions Deep Diagnostics (Jobs · Steps · Annotations)

struct GitHubJobStep: Identifiable, Equatable, Sendable {
    var id: String { "\(number)_\(name)" }
    let number: Int
    let name: String
    let status: String
    let conclusion: String

    static func parse(_ dict: [String: Any]) -> GitHubJobStep? {
        guard let name = dict["name"] as? String else { return nil }
        let num = (dict["number"] as? Int) ?? 0
        let status = (dict["status"] as? String) ?? ""
        let conclusion = (dict["conclusion"] as? String) ?? ""
        return GitHubJobStep(number: num, name: name, status: status, conclusion: conclusion)
    }
}

struct GitHubActionJob: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let status: String
    let conclusion: String
    let runnerName: String
    let labels: [String]
    let startedAt: String
    let completedAt: String
    let steps: [GitHubJobStep]

    var labelsText: String {
        labels.isEmpty ? (runnerName.isEmpty ? "chưa gán runner" : runnerName) : labels.joined(separator: ", ")
    }

    static func parse(_ dict: [String: Any]) -> GitHubActionJob? {
        guard let id = dict["id"] as? Int else { return nil }
        let name = (dict["name"] as? String) ?? "Job"
        let status = (dict["status"] as? String) ?? ""
        let conclusion = (dict["conclusion"] as? String) ?? ""
        let runnerName = (dict["runner_name"] as? String) ?? ""
        let labels = (dict["labels"] as? [String]) ?? []
        let startedAt = (dict["started_at"] as? String) ?? ""
        let completedAt = (dict["completed_at"] as? String) ?? ""
        let rawSteps = (dict["steps"] as? [[String: Any]]) ?? []
        let steps = rawSteps.compactMap { GitHubJobStep.parse($0) }
        return GitHubActionJob(
            id: id,
            name: name,
            status: status,
            conclusion: conclusion,
            runnerName: runnerName,
            labels: labels,
            startedAt: startedAt,
            completedAt: completedAt,
            steps: steps
        )
    }
}

struct GitHubCheckAnnotation: Identifiable, Equatable, Sendable {
    let id: String
    let jobName: String
    let level: String
    let title: String
    let message: String
    let path: String
    let startLine: Int

    var isFailure: Bool {
        level.lowercased() == "failure" || level.lowercased() == "error"
    }

    var vietnameseHint: String? {
        let low = message.lowercased()
        if low.contains("capacity constraints") || low.contains("not acquired by runner") {
            return "Máy ảo macOS của GitHub đang quá tải hàng chờ — đổi sang macos-15 hoặc thử lại sau ít phút."
        }
        if low.contains("configuration") && (low.contains("macos-14") || low.contains("macos-13") || low.contains("not supported") || low.contains("deprecated")) {
            return "Nhánh máy ảo macOS này đã bị GitHub ngừng hỗ trợ — hãy chọn macos-latest hoặc macos-15."
        }
        if low.contains("internal server error") {
            return "Lỗi nội bộ từ máy chủ GitHub Actions — không phải lỗi code, bấm Đúc Lại là chạy."
        }
        if low.contains("spending limit") || low.contains("billing") || low.contains("account payments") {
            return "Kho Private đã hết hạn mức phút Actions miễn phí — bấm 'Đổi Public' để đúc miễn phí không giới hạn."
        }
        if low.contains("timed out") || low.contains("timeout") {
            return "Quá thời gian chờ máy ảo hoặc biên dịch — kiểm tra lại hàng chờ rồi bấm Đúc Lại."
        }
        if low.contains("cancelled") || low.contains("canceled") {
            return "Phiên đã bị hủy (do đẩy lượt mới ghi đè hoặc bấm Hủy)."
        }
        return nil
    }

    static func parse(_ dict: [String: Any], jobName: String, idx: Int) -> GitHubCheckAnnotation? {
        let msg = (dict["message"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let title = (dict["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !msg.isEmpty || !title.isEmpty else { return nil }
        let level = (dict["annotation_level"] as? String) ?? "notice"
        let path = (dict["path"] as? String) ?? ""
        let line = (dict["start_line"] as? Int) ?? 0
        return GitHubCheckAnnotation(
            id: "\(jobName)_\(idx)_\(msg.hashValue)",
            jobName: jobName,
            level: level,
            title: title,
            message: msg.isEmpty ? title : msg,
            path: path,
            startLine: line
        )
    }
}

struct RunDiagnosticSnapshot: Equatable, Sendable {
    let runId: Int
    let repoFullName: String
    let runName: String
    let status: String
    let conclusion: String
    let headSha: String
    let createdAt: String
    let jobs: [GitHubActionJob]
    let annotations: [GitHubCheckAnnotation]

    var quickVietnameseDiagnosis: String {
        // 1. Nếu có bước biên dịch thực sự thất bại (vd: xcodebuild / xcodegen) -> ưu tiên báo lỗi bước đó trước!
        if let failedStep = jobs.flatMap({ $0.steps }).first(where: { $0.conclusion == "failure" }) {
            return "Lỗi tại bước '\(failedStep.name)' — bấm 'Copy Lỗi Gửi AI' để sửa ngay."
        }
        // 2. Sau đó mới xét các Annotation mức failure/error (như runner hết hỗ trợ, billing, internal error)
        for ann in annotations where ann.isFailure {
            if let hint = ann.vietnameseHint {
                return hint
            }
        }
        // 3. Nếu job chưa kịp chạy bước nào -> xét cả notice (như quá tải capacity constraints)
        for ann in annotations {
            if let hint = ann.vietnameseHint {
                return hint
            }
        }
        if conclusion == "cancelled" {
            return "Phiên bị hủy trước khi hoàn tất (có thể do quá tải macOS hoặc phiên mới đẩy đè lên)."
        }
        if status == "queued" || status == "waiting" {
            return "Đang xếp hàng chờ máy ảo macOS trống trên GitHub."
        }
        if conclusion == "failure" {
            return "Phiên đúc gặp lỗi — bấm 'Copy Lỗi Gửi AI' để lấy trọn bộ thông số gửi sửa."
        }
        if conclusion == "success" {
            return "Phiên đúc thành công hoàn toàn."
        }
        return "Trạng thái: \(status) \(conclusion)"
    }
}

// MARK: - GitHub Branch, Commit & Hot File Editing Models

struct GitHubBranchItem: Identifiable, Equatable, Hashable, Sendable {
    var id: String { name }
    let name: String
    let sha: String
    let isProtected: Bool

    static func parse(_ dict: [String: Any]) -> GitHubBranchItem? {
        guard let name = dict["name"] as? String else { return nil }
        let commit = dict["commit"] as? [String: Any]
        let sha = (commit?["sha"] as? String) ?? ""
        let prot = (dict["protected"] as? Bool) ?? false
        return GitHubBranchItem(name: name, sha: sha, isProtected: prot)
    }
}

struct GitHubCommitItem: Identifiable, Equatable, Sendable {
    var id: String { sha }
    let sha: String
    let message: String
    let authorName: String
    let dateText: String

    var shortSha: String { String(sha.prefix(7)) }

    var firstLineMessage: String {
        message.components(separatedBy: .newlines).first ?? message
    }

    static func parse(_ dict: [String: Any]) -> GitHubCommitItem? {
        guard let sha = dict["sha"] as? String else { return nil }
        let commit = dict["commit"] as? [String: Any]
        let message = (commit?["message"] as? String) ?? ""
        let author = commit?["author"] as? [String: Any]
        let authorName = (author?["name"] as? String) ?? "unknown"
        let rawDate = (author?["date"] as? String) ?? ""
        let cleanDate = String(rawDate.replacingOccurrences(of: "T", with: " ").replacingOccurrences(of: "Z", with: "").prefix(16))
        return GitHubCommitItem(sha: sha, message: message, authorName: authorName, dateText: cleanDate)
    }
}

struct EditableGitHubFile: Identifiable, Equatable {
    var id: String { "\(repoFullName)/\(branch)/\(path)" }
    let owner: String
    let repoName: String
    let repoFullName: String
    let branch: String
    let path: String
    let sha: String?
    var content: String

    var fileName: String {
        (path as NSString).lastPathComponent
    }

    var isNewFile: Bool { sha == nil }
}

// MARK: - Render Deploy History & Service Config Patching

struct RenderDeployItem: Identifiable, Equatable, Sendable {
    let id: String
    let status: String
    let trigger: String
    let commitId: String
    let commitMessage: String
    let createdAt: String

    var shortCommit: String {
        commitId.isEmpty ? "—" : String(commitId.prefix(7))
    }

    var shortTime: String {
        let clean = createdAt.replacingOccurrences(of: "T", with: " ").replacingOccurrences(of: "Z", with: "")
        return String(clean.prefix(16))
    }

    static func parse(_ raw: [String: Any]) -> RenderDeployItem? {
        let dict = (raw["deploy"] as? [String: Any]) ?? raw
        guard let id = dict["id"] as? String else { return nil }
        let status = ((dict["status"] as? String) ?? "").lowercased()
        let trigger = (dict["trigger"] as? String) ?? ""
        let commit = dict["commit"] as? [String: Any]
        let cid = (commit?["id"] as? String) ?? ""
        let cmsg = (commit?["message"] as? String)?.components(separatedBy: .newlines).first ?? ""
        let created = (dict["createdAt"] as? String) ?? ""
        return RenderDeployItem(id: id, status: status, trigger: trigger, commitId: cid, commitMessage: cmsg, createdAt: created)
    }
}

struct RenderServiceConfigSnapshot: Equatable, Sendable {
    let branch: String
    let buildCommand: String
    let startCommand: String
    let autoDeploy: Bool
}

// MARK: - Neon Branch & Free-Tier Quota Models

struct NeonBranchItem: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let isDefault: Bool
    let isPrimary: Bool
    let currentState: String
    let logicalSizeBytes: Int
    let createdAt: String

    var shortTime: String {
        let clean = createdAt.replacingOccurrences(of: "T", with: " ").replacingOccurrences(of: "Z", with: "")
        return String(clean.prefix(16))
    }

    static func parse(_ dict: [String: Any]) -> NeonBranchItem? {
        guard let id = dict["id"] as? String,
              let name = dict["name"] as? String else { return nil }
        let isDef = (dict["default"] as? Bool) ?? false
        let isPri = (dict["primary"] as? Bool) ?? false
        let state = (dict["current_state"] as? String) ?? "ready"
        let size = (dict["logical_size"] as? Int) ?? 0
        let created = (dict["created_at"] as? String) ?? ""
        return NeonBranchItem(
            id: id,
            name: name,
            isDefault: isDef,
            isPrimary: isPri,
            currentState: state,
            logicalSizeBytes: size,
            createdAt: created
        )
    }
}

struct NeonQuotaSnapshot: Equatable, Sendable {
    let storageBytes: Int
    let storageLimitBytes: Int
    let computeSeconds: Int
    let activeSeconds: Int
    let dataTransferBytes: Int
    let quotaResetAt: String

    var storageFraction: Double {
        guard storageLimitBytes > 0 else { return 0 }
        return min(1.0, Double(storageBytes) / Double(storageLimitBytes))
    }

    var computeHoursText: String {
        let hrs = Double(computeSeconds) / 3600.0
        return String(format: "%.2f / 100h", hrs)
    }

    var computeFraction: Double {
        min(1.0, (Double(computeSeconds) / 3600.0) / 100.0)
    }

    var shortResetDate: String {
        String(quotaResetAt.replacingOccurrences(of: "T", with: " ").replacingOccurrences(of: "Z", with: "").prefix(10))
    }
}
