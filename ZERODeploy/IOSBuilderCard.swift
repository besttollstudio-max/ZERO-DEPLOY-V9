import SwiftUI
import UniformTypeIdentifiers

private enum ActiveIOSSheet: Identifiable {
    case pickZip
    case shareFile(URL)
    case viewFullLog
    case pickRunner(RunnerPickerMode)

    var id: String {
        switch self {
        case .pickZip:              return "pick_zip"
        case .shareFile(let u):     return "share_\(u.lastPathComponent)"
        case .viewFullLog:          return "view_full_log"
        case .pickRunner(let mode): return "pick_runner_\(mode.rawValue)"
        }
    }
}

struct IOSBuilderCard: View {
    @ObservedObject var vm: DeployViewModel
    @State private var activeSheet: ActiveIOSSheet? = nil
    @State private var confirmCancelRemote: Bool = false
    @State private var confirmMakeIOSRepoPublic: Bool = false

    private var hasAnyDiagnosticAlert: Bool {
        if let diag = vm.runDiagnostics {
            return diag.conclusion == "failure" || diag.conclusion == "cancelled" || !diag.annotations.isEmpty
        }
        return vm.extractedErrorCount > 0 || vm.latestActionLogsZipURL != nil
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "hammer.fill")
                        .font(.system(size: 12))
                        .foregroundColor(ZeroTheme.cyan)
                    Text("ĐÚC IPA · SOI LỖI V10")
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                }
                Spacer()
                if vm.isBuildingIPA {
                    Text("\(vm.iosElapsedSec)s")
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(ZeroTheme.amber)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(ZeroTheme.badgeAmberBg)
                        .clipShape(Capsule())
                } else {
                    Button(action: { vm.loadRepos() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text("Kho")
                                .font(.system(size: 11, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.cyan)
                    }
                    .buttonStyle(.plain)
                }
            }

            repoSelectorBlock

            if hasAnyDiagnosticAlert && vm.ipaSubTab != .inspect {
                quickDiagnosticBanner
            }

            subTabSegmentedBar

            Rectangle()
                .fill(ZeroTheme.hairline)
                .frame(height: 1)

            switch vm.ipaSubTab {
            case .build:
                buildSubTabContent
            case .inspect:
                inspectSubTabContent
            case .history:
                historySubTabContent
            }
        }
        .padding(14)
        .background(ZeroTheme.bgInner)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(ZeroTheme.borderInner.opacity(0.65), lineWidth: 1)
        )
        .onAppear {
            vm.scanLocalInboxZips()
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .pickZip:
                ZeroDocumentPicker(
                    contentTypes: [UTType.zip, UTType.archive, UTType.data],
                    allowsMultipleSelection: false
                ) { urls in
                    if let first = urls.first {
                        vm.importIOSZip(url: first)
                    }
                }
                .ignoresSafeArea()
            case .shareFile(let url):
                ShareSheet(items: [url])
            case .viewFullLog:
                ActionLogViewerSheet(vm: vm) { url in
                    activeSheet = .shareFile(url)
                }
            case .pickRunner(let mode):
                MacOSRunnerPickerSheet(vm: vm, mode: mode)
                    .presentationDetents([.fraction(0.56), .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var repoSelectorBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Menu {
                ForEach(vm.repos) { repo in
                    Button(action: {
                        vm.selectIOSRepo(repo.fullName)
                        if vm.ipaSubTab == .history {
                            vm.loadRecentWorkflowRuns()
                        }
                    }) {
                        Label(
                            "\(repo.fullName) (\(repo.defaultBranch))",
                            systemImage: repo.isPrivate ? "lock.fill" : "globe"
                        )
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: vm.iosSelectedRepo?.isPrivate == true ? "lock.fill" : "shippingbox.fill")
                        .font(.system(size: 12))
                        .foregroundColor(vm.iosSelectedRepo?.isPrivate == true ? ZeroTheme.amber : ZeroTheme.cyan)
                    Text(vm.iosSelectedRepo?.fullName ?? "Chạm chọn kho GitHub...")
                        .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(vm.iosSelectedRepo != nil ? ZeroTheme.textWhite : ZeroTheme.placeholder)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    if let br = vm.iosSelectedRepo?.defaultBranch {
                        Text(br)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                    }
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10.5))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .padding(.horizontal, 11)
                .frame(height: 40)
                .background(ZeroTheme.bgInput)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.hairline, lineWidth: 1))
            }

            if let repo = vm.iosSelectedRepo {
                HStack(spacing: 6) {
                    Image(systemName: repo.isPrivate ? "exclamationmark.triangle.fill" : "globe")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(repo.isPrivate ? ZeroTheme.amber : ZeroTheme.green)
                    Text(repo.isPrivate ? "Private · Dễ hết hạn mức phút Mac (x10)" : "Public · Đúc miễn phí không giới hạn")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(repo.isPrivate ? ZeroTheme.amber : ZeroTheme.green)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Spacer(minLength: 4)
                    if confirmMakeIOSRepoPublic && repo.isPrivate {
                        Button(action: {
                            confirmMakeIOSRepoPublic = false
                            vm.toggleRepoVisibility(repo)
                        }) {
                            Text("Bật thật")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.green)
                                .padding(.horizontal, 8)
                                .frame(height: 23)
                                .background(ZeroTheme.badgeGreenBg)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        Button(action: { confirmMakeIOSRepoPublic = false }) {
                            Text("Hủy")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(ZeroTheme.textMuted)
                                .padding(.horizontal, 5)
                                .frame(height: 23)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button(action: {
                            if repo.isPrivate {
                                ZeroHaptics.light()
                                confirmMakeIOSRepoPublic = true
                            } else {
                                vm.toggleRepoVisibility(repo)
                            }
                        }) {
                            Group {
                                if vm.togglingVisibilityRepoId == repo.id {
                                    LiveSpinArc(color: ZeroTheme.cyan, size: 10)
                                } else {
                                    Text(repo.isPrivate ? "Đổi Public" : "Khóa Private")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                }
                            }
                            .foregroundColor(repo.isPrivate ? ZeroTheme.green : ZeroTheme.amber)
                            .padding(.horizontal, 8)
                            .frame(height: 23)
                            .background(repo.isPrivate ? ZeroTheme.badgeGreenBg : ZeroTheme.badgeAmberBg)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(vm.togglingVisibilityRepoId != nil)
                    }
                }
                .padding(.horizontal, 3)
            }
        }
    }

    private var quickDiagnosticBanner: some View {
        let diagText = vm.runDiagnostics?.quickVietnameseDiagnosis
            ?? (vm.extractedErrorLines.first ?? "Phiên #\(vm.latestActionRunId ?? 0) có log cần kiểm tra")
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(ZeroTheme.red)
                Text("PHÁT HIỆN LỖI · #\(vm.latestActionRunId ?? 0)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.red)
                Spacer()
                Button(action: {
                    ZeroHaptics.selection()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        vm.ipaSubTab = .inspect
                    }
                }) {
                    Text("Soi Chi Tiết >")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.cyan)
                }
                .buttonStyle(.plain)
            }
            Text(diagText)
                .font(.system(size: 10.8, design: .monospaced))
                .foregroundColor(ZeroTheme.textPrimary)
                .lineLimit(3)
            HStack(spacing: 7) {
                Button(action: { vm.copyAIBugReport() }) {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.on.doc.fill")
                            .font(.system(size: 10.5))
                        Text("Copy Lỗi Gửi AI")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundColor(ZeroTheme.green)
                    .frame(maxWidth: .infinity)
                    .frame(height: 33)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ZeroTheme.green.opacity(0.55), lineWidth: 1))
                }
                .buttonStyle(ZeroScaleButtonStyle())

                Button(action: {
                    ZeroHaptics.light()
                    activeSheet = .pickRunner(.switchAndRebuild)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "cpu.fill")
                            .font(.system(size: 10.5))
                        Text("Đổi Cụm")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(ZeroTheme.amber)
                    .padding(.horizontal, 10)
                    .frame(height: 33)
                    .background(ZeroTheme.badgeAmberBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ZeroTheme.amber.opacity(0.55), lineWidth: 1))
                }
                .buttonStyle(ZeroScaleButtonStyle())
                .disabled(vm.isBuildingIPA)
            }
        }
        .padding(10)
        .background(ZeroTheme.badgeRedBg.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ZeroTheme.red.opacity(0.5), lineWidth: 1))
    }

    private var subTabSegmentedBar: some View {
        HStack(spacing: 5) {
            ForEach(IPABuilderSubTab.allCases) { tab in
                let active = vm.ipaSubTab == tab
                let hasAlertDot = tab == .inspect && hasAnyDiagnosticAlert
                Button(action: {
                    ZeroHaptics.selection()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        vm.ipaSubTab = tab
                    }
                    if tab == .history && vm.recentWorkflowRuns.isEmpty {
                        vm.loadRecentWorkflowRuns()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 10, weight: .bold))
                        Text(tab.rawValue)
                            .font(.system(size: 11, weight: active ? .bold : .medium, design: .monospaced))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        if hasAlertDot {
                            Circle()
                                .fill(ZeroTheme.red)
                                .frame(width: 6, height: 6)
                        }
                    }
                    .foregroundColor(active ? ZeroTheme.cyan : ZeroTheme.textMuted)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background(active ? ZeroTheme.bgBtnPrimary : ZeroTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(active ? ZeroTheme.cyan.opacity(0.55) : ZeroTheme.hairline, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var buildSubTabContent: some View {
        VStack(spacing: 11) {
            Button(action: {
                ZeroHaptics.light()
                activeSheet = .pickZip
            }) {
                HStack(spacing: 10) {
                    Image(systemName: vm.iosStagedFiles.isEmpty ? "doc.zipper" : "checkmark.seal.fill")
                        .font(.system(size: 17))
                        .foregroundColor(vm.iosStagedFiles.isEmpty ? ZeroTheme.cyan : ZeroTheme.green)

                    VStack(alignment: .leading, spacing: 2.5) {
                        Text(vm.iosStagedFiles.isEmpty ? "Chọn gói .zip mã nguồn iOS" : vm.iosZipName)
                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(vm.iosStagedFiles.isEmpty
                             ? "Chạm mở Tệp · Hỗ trợ a-Shell / iCloud"
                             : "\(vm.iosStagedFiles.count) tệp · \(ByteFormatter.format(vm.iosZipSize)) · File dùng \(vm.iosDetectedRunnerInZip)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 14))
                        .foregroundColor(ZeroTheme.cyan)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(ZeroTheme.bgInput)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(vm.iosStagedFiles.isEmpty ? ZeroTheme.cyan.opacity(0.35) : ZeroTheme.green.opacity(0.45), lineWidth: 1)
                )
            }
            .buttonStyle(ZeroScaleButtonStyle())
            .disabled(vm.isBuildingIPA)

            if !vm.localInboxZips.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("Có sẵn trong thư mục ZERO DEPLOY")
                            .font(.system(size: 10.2, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                        Spacer()
                        Button(action: { vm.scanLocalInboxZips() }) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 10.5))
                                .foregroundColor(ZeroTheme.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            ForEach(vm.localInboxZips.prefix(6), id: \.path) { zipURL in
                                let isLoaded = vm.iosZipName == zipURL.lastPathComponent && !vm.iosStagedFiles.isEmpty
                                Button(action: { vm.importIOSZip(url: zipURL) }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: isLoaded ? "checkmark.circle.fill" : "doc.zipper")
                                            .font(.system(size: 10.5))
                                            .foregroundColor(isLoaded ? ZeroTheme.green : ZeroTheme.cyan)
                                        Text(zipURL.lastPathComponent)
                                            .font(.system(size: 10.8, weight: .medium, design: .monospaced))
                                            .foregroundColor(ZeroTheme.textPrimary)
                                            .lineLimit(1)
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 6)
                                    .background(isLoaded ? ZeroTheme.badgeGreenBg : ZeroTheme.bgOuter)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(isLoaded ? ZeroTheme.green.opacity(0.5) : ZeroTheme.hairline, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(vm.isBuildingIPA)
                            }
                        }
                    }
                }
            }

            // Nút chọn cụm macOS gọn 1 dòng (chạm mở bảng nổi kiểu iOS cuộn mượt + tự cập nhật cụm mới)
            HStack(spacing: 7) {
                Button(action: {
                    ZeroHaptics.light()
                    activeSheet = .pickRunner(.selectForPush)
                }) {
                    HStack(spacing: 7) {
                        Image(systemName: "cpu.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(ZeroTheme.cyan)
                        Text("Cụm:")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                        Text(vm.activeRunnerDisplayLabel)
                            .font(.system(size: 11.8, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.green)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: 4)
                        if vm.isRefreshingRunners {
                            LiveSpinArc(color: ZeroTheme.cyan, size: 10)
                        } else {
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(ZeroTheme.textMuted)
                        }
                    }
                    .padding(.horizontal, 11)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(ZeroTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(ZeroTheme.cyan.opacity(0.42), lineWidth: 1)
                    )
                }
                .buttonStyle(ZeroScaleButtonStyle())
                .disabled(vm.isBuildingIPA)

                if !vm.iosSelectedRunner.isEmpty && !vm.isBuildingIPA {
                    Button(action: { vm.switchRunnerAndRebuildOnGitHub() }) {
                        HStack(spacing: 4) {
                            if vm.isSwitchingRunner {
                                LiveSpinArc(color: ZeroTheme.amber, size: 10.5)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            Text("Đổi & Đúc")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .lineLimit(1)
                        }
                        .foregroundColor(ZeroTheme.amber)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .background(ZeroTheme.badgeAmberBg)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(ZeroTheme.amber.opacity(0.5), lineWidth: 1)
                        )
                    }
                    .buttonStyle(ZeroScaleButtonStyle())
                    .disabled(vm.isSwitchingRunner || vm.iosSelectedRepo == nil)
                }
            }

            VStack(spacing: 6) {
                Toggle(isOn: $vm.iosReplaceAll) {
                    Text("Thay sạch nhánh khi đẩy (xóa file thừa cũ)")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary)
                }
                .tint(ZeroTheme.cyan)

                Toggle(isOn: $vm.iosTurboBuildEnabled) {
                    Text("Turbo đúc nhanh (singlefile · -Onone · đa nhân)")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary)
                }
                .tint(ZeroTheme.green)

                Toggle(isOn: $vm.iosInjectConcurrency) {
                    Text("Tự hủy phiên cũ đang chờ khi đẩy lượt mới")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary)
                }
                .tint(ZeroTheme.cyan)

                Toggle(isOn: $vm.autoFetchLogsOnFailure) {
                    Text("Tự soi Annotations & lọc log khi đúc lỗi")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary)
                }
                .tint(ZeroTheme.amber)
            }
            .padding(.horizontal, 3)

            HStack(spacing: 9) {
                if vm.isBuildingIPA {
                    Button(action: {
                        confirmCancelRemote = false
                        vm.cancelIOSBuild()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "stop.fill").font(.system(size: 11))
                            Text("Dừng Theo Dõi").font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.amber)
                        .frame(maxWidth: .infinity).frame(height: 44)
                        .background(ZeroTheme.badgeAmberBg)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ZeroTheme.amber.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())

                    Button(action: {
                        if confirmCancelRemote {
                            confirmCancelRemote = false
                            vm.cancelRemoteRunOnGitHub()
                        } else {
                            ZeroHaptics.medium()
                            confirmCancelRemote = true
                        }
                    }) {
                        VStack(spacing: 2) {
                            Image(systemName: "xmark.octagon.fill").font(.system(size: 12.5))
                            Text(confirmCancelRemote ? "Hủy thật?" : "Hủy Cloud")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.red)
                        .frame(width: 78, height: 44)
                        .background(ZeroTheme.badgeRedBg)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ZeroTheme.red.opacity(0.6), lineWidth: 1))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())
                } else {
                    Button(action: { vm.startIOSBuild() }) {
                        HStack(spacing: 7) {
                            Image(systemName: "bolt.fill").font(.system(size: 12.5))
                            Text("Đẩy & Đúc IPA Ngay").font(.system(size: 13.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.green)
                        .frame(maxWidth: .infinity).frame(height: 44)
                        .background(ZeroTheme.badgeGreenBg)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ZeroTheme.green.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())

                    Button(action: { vm.fetchLatestIPAFromActions() }) {
                        VStack(spacing: 2) {
                            Image(systemName: "icloud.and.arrow.down").font(.system(size: 13.5, weight: .semibold))
                            Text("Tải IPA").font(.system(size: 10, weight: .semibold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.cyan)
                        .frame(width: 68, height: 44)
                        .background(ZeroTheme.bgBtnPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ZeroTheme.cyan.opacity(0.45), lineWidth: 1))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())
                }
            }

            HStack(spacing: 7) {
                Button(action: { vm.cleanStuckGitHubQueue() }) {
                    HStack(spacing: 4) {
                        if vm.isCleaningCloudQueue {
                            LiveSpinArc(color: ZeroTheme.amber, size: 10.5)
                        } else {
                            Image(systemName: "xmark.circle.fill").font(.system(size: 10.5))
                        }
                        Text("Dọn Queue")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundColor(ZeroTheme.amber)
                    .frame(maxWidth: .infinity).frame(height: 33)
                    .background(ZeroTheme.badgeAmberBg.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(ZeroTheme.amber.opacity(0.42), lineWidth: 1))
                }
                .buttonStyle(ZeroScaleButtonStyle())
                .disabled(vm.isCleaningCloudQueue)

                Button(action: { vm.cleanOldGitHubArtifacts(keepLatest: 1) }) {
                    HStack(spacing: 4) {
                        if vm.isCleaningCloudArtifacts {
                            LiveSpinArc(color: ZeroTheme.cyan, size: 10.5)
                        } else {
                            Image(systemName: "sparkles").font(.system(size: 10.5))
                        }
                        Text("Dọn Artifact")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundColor(ZeroTheme.cyan)
                    .frame(maxWidth: .infinity).frame(height: 33)
                    .background(ZeroTheme.badgeCyanBg)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(ZeroTheme.cyan.opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(ZeroScaleButtonStyle())
                .disabled(vm.isCleaningCloudArtifacts)

                Button(action: {
                    ZeroHaptics.light()
                    vm.openSourceExporterFromCurrentIOSZip()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.text.fill").font(.system(size: 10.5))
                        Text("Xuất .txt")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundColor(ZeroTheme.green)
                    .frame(maxWidth: .infinity).frame(height: 33)
                    .background(ZeroTheme.badgeGreenBg.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(ZeroTheme.green.opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(ZeroScaleButtonStyle())
            }

            if vm.isBuildingIPA || vm.iosProgress > 0 || !vm.iosLogs.isEmpty {
                VStack(spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            if vm.isBuildingIPA {
                                LiveSpinArc(color: ZeroTheme.cyan, size: 11)
                            }
                            Text(vm.iosStatusLabel)
                                .font(.system(size: 11.2, weight: .medium, design: .monospaced))
                                .foregroundColor(vm.iosProgress >= 1 ? ZeroTheme.green : ZeroTheme.textPrimary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        Spacer()
                        Text("\(Int(round(vm.iosProgress * 100)))%")
                            .font(.system(size: 11.2, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundColor(vm.iosProgress >= 1 ? ZeroTheme.green : ZeroTheme.cyan)
                    }

                    SmoothProgressBar(
                        progress: vm.iosProgress,
                        color: vm.iosProgress >= 1 ? ZeroTheme.green : ZeroTheme.cyan,
                        shimmering: vm.isBuildingIPA
                    )

                    if !vm.iosLogs.isEmpty {
                        DeployLogBox(logs: vm.iosLogs)
                    }
                }
            }

            if let ipaURL = vm.builtIPAURL {
                readyIPACard(ipaURL)
            }
        }
    }

    private func readyIPACard(_ ipaURL: URL) -> some View {
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                Image(systemName: "app.badge.checkmark.fill")
                    .font(.system(size: 18))
                    .foregroundColor(ZeroTheme.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text(ipaURL.lastPathComponent)
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)
                    Text("Đã lưu sẵn trong Tệp · \(ByteFormatter.format(vm.builtIPASize))")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                Spacer()
            }

            Button(action: {
                ZeroHaptics.light()
                activeSheet = .shareFile(ipaURL)
            }) {
                HStack(spacing: 7) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 12.5, weight: .bold))
                    Text("Cài / Chia Sẻ sang ESign · SideStore")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .foregroundColor(ZeroTheme.textWhite)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(ZeroTheme.bgBtnPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.cyan.opacity(0.6), lineWidth: 1))
            }
            .buttonStyle(ZeroScaleButtonStyle())
        }
        .padding(11)
        .background(ZeroTheme.badgeGreenBg.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(ZeroTheme.green.opacity(0.45), lineWidth: 1))
    }

    private var inspectSubTabContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button(action: { vm.inspectRunDeeply(runId: nil, switchToInspectTab: false) }) {
                    HStack(spacing: 5) {
                        if vm.isFetchingDiagnostics || vm.isFetchingActionLogs {
                            LiveSpinArc(color: ZeroTheme.cyan, size: 11)
                        } else {
                            Image(systemName: "stethoscope").font(.system(size: 11.5, weight: .bold))
                        }
                        Text(vm.isFetchingDiagnostics ? "Đang soi..." : "Soi Phiên Mới Nhất")
                            .font(.system(size: 11.2, weight: .bold, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundColor(ZeroTheme.cyan)
                    .frame(maxWidth: .infinity).frame(height: 38)
                    .background(ZeroTheme.bgBtnPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.cyan.opacity(0.5), lineWidth: 1))
                }
                .buttonStyle(ZeroScaleButtonStyle())
                .disabled(vm.isFetchingDiagnostics)

                if !vm.isBuildingIPA {
                    Button(action: {
                        ZeroHaptics.light()
                        activeSheet = .pickRunner(.switchAndRebuild)
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "cpu.fill").font(.system(size: 10.5, weight: .bold))
                            Text("Đổi Cụm")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                            Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                        }
                        .foregroundColor(ZeroTheme.amber)
                        .padding(.horizontal, 11).frame(height: 38)
                        .background(ZeroTheme.badgeAmberBg)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.amber.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())
                }
            }

            if vm.runDiagnostics != nil || !vm.extractedErrorLines.isEmpty || !vm.fullBuildLogText.isEmpty {
                Button(action: { vm.copyAIBugReport() }) {
                    HStack(spacing: 7) {
                        Image(systemName: "doc.on.doc.fill").font(.system(size: 12.5))
                        Text("Sao chép Báo Lỗi Gửi AI (1 Chạm)")
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.green)
                    .frame(maxWidth: .infinity).frame(height: 42)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ZeroTheme.green.opacity(0.6), lineWidth: 1))
                }
                .buttonStyle(ZeroScaleButtonStyle())
            }

            if let diag = vm.runDiagnostics {
                let isOK = diag.conclusion == "success"
                let accent: Color = isOK ? ZeroTheme.green : (diag.status != "completed" ? ZeroTheme.amber : ZeroTheme.red)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("#\(diag.runId) · \(diag.runName)")
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                        Spacer()
                        Text((diag.conclusion.isEmpty ? diag.status : diag.conclusion).uppercased())
                            .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                            .foregroundColor(accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(accent.opacity(0.16))
                            .clipShape(Capsule())
                    }
                    Text(diag.quickVietnameseDiagnosis)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(isOK ? ZeroTheme.green : ZeroTheme.amber)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .background(ZeroTheme.bgInput)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(accent.opacity(0.45), lineWidth: 1))

                if !diag.annotations.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("GITHUB ANNOTATIONS (\(diag.annotations.count))")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.red)

                        ForEach(diag.annotations) { ann in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 5) {
                                    Image(systemName: ann.isFailure ? "xmark.circle.fill" : "info.circle.fill")
                                        .font(.system(size: 10.5))
                                        .foregroundColor(ann.isFailure ? ZeroTheme.red : ZeroTheme.cyan)
                                    Text(ann.jobName)
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(ZeroTheme.textWhite)
                                    Spacer()
                                    Text(ann.level.uppercased())
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .foregroundColor(ann.isFailure ? ZeroTheme.red : ZeroTheme.cyan)
                                }
                                Text(ann.message)
                                    .font(.system(size: 10.3, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .textSelection(.enabled)
                            }
                            .padding(8)
                            .background(ZeroTheme.bgOuter.opacity(0.85))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                    .padding(10)
                    .background(ZeroTheme.badgeRedBg.opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.red.opacity(0.4), lineWidth: 1))
                }

                if !diag.jobs.isEmpty {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("TIẾN TRÌNH TỪNG BƯỚC (JOBS & STEPS)")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.cyan)

                        ForEach(diag.jobs) { job in
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text(job.name)
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundColor(ZeroTheme.textWhite)
                                    Spacer()
                                    Text(job.labelsText)
                                        .font(.system(size: 9.8, design: .monospaced))
                                        .foregroundColor(ZeroTheme.cyan)
                                        .lineLimit(1)
                                }
                                if job.steps.isEmpty {
                                    Text("○ Chưa có bước nào kịp chạy (máy ảo chưa nhận job)")
                                        .font(.system(size: 10.2, design: .monospaced))
                                        .foregroundColor(ZeroTheme.amber)
                                } else {
                                    ForEach(job.steps) { step in
                                        let sCol = stepColor(step)
                                        HStack(spacing: 6) {
                                            Image(systemName: stepIcon(step))
                                                .font(.system(size: 10.5))
                                                .foregroundColor(sCol)
                                            Text("\(step.number). \(step.name)")
                                                .font(.system(size: 10.5, design: .monospaced))
                                                .foregroundColor(step.conclusion == "failure" ? ZeroTheme.red : ZeroTheme.textPrimary)
                                                .lineLimit(1)
                                            Spacer()
                                        }
                                    }
                                }
                            }
                            .padding(9)
                            .background(ZeroTheme.bgInput)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(ZeroTheme.hairline, lineWidth: 1))
                        }
                    }
                }
            } else if !vm.isFetchingDiagnostics {
                Text("Bấm 'Soi Phiên Mới Nhất' hoặc chọn một phiên ở tab Lịch Sử để xem Jobs, Annotations và trích xuất log lỗi gửi AI.")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(ZeroTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if !vm.extractedErrorLines.isEmpty || vm.latestActionLogsZipURL != nil {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text("DÒNG LỖI LOG (\(vm.extractedErrorLines.count))")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.amber)
                        Spacer()
                        Button(action: {
                            ZeroHaptics.light()
                            activeSheet = .viewFullLog
                        }) {
                            Text("Xem Full Log")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.cyan)
                        }
                        .buttonStyle(.plain)

                        if let zipURL = vm.latestActionLogsZipURL {
                            Button(action: {
                                ZeroHaptics.light()
                                activeSheet = .shareFile(zipURL)
                            }) {
                                Text("Gửi .zip")
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.amber)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(vm.extractedErrorLines.prefix(8).enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.system(size: 10.2, design: .monospaced))
                                .foregroundColor(line.lowercased().contains("error") ? ZeroTheme.red : ZeroTheme.textPrimary)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(9)
                    .background(ZeroTheme.bgOuter.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(ZeroTheme.hairline, lineWidth: 1))
                }
            }
        }
    }

    private var historySubTabContent: some View {
        VStack(spacing: 9) {
            HStack {
                Text("15 PHIÊN GẦN NHẤT")
                    .font(.system(size: 10.8, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                Spacer()
                Button(action: { vm.cleanStuckGitHubQueue() }) {
                    Text("Dọn Queue")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.amber)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(ZeroTheme.badgeAmberBg)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(vm.isCleaningCloudQueue)

                Button(action: { vm.loadRecentWorkflowRuns() }) {
                    HStack(spacing: 4) {
                        if vm.isLoadingRecentRuns {
                            LiveSpinArc(color: ZeroTheme.cyan, size: 10.5)
                        } else {
                            Image(systemName: "arrow.clockwise").font(.system(size: 10.5, weight: .semibold))
                        }
                        Text("Tải lại")
                            .font(.system(size: 10.8, weight: .semibold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.cyan)
                }
                .buttonStyle(.plain)
            }

            if vm.isLoadingRecentRuns && vm.recentWorkflowRuns.isEmpty {
                HStack(spacing: 8) {
                    LiveSpinArc(color: ZeroTheme.cyan, size: 13)
                    Text("Đang tải lịch sử Actions...")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .padding(.vertical, 18)
            } else if vm.recentWorkflowRuns.isEmpty {
                Text("Chưa có phiên đúc nào trên kho này")
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                    .padding(.vertical, 18)
            } else {
                VStack(spacing: 8) {
                    ForEach(vm.recentWorkflowRuns) { run in
                        embeddedRunCard(run)
                    }
                }
            }
        }
    }

    private func embeddedRunCard(_ run: GitHubWorkflowRun) -> some View {
        let isOK = run.status == "completed" && run.conclusion == "success"
        let isRunning = run.status != "completed"
        let statusColor: Color = isRunning ? ZeroTheme.amber : (isOK ? ZeroTheme.green : ZeroTheme.red)
        let statusText: String = isRunning ? run.status.uppercased() : (run.conclusion.isEmpty ? "DONE" : run.conclusion.uppercased())
        let shortSha = String(run.headSha.prefix(7))
        let shortTime = String(run.createdAt.replacingOccurrences(of: "T", with: " ").replacingOccurrences(of: "Z", with: "").prefix(16))

        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 7.5, height: 7.5)
                VStack(alignment: .leading, spacing: 1.5) {
                    Text("#\(run.id) · \(run.name)")
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)
                    Text("\(shortSha) · \(shortTime)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                Spacer()
                Text(statusText)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(statusColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(statusColor.opacity(0.15))
                    .clipShape(Capsule())
            }

            HStack(spacing: 6) {
                Button(action: {
                    vm.inspectRunDeeply(runId: run.id, switchToInspectTab: true)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "stethoscope").font(.system(size: 10))
                        Text("Soi Lỗi").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.amber)
                    .frame(maxWidth: .infinity).frame(height: 30)
                    .background(ZeroTheme.badgeAmberBg)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)

                if isOK || isRunning {
                    Button(action: {
                        vm.ipaSubTab = .build
                        vm.fetchIPAFromSpecificRun(run)
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: isRunning ? "eye.fill" : "icloud.and.arrow.down").font(.system(size: 10))
                            Text(isRunning ? "Theo dõi" : "Tải IPA").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.cyan)
                        .frame(maxWidth: .infinity).frame(height: 30)
                        .background(ZeroTheme.bgBtnPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if !isRunning {
                    Button(action: {
                        vm.ipaSubTab = .build
                        vm.rerunWorkflowRun(runId: run.id)
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.clockwise").font(.system(size: 10))
                            Text("Đúc Lại").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.green)
                        .frame(maxWidth: .infinity).frame(height: 30)
                        .background(ZeroTheme.badgeGreenBg)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(10)
        .background(ZeroTheme.bgInput)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.hairline, lineWidth: 1))
    }

    private func stepColor(_ step: GitHubJobStep) -> Color {
        switch step.conclusion {
        case "success": return ZeroTheme.green
        case "failure": return ZeroTheme.red
        case "skipped": return ZeroTheme.textMuted
        default:        return step.status == "in_progress" ? ZeroTheme.cyan : ZeroTheme.amber
        }
    }

    private func stepIcon(_ step: GitHubJobStep) -> String {
        switch step.conclusion {
        case "success": return "checkmark.circle.fill"
        case "failure": return "xmark.circle.fill"
        case "skipped": return "minus.circle"
        default:        return "clock.fill"
        }
    }
}

struct DeployLogBox: View {
    let logs: [DeployLogLine]

    var body: some View {
        let visible = Array(logs.suffix(6))
        VStack(alignment: .leading, spacing: 4) {
            ForEach(visible) { line in
                HStack(alignment: .top, spacing: 6) {
                    Text(line.time)
                        .font(.system(size: 10.5, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(ZeroTheme.textMuted)
                    Text(line.text)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(colorFor(line.level))
                        .lineLimit(2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(ZeroTheme.bgInput)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(ZeroTheme.hairline, lineWidth: 1)
        )
    }

    private func colorFor(_ level: DeployLogLevel) -> Color {
        switch level {
        case .info:  return ZeroTheme.textPrimary
        case .ok:    return ZeroTheme.green
        case .warn:  return ZeroTheme.amber
        case .error: return ZeroTheme.red
        }
    }
}
