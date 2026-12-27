import Foundation

extension NeonAPIClient {
    func fetchProjectQuota(apiKey: String, projectId: String) async -> Result<NeonQuotaSnapshot, NeonAPIError> {
        let res = await request(
            apiKey: apiKey,
            method: "GET",
            path: "/projects/\(projectId)",
            retries: 2
        )
        guard res.code == 200,
              let root = res.json as? [String: Any],
              let proj = (root["project"] as? [String: Any]) ?? (root["id"] != nil ? root : nil) else {
            return .failure(mapError(res.code, res.json, fallback: "Không tải được hạn mức Neon"))
        }
        let storage = (proj["synthetic_storage_size"] as? Int) ?? (proj["data_storage_bytes_hour"] as? Int) ?? 0
        let settings = proj["settings"] as? [String: Any]
        let quota = settings?["quota"] as? [String: Any]
        let limit = (proj["branch_logical_size_limit_bytes"] as? Int)
            ?? (quota?["logical_size_bytes"] as? Int)
            ?? (512 * 1024 * 1024)
        let computeSec = (proj["compute_time_seconds"] as? Int) ?? 0
        let activeSec = (proj["active_time_seconds"] as? Int) ?? 0
        let transfer = (proj["data_transfer_bytes"] as? Int) ?? 0
        let resetAt = (proj["quota_reset_at"] as? String) ?? ""

        return .success(NeonQuotaSnapshot(
            storageBytes: storage,
            storageLimitBytes: max(1, limit),
            computeSeconds: computeSec,
            activeSeconds: activeSec,
            dataTransferBytes: transfer,
            quotaResetAt: resetAt
        ))
    }

    func listBranches(apiKey: String, projectId: String) async -> Result<[NeonBranchItem], NeonAPIError> {
        let res = await request(
            apiKey: apiKey,
            method: "GET",
            path: "/projects/\(projectId)/branches",
            retries: 2
        )
        guard res.code == 200,
              let dict = res.json as? [String: Any],
              let arr = dict["branches"] as? [[String: Any]] else {
            return .failure(mapError(res.code, res.json, fallback: "Không tải được danh sách nhánh Neon"))
        }
        let items = arr.compactMap { NeonBranchItem.parse($0) }.sorted { a, b in
            if a.isDefault != b.isDefault { return a.isDefault }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
        return .success(items)
    }

    func createBranch(apiKey: String, projectId: String, name: String) async -> Result<NeonBranchItem, NeonAPIError> {
        let res = await request(
            apiKey: apiKey,
            method: "POST",
            path: "/projects/\(projectId)/branches",
            body: ["branch": ["name": name]],
            retries: 1
        )
        guard (200...299).contains(res.code),
              let dict = res.json as? [String: Any],
              let brDict = dict["branch"] as? [String: Any],
              let item = NeonBranchItem.parse(brDict) else {
            return .failure(mapError(res.code, res.json, fallback: "Không tạo được nhánh Neon mới"))
        }
        return .success(item)
    }

    func deleteBranch(apiKey: String, projectId: String, branchId: String) async -> Result<Void, NeonAPIError> {
        let res = await request(
            apiKey: apiKey,
            method: "DELETE",
            path: "/projects/\(projectId)/branches/\(branchId)",
            retries: 1
        )
        guard (200...299).contains(res.code) else {
            return .failure(mapError(res.code, res.json, fallback: "Không xóa được nhánh Neon"))
        }
        return .success(())
    }
}
