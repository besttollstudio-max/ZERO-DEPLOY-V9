import Foundation

struct MacOSRunnerItem: Identifiable, Codable, Equatable, Hashable, Sendable {
    let id: String          // e.g. "macos-15", "macos-latest", "macos-15-intel", "macos-26"
    let subtitle: String
    let isArm: Bool
    let isLatest: Bool
    let isNewFromRemote: Bool

    var iconName: String {
        if id == "macos-15" { return "bolt.fill" }
        if isLatest { return "desktopcomputer" }
        if !isArm { return "cpu" }
        return "sparkles"
    }

    static let knownBaselineIDs: Set<String> = [
        "macos-15", "macos-latest", "macos-15-intel", "macos-26", "macos-26-intel"
    ]

    static let defaults: [MacOSRunnerItem] = [
        MacOSRunnerItem(id: "macos-15", subtitle: "Chip M · Nhanh & thoáng", isArm: true, isLatest: false, isNewFromRemote: false),
        MacOSRunnerItem(id: "macos-latest", subtitle: "Mặc định GitHub · Chip M", isArm: true, isLatest: true, isNewFromRemote: false),
        MacOSRunnerItem(id: "macos-15-intel", subtitle: "Chip Intel · Hàng chờ riêng", isArm: false, isLatest: false, isNewFromRemote: false),
        MacOSRunnerItem(id: "macos-26", subtitle: "macOS 26 · Cụm mới nhất", isArm: true, isLatest: false, isNewFromRemote: false),
        MacOSRunnerItem(id: "macos-26-intel", subtitle: "macOS 26 Intel · Dự phòng", isArm: false, isLatest: false, isNewFromRemote: false)
    ]

    /// Quét bảng Available Images trong README.md của actions/runner-images để tự động bắt cụm macOS mới & lọc bỏ cụm đã khai tử.
    static func parseFromRunnerImagesReadme(_ markdown: String) -> [MacOSRunnerItem] {
        guard let regex = try? NSRegularExpression(pattern: "`(macos-[a-z0-9\-]+)`", options: [.caseInsensitive]) else {
            return []
        }

        let retiredExact: Set<String> = [
            "macos-10.15", "macos-11", "macos-12", "macos-13", "macos-13-intel",
            "macos-14", "macos-14-intel", "macos-14-arm64"
        ]

        var foundLabels: [String] = []
        var seen: Set<String> = []

        for rawLine in markdown.components(separatedBy: .newlines) {
            let lineLow = rawLine.lowercased()
            guard lineLow.contains("macos-") else { continue }
            // Bỏ qua các dòng cảnh báo khai tử / ngừng hỗ trợ / brownout
            if lineLow.contains("deprecated")
                || lineLow.contains("retired")
                || lineLow.contains("removed")
                || lineLow.contains("brownout")
                || lineLow.contains("no longer")
                || lineLow.contains("unsupported")
                || lineLow.contains("end of life") {
                continue
            }

            let nsLine = rawLine as NSString
            let matches = regex.matches(in: rawLine, options: [], range: NSRange(location: 0, length: nsLine.length))
            for m in matches {
                guard m.numberOfRanges >= 2 else { continue }
                let label = nsLine.substring(with: m.range(at: 1)).lowercased()
                if retiredExact.contains(label) { continue }
                // Loại bỏ cụm trả phí (-large, -xlarge, -xxl, -gpu, -l, -xl)
                if label.contains("large") || label.contains("gpu")
                    || label.hasSuffix("-l") || label.hasSuffix("-xl") || label.hasSuffix("-xxl") {
                    continue
                }
                if seen.insert(label).inserted {
                    foundLabels.append(label)
                }
            }
        }

        guard !foundLabels.isEmpty else { return [] }

        if seen.insert("macos-latest").inserted {
            foundLabels.append("macos-latest")
        }

        let items = foundLabels.map { makeItem(for: $0) }
        return items.sorted { a, b in
            let pa = sortKey(a)
            let pb = sortKey(b)
            if pa.group != pb.group { return pa.group < pb.group }
            if pa.version != pb.version { return pa.version > pb.version }
            return a.id < b.id
        }
    }

    private static func makeItem(for label: String) -> MacOSRunnerItem {
        let isLatest = (label == "macos-latest")
        let isArm = !label.contains("intel")
        let isNew = !knownBaselineIDs.contains(label)

        let subtitle: String
        switch label {
        case "macos-15":
            subtitle = "Chip M · Nhanh & thoáng"
        case "macos-latest":
            subtitle = "Mặc định GitHub · Chip M"
        case "macos-15-intel":
            subtitle = "Chip Intel · Hàng chờ riêng"
        case "macos-26":
            subtitle = "macOS 26 · Cụm mới nhất"
        case "macos-26-intel":
            subtitle = "macOS 26 Intel · Dự phòng"
        default:
            if !isArm {
                subtitle = "Chip Intel · Cập nhật từ GitHub"
            } else {
                subtitle = "Chip M · Cụm mới từ GitHub"
            }
        }

        return MacOSRunnerItem(
            id: label,
            subtitle: subtitle,
            isArm: isArm,
            isLatest: isLatest,
            isNewFromRemote: isNew
        )
    }

