import SwiftUI

enum RunnerPickerMode: String, Identifiable {
    case selectForPush
    case switchAndRebuild

    var id: String { rawValue }
}

/// Bảng chọn cụm macOS gọn kiểu menu nổi iOS — cuộn mượt khi nhiều cụm & tự cập nhật danh sách từ GitHub.
struct MacOSRunnerPickerSheet: View {
    @ObservedObject var vm: DeployViewModel
    let mode: RunnerPickerMode
    @Environment(\.dismiss) private var dismiss

    @State private var showCustomInput: Bool = false
    @State private var customDraft: String = ""

    private var isCustomSelected: Bool {
        let cur = vm.iosSelectedRunner.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cur.isEmpty else { return false }
        return !vm.availableMacOSRunners.contains(where: { $0.id == cur })
    }

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()

            VStack(spacing: 10) {
                // Header gọn: Tiêu đề + Trạng thái cập nhật + Nút Cập nhật cụm
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mode == .switchAndRebuild ? "ĐỔI CỤM & ĐÚC NGAY" : "CHỌN CỤM MACOS")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(mode == .switchAndRebuild ? ZeroTheme.amber : ZeroTheme.textWhite)
                        Text(vm.runnersSyncStatusText)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                    }

                    Spacer()

                    Button(action: { vm.refreshAvailableMacOSRunners(silent: false) }) {
                        HStack(spacing: 5) {
                            if vm.isRefreshingRunners {
                                LiveSpinArc(color: ZeroTheme.cyan, size: 10.5)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            Text(vm.isRefreshingRunners ? "Đang quét" : "Cập nhật")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.cyan)
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(ZeroTheme.bgBtnPrimary)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(ZeroTheme.cyan.opacity(0.45), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .disabled(vm.isRefreshingRunners)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                // Danh sách cụm bo góc kiểu menu iOS (cuộn mượt lên/xuống)
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 0) {
                        ForEach(Array(vm.availableMacOSRunners.enumerated()), id: \.element.id) { idx, item in
                            runnerRow(item)
                            if idx < vm.availableMacOSRunners.count - 1 {
                                rowDivider
                            }
                        }

                        if mode == .selectForPush {
                            rowDivider
                            keepFromZipRow
                        }

                        rowDivider
                        customInputRow

                        if mode == .switchAndRebuild,
                           let rid = vm.runDiagnostics?.runId ?? vm.latestActionRunId {
                            rowDivider
                            rerunSameClusterRow(runId: rid)
                        }
                    }
                    .background(ZeroTheme.bgInner)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(ZeroTheme.borderInner.opacity(0.55), lineWidth: 1)
                    )
                    .padding(.horizontal, 14)
                    .padding(.bottom, 14)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if isCustomSelected {
                customDraft = vm.iosSelectedRunner
                showCustomInput = true
            }
            vm.refreshAvailableMacOSRunnersIfStale()
        }
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(ZeroTheme.hairline.opacity(0.85))
            .frame(height: 1)
            .padding(.leading, 46)
    }

    private func iconColor(for item: MacOSRunnerItem) -> Color {
        if item.id == "macos-15" { return ZeroTheme.green }
        if item.isLatest { return ZeroTheme.cyan }
        if !item.isArm { return ZeroTheme.amber }
        return ZeroTheme.gold
    }

    private func runnerRow(_ item: MacOSRunnerItem) -> some View {
        let isSelected = vm.iosSelectedRunner == item.id
        let col = iconColor(for: item)

        return Button(action: {
            handlePick(item.id)
        }) {
            HStack(spacing: 11) {
                Image(systemName: item.iconName)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundColor(col)
                    .frame(width: 24, alignment: .center)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(item.id)
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)

                        if item.isNewFromRemote {
                            Text("MỚI")
                                .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.green)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(ZeroTheme.badgeGreenBg)
                                .clipShape(Capsule())
                        }
                    }

                    Text(item.subtitle)
                        .font(.system(size: 10.8, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if mode == .switchAndRebuild {
                    HStack(spacing: 4) {
                        if isSelected {
                            Text("Đang chọn")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundColor(ZeroTheme.textMuted)
                        }
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(ZeroTheme.amber)
                    }
                } else if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundColor(ZeroTheme.green)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10.5)
            .background(isSelected ? ZeroTheme.bgHover.opacity(0.65) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var keepFromZipRow: some View {
        let isSelected = vm.iosSelectedRunner.isEmpty
        return Button(action: {
            vm.selectIOSRunnerLabel("")
            dismiss()
        }) {
            HStack(spacing: 11) {
                Image(systemName: "doc.zipper")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(ZeroTheme.textMuted)
                    .frame(width: 24, alignment: .center)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Giữ theo file .zip")
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary)
                    Text("Dùng runs-on gốc (\(vm.iosDetectedRunnerInZip))")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundColor(ZeroTheme.green)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10.5)
            .background(isSelected ? ZeroTheme.bgHover.opacity(0.65) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var customInputRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: {
                ZeroHaptics.light()
                withAnimation(.easeOut(duration: 0.18)) {
                    showCustomInput.toggle()
                }
            }) {
                HStack(spacing: 11) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(ZeroTheme.cyan)
                        .frame(width: 24, alignment: .center)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tự nhập tên cụm...")
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textPrimary)
                        Text(isCustomSelected ? "Đang dùng: \(vm.iosSelectedRunner)" : "Gõ tên cụm mới bất kỳ (vd: macos-27)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(isCustomSelected ? ZeroTheme.green : ZeroTheme.textMuted)
                    }

                    Spacer()

                    Image(systemName: showCustomInput ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 10.5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showCustomInput {
                HStack(spacing: 7) {
                    TextField("vd: macos-26, macos-15-intel", text: $customDraft)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .tint(ZeroTheme.cyan)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .padding(.horizontal, 10)
                        .frame(height: 35)
                        .background(ZeroTheme.bgInputActive)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ZeroTheme.cyan.opacity(0.45), lineWidth: 1))

                    Button(action: {
                        let clean = customDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !clean.isEmpty else {
                            ZeroHaptics.error()
                            vm.showToast("Nhập tên cụm trước đã nhé", kind: .error)
                            return
                        }
                        handlePick(clean)
                    }) {
                        Text(mode == .switchAndRebuild ? "Đổi & Đúc" : "Chọn")
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundColor(mode == .switchAndRebuild ? ZeroTheme.amber : ZeroTheme.green)
                            .padding(.horizontal, 12)
                            .frame(height: 35)
                            .background(mode == .switchAndRebuild ? ZeroTheme.badgeAmberBg : ZeroTheme.badgeGreenBg)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 13)
                .padding(.bottom, 11)
            }
        }
    }

    private func rerunSameClusterRow(runId: Int) -> some View {
        Button(action: {
            dismiss()
            vm.rerunWorkflowRun(runId: runId)
        }) {
            HStack(spacing: 11) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(ZeroTheme.green)
                    .frame(width: 24, alignment: .center)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Đúc lại phiên #\(runId)")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.green)
                    Text("Giữ nguyên cụm hiện tại trên kho")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }

                Spacer()
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func handlePick(_ runnerLabel: String) {
        dismiss()
        if mode == .switchAndRebuild {
            vm.switchRunnerAndRebuildOnGitHub(to: runnerLabel)
        } else {
            vm.selectIOSRunnerLabel(runnerLabel)
        }
    }
}
