import Foundation

extension RenderAPIClient {
    func triggerDeployWithCacheOption(apiKey: String, serviceId: String, clearCache: Bool) async -> Result<Void, RenderAPIError> {
        let res = await request(
            apiKey: apiKey,
            method: "POST",
            path: "/services/\(serviceId)/deploys",
            body: ["clearCache": clearCache ? "clear" : "do_not_clear"]
        )
        guard (200...299).contains(res.code) else {
            return .failure(mapError(res.code, res.json, fallback: "Không thể kích hoạt Deploy"))
        }
        return .success(())
    }

    func listDeploys(apiKey: String, serviceId: String, limit: Int = 10) async -> Result<[RenderDeployItem], RenderAPIError> {
        let res = await request(
            apiKey: apiKey,
            method: "GET",
            path: "/services/\(serviceId)/deploys",
            queryItems: [URLQueryItem(name: "limit", value: "\(limit)")],
            retries: 2
        )
        guard res.code == 200, let arr = res.json as? [[String: Any]] else {
            return .failure(mapError(res.code, res.json, fallback: "Không tải được lịch sử Deploy"))
        }
        return .success(arr.compactMap { RenderDeployItem.parse($0) })
    }

    func getServiceConfig(apiKey: String, serviceId: String) async -> Result<RenderServiceConfigSnapshot, RenderAPIError> {
        let res = await request(
            apiKey: apiKey,
            method: "GET",
            path: "/services/\(serviceId)",
            retries: 2
        )
        guard res.code == 200, let raw = res.json as? [String: Any] else {
            return .failure(mapError(res.code, res.json, fallback: "Không đọc được cấu hình dịch vụ"))
        }
        let dict = (raw["service"] as? [String: Any]) ?? raw
        let branch = (dict["branch"] as? String) ?? "main"
        let autoDeployStr = ((dict["autoDeploy"] as? String) ?? "yes").lowercased()
        let details = dict["serviceDetails"] as? [String: Any]
        let envSpec = details?["envSpecificDetails"] as? [String: Any]
        let buildCmd = (envSpec?["buildCommand"] as? String) ?? ""
        let startCmd = (envSpec?["startCommand"] as? String) ?? ""
        return .success(RenderServiceConfigSnapshot(
            branch: branch,
            buildCommand: buildCmd,
            startCommand: startCmd,
            autoDeploy: autoDeployStr == "yes"
        ))
    }

    func updateServiceConfig(
        apiKey: String,
        serviceId: String,
        branch: String,
        buildCommand: String,
        startCommand: String,
        autoDeploy: Bool
    ) async -> Result<Void, RenderAPIError> {
        var payload: [String: Any] = [
            "autoDeploy": autoDeploy ? "yes" : "no"
        ]
        let cleanBranch = branch.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanBranch.isEmpty {
            payload["branch"] = cleanBranch
        }
        var envSpec: [String: Any] = [:]
        let cleanBuild = buildCommand.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanStart = startCommand.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanBuild.isEmpty { envSpec["buildCommand"] = cleanBuild }
        if !cleanStart.isEmpty { envSpec["startCommand"] = cleanStart }
        if !envSpec.isEmpty {
            payload["serviceDetails"] = ["envSpecificDetails": envSpec]
        }

        let res = await request(
            apiKey: apiKey,
            method: "PATCH",
            path: "/services/\(serviceId)",
            body: payload,
            retries: 1
        )
        guard (200...299).contains(res.code) else {
            return .failure(mapError(res.code, res.json, fallback: "Không cập nhật được cấu hình Render"))
        }
        return .success(())
    }
}