    private static func sortKey(_ item: MacOSRunnerItem) -> (group: Int, version: Int) {
        if item.id == "macos-15" { return (0, 15) }
        if item.isLatest { return (1, 999) }
        let digits = item.id.split(separator: "-").compactMap { Int($0) }.first ?? 0
        if item.isArm { return (2, digits) }
        return (3, digits)
    }
}

struct TurboOptimizationReport: Sendable {
    let files: [StagedFile]
    let notes: [String]
    let detectedRunner: String
}

/// Tự động bơm bộ cờ biên dịch siêu tốc (chuẩn ZERO STUDIO) + tôn trọng lựa chọn Runner macOS & concurrency.
enum TurboBuildOptimizer {
    static func detectRunner(in files: [StagedFile]) -> String {
        for f in files {
            let low = f.relativePath.lowercased()
            if low.hasPrefix(".github/workflows/") && (low.hasSuffix(".yml") || low.hasSuffix(".yaml")),
               let text = String(data: f.data, encoding: .utf8) {
                for line in text.components(separatedBy: .newlines) {
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    if trimmed.hasPrefix("runs-on:") {
                        let val = trimmed.replacingOccurrences(of: "runs-on:", with: "").trimmingCharacters(in: .whitespaces)
                        if !val.isEmpty { return val }
                    }
                }
            }
        }
        return "macos-latest"
    }

    /// Thay dòng `runs-on:` trong nội dung file workflow `.yml` (dùng chung cho cả đẩy .zip lẫn Đổi Cụm Nóng trên GitHub)
    static func replaceRunnerInWorkflowText(_ text: String, runnerName: String, ensureConcurrency: Bool = true) -> (updated: String, changed: Bool) {
        let cleanRunner = runnerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanRunner.isEmpty else { return (text, false) }

        var resultText = text
        var changed = false

        let lines = resultText.components(separatedBy: "\n")
        var out: [String] = []
        var replaced = false
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("runs-on:") {
                let indent = String(line.prefix(while: { $0 == " " || $0 == "\t" }))
                let newLine = "\(indent)runs-on: \(cleanRunner)"
                if newLine != line {
                    replaced = true
                }
                out.append(newLine)
            } else {
                out.append(line)
            }
        }
        if replaced {
            resultText = out.joined(separator: "\n")
            changed = true
        }

        if ensureConcurrency && !resultText.contains("concurrency:") && resultText.contains("\njobs:") {
            let block = "\nconcurrency:\n  group: build-ipa-${{ github.ref }}\n  cancel-in-progress: true\n\njobs:"
            resultText = resultText.replacingOccurrences(of: "\njobs:", with: block, options: [], range: resultText.range(of: "\njobs:"))
            changed = true
        }

