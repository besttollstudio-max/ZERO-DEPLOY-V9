import SwiftUI
import UIKit

struct RepoExplorerCard: View {
    @ObservedObject var vm: DeployViewModel

    @State private var searchText = ""
    @State private var showCreateRepo = false
    @State private var newRepoName = ""
    @State private var newRepoPrivate = true
    @State private var confirmDeleteFile: GitHubContentItem? = nil
    @State private var showFileTrash = false
    @State private var confirmMakePublicRepo: GitHubRepo? = nil
    @State private var showNewFileInput: Bool = false
    @State private var newFileNameInput: String = ""

    private var filteredRepos: [GitHubRepo] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return vm.repos }
        return vm.repos.filter { $0.fullName.lowercased().contains(q) }
    }

    var body: some View {
        VStack(spacing: 12) {
            if let activeRepo = vm.explorerRepo {
                fileBrowserView(repo: activeRepo)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .trailing)),
                        removal: .opacity
                    ))
            } else {
                repoListView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .leading)),
                        removal: .opacity
                    ))
            }
        }
        .padding(14)
        .background(ZeroTheme.bgInner)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(ZeroTheme.borderInner.opacity(0.65), lineWidth: 1)
        )
        .sheet(item: $vm.pendingExplorerShare) { item in
            ShareSheet(items: [item.url])
        }
        .sheet(item: $vm.editingGitHubFile) { editFile in
            RepoFileEditorSheet(vm: vm, initialFile: editFile)
        }
    }

    // MARK: - Danh sách Kho / Thư viện GitHub

    private var repoListView: some View {
        VStack(spacing: 11) {
            HStack {
                Text("THƯ VIỆN GITHUB (\(vm.repos.count))")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.cyan)
                Spacer()
                SafeDeleteLockButton(locked: vm.safeDeleteLockEnabled) {
                    vm.toggleSafeDeleteLock()
                }
                Button(action: {
                    ZeroHaptics.light()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                        showCreateRepo.toggle()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: showCreateRepo ? "xmark" : "plus")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(showCreateRepo ? "Đóng" : "Tạo kho")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if showCreateRepo {
                VStack(spacing: 9) {
                    TextField("Tên kho mới (vd: admin-core)...", text: $newRepoName)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .tint(ZeroTheme.cyan)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .padding(.horizontal, 10)
                        .frame(height: 40)
                        .background(ZeroTheme.bgInputActive)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                    Toggle(isOn: $newRepoPrivate) {
                        Text("Kho Riêng Tư (Private)")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(ZeroTheme.textPrimary)
                    }
                    .tint(ZeroTheme.cyan)

                    Button(action: {
                        vm.createNewRepo(name: newRepoName, isPrivate: newRepoPrivate) {
                            newRepoName = ""
                            withAnimation(.easeOut(duration: 0.2)) {
                                showCreateRepo = false
                            }
                        }
                    }) {
                        HStack(spacing: 6) {
                            if vm.isMutatingRepo {
                                LiveSpinArc(color: ZeroTheme.green, size: 12)
                            }
                            Text("Khởi Tạo Kho Ngay")
                                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.green)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(ZeroTheme.badgeGreenBg)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())
                    .disabled(vm.isMutatingRepo)
                }
                .padding(11)
                .background(ZeroTheme.bgOuter.opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ZeroTheme.green.opacity(0.35), lineWidth: 1))
            }

            // Tìm nhanh kho
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundColor(ZeroTheme.textMuted)
                TextField("Tìm tên kho...", text: $searchText)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                    .tint(ZeroTheme.cyan)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundColor(ZeroTheme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 38)
            .background(ZeroTheme.bgInput)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            if let pubTarget = confirmMakePublicRepo {
                makePublicConfirmBanner(repo: pubTarget)
            }

            if vm.lastDownloadedExplorerFileURL != nil {
                downloadedFileBanner
            }

            if filteredRepos.isEmpty {
                Text(vm.isLoadingRepos ? "Đang tải danh sách kho..." : "Chưa có kho nào khớp")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                    .padding(.vertical, 18)
            } else {
                VStack(spacing: 8) {
                    ForEach(filteredRepos) { repo in
                        let isToggling = vm.togglingVisibilityRepoId == repo.id
                        let isDownloadingThis = vm.downloadingRepoZipId == repo.id

                        HStack(spacing: 7) {
                            Button(action: { vm.openRepoExplorer(repo) }) {
                                HStack(spacing: 8) {
                                    Image(systemName: repo.isPrivate ? "lock.fill" : "globe")
                                        .font(.system(size: 13))
                                        .foregroundColor(repo.isPrivate ? ZeroTheme.amber : ZeroTheme.green)
                                        .frame(width: 18)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(repo.name)
                                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                            .foregroundColor(ZeroTheme.textWhite)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                        Text("\(repo.defaultBranch) · \(repo.isPrivate ? "Private" : "Public")")
                                            .font(.system(size: 10.2, design: .monospaced))
                                            .foregroundColor(repo.isPrivate ? ZeroTheme.textMuted : ZeroTheme.green)
                                    }

                                    Spacer(minLength: 2)
                                }
                            }
                            .buttonStyle(.plain)

                            // Nút đổi nhanh Private <-> Public
                            Button(action: {
                                if repo.isPrivate {
                                    ZeroHaptics.light()
                                    withAnimation(.easeOut(duration: 0.18)) {
                                        confirmMakePublicRepo = repo
                                    }
                                } else {
                                    confirmMakePublicRepo = nil
                                    vm.toggleRepoVisibility(repo)
                                }
                            }) {
                                Group {
                                    if isToggling {
                                        LiveSpinArc(color: ZeroTheme.cyan, size: 10.5)
                                    } else {
                                        Text(repo.isPrivate ? "Public" : "Khóa")
                                            .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                                    }
                                }
                                .foregroundColor(repo.isPrivate ? ZeroTheme.green : ZeroTheme.amber)
                                .padding(.horizontal, 7.5)
                                .frame(height: 28)
                                .background(repo.isPrivate ? ZeroTheme.badgeGreenBg : ZeroTheme.badgeAmberBg)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .stroke((repo.isPrivate ? ZeroTheme.green : ZeroTheme.amber).opacity(0.45), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(vm.togglingVisibilityRepoId != nil)

                            // Nút tải cả kho .zip trực tiếp ngay ngoài danh sách
                            Button(action: {
                                vm.downloadExplorerRepoZip(repo)
                            }) {
                                Group {
                                    if isDownloadingThis {
                                        LiveSpinArc(color: ZeroTheme.cyan, size: 11)
                                    } else {
                                        Image(systemName: "arrow.down.circle.fill")
                                            .font(.system(size: 13))
                                            .foregroundColor(ZeroTheme.cyan)
                                    }
                                }
                                .frame(width: 30, height: 28)
                                .background(ZeroTheme.badgeCyanBg)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .stroke(ZeroTheme.cyan.opacity(0.4), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(vm.isDownloadingRepoZip || vm.downloadingFilePath != nil)

                            if !vm.safeDeleteLockEnabled {
                                Button(action: {
                                    vm.requestDestructiveDelete(.githubRepo(repo))
                                }) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11.5))
                                        .foregroundColor(ZeroTheme.red.opacity(0.9))
                                        .frame(width: 28, height: 28)
                                        .background(ZeroTheme.badgeRedBg.opacity(0.75))
                                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button(action: { vm.openRepoExplorer(repo) }) {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundColor(ZeroTheme.textMuted)
                                        .frame(width: 16, height: 28)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .stroke(ZeroTheme.hairline, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    // MARK: - V10: Duyệt, Sửa Code Nóng, Đổi Nhánh, Commits & Cloud Cleanup

    private func fileBrowserView(repo: GitHubRepo) -> some View {
        let activeBranch = vm.effectiveExplorerBranch(for: repo)
        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button(action: {
                    if vm.repoDetailSubTab != .files {
                        vm.closeRepoExplorer()
                    } else {
                        vm.navigateExplorerUp()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .bold))
                        Text((vm.explorerPath.isEmpty || vm.repoDetailSubTab != .files) ? "Kho" : "Lên")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.cyan)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ZeroTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                Text(vm.explorerPath.isEmpty ? repo.name : "\(repo.name)/\(vm.explorerPath)")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                    .lineLimit(1)
                    .truncationMode(.head)

                Spacer()

                SafeDeleteLockButton(locked: vm.safeDeleteLockEnabled) {
                    vm.toggleSafeDeleteLock()
                }

                Button(action: {
                    vm.loadExplorerContents()
                    vm.loadExplorerBranchesAndMeta()
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Menu {
                    if vm.explorerBranches.isEmpty {
                        Button(repo.defaultBranch) { vm.switchExplorerBranch(repo.defaultBranch) }
                    } else {
                        ForEach(vm.explorerBranches) { br in
                            Button(action: { vm.switchExplorerBranch(br.name) }) {
                                Label(br.name, systemImage: br.name == activeBranch ? "checkmark.circle.fill" : "arrow.triangle.branch")
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(ZeroTheme.cyan)
                        Text(activeBranch)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9.5))
                            .foregroundColor(ZeroTheme.textMuted)
                    }
                    .padding(.horizontal, 9)
                    .frame(height: 29)
                    .background(ZeroTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ZeroTheme.hairline, lineWidth: 1))
                }

                Text(repo.isPrivate ? "Private" : "Public")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(repo.isPrivate ? ZeroTheme.amber : ZeroTheme.green)
                    .padding(.horizontal, 8)
                    .frame(height: 25)
                    .background(repo.isPrivate ? ZeroTheme.badgeAmberBg : ZeroTheme.badgeGreenBg)
                    .clipShape(Capsule())

                Spacer()

                if vm.isOpeningEditorFile {
                    HStack(spacing: 4) {
                        LiveSpinArc(color: ZeroTheme.cyan, size: 11)
                        Text("Đang mở...")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(ZeroTheme.cyan)
                    }
                }
            }

            HStack(spacing: 5) {
                ForEach(RepoDetailSubTab.allCases) { tab in
                    let active = vm.repoDetailSubTab == tab
                    Button(action: {
                        ZeroHaptics.selection()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                            vm.repoDetailSubTab = tab
                        }
                    }) {
                        Text(tab.rawValue)
                            .font(.system(size: 11, weight: active ? .bold : .medium, design: .monospaced))
                            .foregroundColor(active ? ZeroTheme.cyan : ZeroTheme.textMuted)
                            .frame(maxWidth: .infinity)
                            .frame(height: 31)
                            .background(active ? ZeroTheme.bgBtnPrimary : ZeroTheme.bgInput)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(active ? ZeroTheme.cyan.opacity(0.55) : ZeroTheme.hairline, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            if vm.lastDownloadedExplorerFileURL != nil {
                downloadedFileBanner
            }

            Rectangle()
                .fill(ZeroTheme.hairline)
                .frame(height: 1)

            switch vm.repoDetailSubTab {
            case .files:
                repoFilesSubTab(repo: repo)
            case .commits:
                repoCommitsSubTab(repo: repo)
            case .cloud:
                repoCloudSubTab(repo: repo)
            }
        }
    }

    private func repoFilesSubTab(repo: GitHubRepo) -> some View {
        let repoTrash = vm.deletedGitHubFiles.filter { $0.repoFullName == repo.fullName }
        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text("Chạm vào tệp code để xem & sửa nóng")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                    .lineLimit(1)
                Spacer()
                Button(action: {
                    ZeroHaptics.light()
                    withAnimation(.easeOut(duration: 0.2)) {
                        showNewFileInput.toggle()
                    }
                }) {
                    HStack(spacing: 3) {
                        Image(systemName: showNewFileInput ? "xmark" : "doc.badge.plus")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(showNewFileInput ? "Đóng" : "Tạo tệp")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.green)
                    .padding(.horizontal, 8)
                    .frame(height: 26)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if showNewFileInput {
                HStack(spacing: 7) {
                    TextField("Tên tệp (vd: requirements.txt)", text: $newFileNameInput)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .tint(ZeroTheme.cyan)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .background(ZeroTheme.bgInputActive)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Button(action: {
                        let name = newFileNameInput
                        newFileNameInput = ""
                        showNewFileInput = false
                        vm.openNewFileEditor(fileName: name)
                    }) {
                        Text("Mở Soạn")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.green)
                            .padding(.horizontal, 10)
                            .frame(height: 36)
                            .background(ZeroTheme.badgeGreenBg)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !repoTrash.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Button(action: {
                        ZeroHaptics.light()
                        withAnimation(.easeOut(duration: 0.2)) { showFileTrash.toggle() }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.uturn.backward.circle.fill")
                                .font(.system(size: 12))
                                .foregroundColor(ZeroTheme.amber)
                            Text("Khôi phục tệp vừa xóa (\(repoTrash.count))")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.amber)
                            Spacer()
                            Image(systemName: showFileTrash ? "chevron.up" : "chevron.down")
                                .font(.system(size: 10))
                                .foregroundColor(ZeroTheme.amber)
                        }
                    }
                    .buttonStyle(.plain)

                    if showFileTrash {
                        ForEach(repoTrash) { rec in
                            HStack(spacing: 8) {
                                Text(rec.path)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textPrimary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Spacer()
                                Button(action: { vm.restoreDeletedGitHubFile(rec) }) {
                                    Text("↩ Khôi phục")
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(ZeroTheme.green)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(ZeroTheme.badgeGreenBg)
                                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
                .padding(9)
                .background(ZeroTheme.badgeAmberBg.opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(ZeroTheme.amber.opacity(0.4), lineWidth: 1))
            }

            if let delFile = confirmDeleteFile {
                HStack(spacing: 8) {
                    Text("Xóa \(delFile.name)? (Có thể khôi phục)")
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.red)
                        .lineLimit(1)
                    Spacer()
                    Button(action: {
                        confirmDeleteFile = nil
                        vm.deleteExplorerFile(delFile)
                    }) {
                        Text("Xóa")
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.red)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(ZeroTheme.badgeRedBg)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button(action: { confirmDeleteFile = nil }) {
                        Text("Hủy")
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(ZeroTheme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(ZeroTheme.bgBtnMuted)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(9)
                .background(ZeroTheme.bgInput)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }

            if vm.isLoadingContents {
                HStack(spacing: 8) {
                    LiveSpinArc(color: ZeroTheme.cyan, size: 14)
                    Text("Đang đọc cây thư mục...")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .padding(.vertical, 20)
            } else if vm.explorerItems.isEmpty {
                Text("○ Thư mục đang trống")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                    .padding(.vertical, 20)
            } else {
                VStack(spacing: 7) {
                    ForEach(vm.explorerItems) { item in
                        HStack(spacing: 8) {
                            Button(action: {
                                if item.isDirectory {
                                    vm.navigateExplorerFolder(item.path)
                                } else {
                                    vm.openExplorerFileForEditing(item)
                                }
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: item.isDirectory ? "folder.fill" : "doc.text")
                                        .font(.system(size: 13))
                                        .foregroundColor(item.isDirectory ? ZeroTheme.amber : ZeroTheme.cyan)
                                        .frame(width: 18)
                                    Text(item.name)
                                        .font(.system(size: 12.2, weight: .medium, design: .monospaced))
                                        .foregroundColor(ZeroTheme.textPrimary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Spacer()
                                    if item.isDirectory {
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 10.5))
                                            .foregroundColor(ZeroTheme.textMuted)
                                    } else {
                                        Text(ByteFormatter.format(item.size))
                                            .font(.system(size: 10, design: .monospaced))
                                            .monospacedDigit()
                                            .foregroundColor(ZeroTheme.textMuted)
                                    }
                                }
                            }
                            .buttonStyle(.plain)

                            if !item.isDirectory {
                                Button(action: { vm.openExplorerFileForEditing(item) }) {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(ZeroTheme.amber)
                                        .frame(width: 27, height: 27)
                                        .background(ZeroTheme.badgeAmberBg.opacity(0.85))
                                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .disabled(vm.isOpeningEditorFile)

                                let isThisDownloading = vm.downloadingFilePath == item.path
                                Button(action: { vm.downloadExplorerFile(item) }) {
                                    Group {
                                        if isThisDownloading {
                                            LiveSpinArc(color: ZeroTheme.cyan, size: 11)
                                        } else {
                                            Image(systemName: "arrow.down.to.line")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundColor(ZeroTheme.cyan)
                                        }
                                    }
                                    .frame(width: 27, height: 27)
                                    .background(ZeroTheme.badgeCyanBg.opacity(0.85))
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .disabled(vm.downloadingFilePath != nil || vm.isDownloadingRepoZip)
                            }

                            if !item.isDirectory && !vm.safeDeleteLockEnabled {
                                Button(action: {
                                    ZeroHaptics.light()
                                    confirmDeleteFile = item
                                }) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                        .foregroundColor(ZeroTheme.red.opacity(0.85))
                                        .frame(width: 27, height: 27)
                                        .background(ZeroTheme.badgeRedBg.opacity(0.6))
                                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
            }
        }
    }

    private func repoCommitsSubTab(repo: GitHubRepo) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("15 COMMIT GẦN NHẤT")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                Spacer()
                Button(action: { vm.loadExplorerBranchesAndMeta() }) {
                    Text("Tải lại")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.cyan)
                }
                .buttonStyle(.plain)
            }

            if vm.isLoadingCommits && vm.explorerCommits.isEmpty {
                HStack(spacing: 8) {
                    LiveSpinArc(color: ZeroTheme.cyan, size: 13)
                    Text("Đang tải lịch sử commit...")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .padding(.vertical, 18)
            } else if vm.explorerCommits.isEmpty {
                Text("Chưa có commit nào trên nhánh này")
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                    .padding(.vertical, 18)
            } else {
                VStack(spacing: 7) {
                    ForEach(vm.explorerCommits) { cm in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 2.5) {
                                Text(cm.firstLineMessage)
                                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textWhite)
                                    .lineLimit(2)
                                Text("\(cm.shortSha) · \(cm.authorName) · \(cm.dateText)")
                                    .font(.system(size: 9.8, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textMuted)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button(action: {
                                UIPasteboard.general.string = "\(cm.shortSha) - \(cm.firstLineMessage)"
                                ZeroHaptics.success()
                                vm.showToast("✓ Đã copy commit \(cm.shortSha)", kind: .ok, duration: 1.8)
                            }) {
                                Text("Copy")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.cyan)
                                    .padding(.horizontal, 8)
                                    .frame(height: 26)
                                    .background(ZeroTheme.bgBtnPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(9)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
            }
        }
    }

    private func repoCloudSubTab(repo: GitHubRepo) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: repo.isPrivate ? "lock.fill" : "globe")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(repo.isPrivate ? ZeroTheme.amber : ZeroTheme.green)
                VStack(alignment: .leading, spacing: 1) {
                    Text(repo.isPrivate ? "Kho Private (Tốn phút build)" : "Kho Public (Đúc miễn phí)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                    Text(repo.isPrivate ? "Bật Public để đúc iOS không giới hạn" : "Mã nguồn đang hiển thị công khai")
                        .font(.system(size: 9.8, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                Spacer(minLength: 4)
                Button(action: {
                    if repo.isPrivate {
                        ZeroHaptics.light()
                        withAnimation(.easeOut(duration: 0.18)) { confirmMakePublicRepo = repo }
                    } else {
                        confirmMakePublicRepo = nil
                        vm.toggleRepoVisibility(repo)
                    }
                }) {
                    HStack(spacing: 4) {
                        if vm.togglingVisibilityRepoId == repo.id {
                            LiveSpinArc(color: ZeroTheme.cyan, size: 10.5)
                        }
                        Text(repo.isPrivate ? "Bật Public" : "Khóa Private")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(repo.isPrivate ? ZeroTheme.green : ZeroTheme.amber)
                    .padding(.horizontal, 9)
                    .frame(height: 29)
                    .background(repo.isPrivate ? ZeroTheme.badgeGreenBg : ZeroTheme.badgeAmberBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(vm.togglingVisibilityRepoId != nil)
            }
            .padding(10)
            .background(ZeroTheme.bgInput)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke((repo.isPrivate ? ZeroTheme.amber : ZeroTheme.green).opacity(0.32), lineWidth: 1))

            if let pubTarget = confirmMakePublicRepo, pubTarget.id == repo.id {
                makePublicConfirmBanner(repo: pubTarget)
            }

            HStack(spacing: 8) {
                Button(action: {
                    vm.selectIOSRepo(repo.fullName)
                    vm.selectedTab = .iosBuild
                    vm.showToast("✓ Đặt \(repo.name) làm kho Đúc IPA", kind: .ok)
                }) {
                    Text("Dùng Đúc IPA")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.cyan)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(ZeroTheme.bgBtnPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                Button(action: {
                    vm.selectServerRepo(repo.fullName)
                    vm.selectedTab = .serverPush
                    vm.showToast("✓ Đặt \(repo.name) làm kho Server", kind: .ok)
                }) {
                    Text("Dùng Đẩy Server")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.green)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(ZeroTheme.badgeGreenBg)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Button(action: { vm.downloadExplorerRepoZip(repo) }) {
                    HStack(spacing: 5) {
                        if vm.isDownloadingRepoZip {
                            LiveSpinArc(color: ZeroTheme.cyan, size: 11)
                            Text("Đang tải...").font(.system(size: 11, weight: .semibold, design: .monospaced))
                        } else {
                            Image(systemName: "arrow.down.circle.fill").font(.system(size: 12))
                            Text("Tải .zip").font(.system(size: 11, weight: .semibold, design: .monospaced))
                        }
                    }
                    .foregroundColor(ZeroTheme.cyan)
                    .frame(maxWidth: .infinity).frame(height: 35)
                    .background(ZeroTheme.badgeCyanBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(ZeroScaleButtonStyle())
                .disabled(vm.isDownloadingRepoZip || vm.downloadingFilePath != nil || vm.isExportingSourceTxt)

                Button(action: { vm.exportExplorerRepoToTxt(repo) }) {
                    HStack(spacing: 5) {
                        if vm.isExportingSourceTxt {
                            LiveSpinArc(color: ZeroTheme.green, size: 11)
                            Text("Đang xuất...").font(.system(size: 11, weight: .bold, design: .monospaced))
                        } else {
                            Image(systemName: "doc.text.fill").font(.system(size: 11.5))
                            Text("Xuất .txt (AI)").font(.system(size: 11, weight: .bold, design: .monospaced))
                        }
                    }
                    .foregroundColor(ZeroTheme.green)
                    .frame(maxWidth: .infinity).frame(height: 35)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(ZeroScaleButtonStyle())
                .disabled(vm.isDownloadingRepoZip || vm.downloadingFilePath != nil || vm.isExportingSourceTxt)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("DỌN RÁC CLOUD GITHUB")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.amber)
                    Spacer()
                    Text("\(vm.repoArtifactsCount) gói · \(ByteFormatter.format(vm.repoArtifactsTotalBytes))")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }

                HStack(spacing: 8) {
                    Button(action: { vm.cleanStuckGitHubQueue(for: repo) }) {
                        HStack(spacing: 4) {
                            if vm.isCleaningCloudQueue {
                                LiveSpinArc(color: ZeroTheme.amber, size: 10.5)
                            } else {
                                Image(systemName: "xmark.circle.fill").font(.system(size: 11))
                            }
                            Text("Dọn Queue Treo")
                                .font(.system(size: 10.8, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.amber)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(ZeroTheme.badgeAmberBg)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())
                    .disabled(vm.isCleaningCloudQueue)

                    Button(action: { vm.cleanOldGitHubArtifacts(for: repo, keepLatest: 1) }) {
                        HStack(spacing: 4) {
                            if vm.isCleaningCloudArtifacts {
                                LiveSpinArc(color: ZeroTheme.cyan, size: 10.5)
                            } else {
                                Image(systemName: "sparkles").font(.system(size: 11))
                            }
                            Text("Xóa Artifact Cũ")
                                .font(.system(size: 10.8, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.cyan)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(ZeroTheme.bgBtnPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(ZeroScaleButtonStyle())
                    .disabled(vm.isCleaningCloudArtifacts)
                }
            }
            .padding(10)
            .background(ZeroTheme.bgInput)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.hairline, lineWidth: 1))
        }
    }

    private func makePublicConfirmBanner(repo: GitHubRepo) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(ZeroTheme.amber)
                Text("Mở Public cho '\(repo.name)'?")
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                    .lineLimit(1)
            }
            Text("Kho Public được đúc iOS miễn phí không giới hạn phút, nhưng mã nguồn sẽ hiển thị công khai (tránh bật với kho chứa mật khẩu/backend).")
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button(action: {
                    confirmMakePublicRepo = nil
                    vm.toggleRepoVisibility(repo)
                }) {
                    Text("Xác nhận bật Public")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.green)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(ZeroTheme.badgeGreenBg)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ZeroTheme.green.opacity(0.55), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button(action: { confirmMakePublicRepo = nil }) {
                    Text("Hủy")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(ZeroTheme.bgBtnMuted)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(ZeroTheme.badgeAmberBg.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ZeroTheme.amber.opacity(0.48), lineWidth: 1))
    }

    @ViewBuilder
    private var downloadedFileBanner: some View {
        if let downloadedURL = vm.lastDownloadedExplorerFileURL {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 13))
                    .foregroundColor(ZeroTheme.green)
                VStack(alignment: .leading, spacing: 1) {
                    Text(downloadedURL.lastPathComponent)
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text("Đã lưu Tệp · \(ByteFormatter.format(vm.lastDownloadedExplorerFileSize))")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(ZeroTheme.green)
                }
                Spacer(minLength: 4)
                Button(action: { vm.shareLastDownloadedExplorerFile() }) {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 10.5, weight: .bold))
                        Text("Chia sẻ")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(ZeroTheme.green.opacity(0.45), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Button(action: { vm.dismissLastDownloadedExplorerFile() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(ZeroTheme.textMuted)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(ZeroTheme.badgeGreenBg.opacity(0.4))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(ZeroTheme.green.opacity(0.4), lineWidth: 1)
            )
        }
    }
}
