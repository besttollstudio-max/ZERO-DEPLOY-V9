import Foundation

enum MacOSRunnerOption: String, CaseIterable, Identifiable, Sendable {
    case keepFromZip = "keep"
    case macosLatest = "macos-latest"
    case macos15     = "macos-15"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .keepFromZip: return "Giữ file"
        case .macosLatest: return "macos-latest"
        case .macos15:     return "macos-15"
        }
    }

    var shortHint: String {
        switch self {
        case .keepFromZip: return "Giữ nguyên runs-on trong .zip"
        case .macosLatest: return "Mặc định GitHub (ổn định)"
        case .macos15:     return "Nhánh macOS 15 riêng (né nghẽn)"
        }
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

    static func optimize(
        files: [StagedFile],
        applyTurboFlags: Bool = true,
        runnerOption: MacOSRunnerOption = .keepFromZip,
        injectConcurrency: Bool = true
    ) -> TurboOptimizationReport {
        var output: [StagedFile] = []
        var notes: [String] = []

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
                    runnerOption: runnerOption,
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
        runnerOption: MacOSRunnerOption,
        injectConcurrency: Bool
    ) -> (file: StagedFile, notes: [String]) {
        guard var text = String(data: file.data, encoding: .utf8) else {
            return (file, [])
        }
        var notes: [String] = []
        var changed = false

        if runnerOption != .keepFromZip {
            let lines = text.components(separatedBy: "\n")
            var out: [String] = []
            var replacedRunner = false
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("runs-on:") {
                    let indent = String(line.prefix(while: { $0 == " " || $0 == "\t" }))
                    let newLine = "\(indent)runs-on: \(runnerOption.rawValue)"
                    if newLine != line { replacedRunner = true }
                    out.append(newLine)
                } else {
                    out.append(line)
                }
            }
            if replacedRunner {
                text = out.joined(separator: "\n")
                changed = true
                notes.append("Runner -> \(runnerOption.rawValue)")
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