        return (resultText, changed)
    }

    static func optimize(
        files: [StagedFile],
        applyTurboFlags: Bool = true,
        runnerLabel: String? = nil,
        injectConcurrency: Bool = true
    ) -> TurboOptimizationReport {
        var output: [StagedFile] = []
        var notes: [String] = []
        let cleanRunner = (runnerLabel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        for file in files {
            let low = file.relativePath.lowercased()
            if applyTurboFlags && low == "project.yml" {
                let res = optimizeProjectYml(file)
                output.append(res.file)
                if let note = res.note { notes.append(note) }
            } else if low.hasPrefix(".github/workflows/") && (low.hasSuffix(".yml") || low.hasSuffix(".yaml")) {
                let res = optimizeWorkflowYml(
                    file,
                    applyTurboFlags: applyTurboFlags,
                    runnerLabel: cleanRunner.isEmpty ? nil : cleanRunner,
                    injectConcurrency: injectConcurrency
                )
                output.append(res.file)
                notes.append(contentsOf: res.notes)
            } else {
                output.append(file)
            }
        }

        let runner = detectRunner(in: output)
        return TurboOptimizationReport(files: output, notes: notes, detectedRunner: runner)
    }

    private static func optimizeProjectYml(_ file: StagedFile) -> (file: StagedFile, note: String?) {
        guard let text = String(data: file.data, encoding: .utf8) else {
            return (file, nil)
        }
        if text.contains("SWIFT_COMPILATION_MODE") && text.contains("SWIFT_OPTIMIZATION_LEVEL") {
            return (file, nil)
        }

        let lines = text.components(separatedBy: "\n")
        var result: [String] = []
        var inRootSettings = false
        var injected = false

        for line in lines {
            result.append(line)
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("settings:") {
                inRootSettings = true
                continue
            }
            if !line.hasPrefix(" ") && !line.hasPrefix("\t") && !trimmed.isEmpty {
                inRootSettings = false
            }
            if inRootSettings && !injected && trimmed == "base:" {
                let indentCount = line.prefix(while: { $0 == " " }).count
                let childIndent = String(repeating: " ", count: indentCount + 2)
                if !text.contains("SWIFT_COMPILATION_MODE") {
                    result.append("\(childIndent)SWIFT_COMPILATION_MODE: singlefile")
                }
                if !text.contains("SWIFT_OPTIMIZATION_LEVEL") {
                    result.append("\(childIndent)SWIFT_OPTIMIZATION_LEVEL: \"-Onone\"")
                }
                if !text.contains("GCC_OPTIMIZATION_LEVEL") {
                    result.append("\(childIndent)GCC_OPTIMIZATION_LEVEL: \"0\"")
                }
                if !text.contains("DEBUG_INFORMATION_FORMAT") {
                    result.append("\(childIndent)DEBUG_INFORMATION_FORMAT: dwarf")
                }
                injected = true
            }
        }

        guard injected, let newData = result.joined(separator: "\n").data(using: .utf8) else {
            return (file, nil)
        }
        let updated = StagedFile(id: file.id, relativePath: file.relativePath, data: newData)
        return (updated, "project.yml (+singlefile/-Onone)")
    }

    private static func optimizeWorkflowYml(
        _ file: StagedFile,
        applyTurboFlags: Bool,
        runnerLabel: String?,
        injectConcurrency: Bool
    ) -> (file: StagedFile, notes: [String]) {
        guard var text = String(data: file.data, encoding: .utf8) else {
            return (file, [])
        }
        var notes: [String] = []
        var changed = false

        if let targetRunner = runnerLabel, !targetRunner.isEmpty {
            let r = replaceRunnerInWorkflowText(text, runnerName: targetRunner, ensureConcurrency: false)
            if r.changed {
                text = r.updated
                changed = true
                notes.append("Runner -> \(targetRunner)")
            }
        }

        if injectConcurrency && !text.contains("concurrency:") && text.contains("\njobs:") {
            let block = "\nconcurrency:\n  group: build-ipa-${{ github.ref }}\n  cancel-in-progress: true\n\njobs:"
            text = text.replacingOccurrences(of: "\njobs:", with: block, options: [], range: text.range(of: "\njobs:"))
            changed = true
            notes.append("Tự hủy Queue cũ")
        }

        if applyTurboFlags {
            if text.contains("brew install xcodegen") && !text.contains("HOMEBREW_NO_AUTO_UPDATE") {
                let replaced = text.replacingOccurrences(
                    of: "run: brew install xcodegen",
                    with: "run: command -v xcodegen >/dev/null 2>&1 || HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 brew install xcodegen"
                )
                if replaced != text {
                    text = replaced
                    changed = true
                    notes.append("Tắt auto-update Brew")
                }
            }
            if text.contains("zip -r -9 ") {
                text = text.replacingOccurrences(of: "zip -r -9 ", with: "zip -qry ")
                changed = true
                notes.append("Nén IPA siêu nhanh")
            }
            if text.contains("xcodebuild") && !text.contains("SWIFT_COMPILATION_MODE=singlefile") {
                let lines = text.components(separatedBy: "\n")
                var outLines: [String] = []
                var insideXcodebuild = false
                var injectedBuildFlags = false
                for line in lines {
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    if trimmed.hasPrefix("xcodebuild") { insideXcodebuild = true }
                    if insideXcodebuild && !injectedBuildFlags && trimmed == "build" {
                        let indent = String(line.prefix(while: { $0 == " " || $0 == "\t" }))
                        if !text.contains("-jobs") {
                            outLines.append("\(indent)-jobs \"$(sysctl -n hw.ncpu)\" \\")
                        }
                        outLines.append("\(indent)SWIFT_COMPILATION_MODE=singlefile \\")
                        outLines.append("\(indent)SWIFT_OPTIMIZATION_LEVEL=-Onone \\")
                        outLines.append("\(indent)GCC_OPTIMIZATION_LEVEL=0 \\")
                        outLines.append("\(indent)DEBUG_INFORMATION_FORMAT=dwarf \\")
                        outLines.append(line)
                        insideXcodebuild = false
                        injectedBuildFlags = true
                        changed = true
                        notes.append("Xcode song song đa nhân")
                        continue
                    }
                    outLines.append(line)
                    if insideXcodebuild && !trimmed.hasSuffix("\\") && !trimmed.hasPrefix("xcodebuild") {
                        insideXcodebuild = false
                    }
                }
                if injectedBuildFlags {
                    text = outLines.joined(separator: "\n")
                }
            }
        }

        guard changed, let newData = text.data(using: .utf8) else {
            return (file, [])
        }
        return (StagedFile(id: file.id, relativePath: file.relativePath, data: newData), notes)
    }
}
