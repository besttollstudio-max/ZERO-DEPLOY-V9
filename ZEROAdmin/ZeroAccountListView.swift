import SwiftUI

enum AccountSheetKind: Identifiable {
    case create
    case edit(UUID)
    case balance(UUID)
    case orders(UUID)
    case notify(UUID)
    case password(UUID)

    var id: String {
        switch self {
        case .create:            return "create"
        case .edit(let id):      return "edit-\(id.uuidString)"
        case .balance(let id):   return "balance-\(id.uuidString)"
        case .orders(let id):    return "orders-\(id.uuidString)"
        case .notify(let id):    return "notify-\(id.uuidString)"
        case .password(let id):  return "password-\(id.uuidString)"
        }
    }
}

/// Card 3 (Mục Danh Sách Tài Khoản): Giữ nguyên Logo + Thẻ Trạng Thái phía trên,
/// bên dưới là danh sách tài khoản bấm bung chi tiết đầy đủ ngay tại chỗ + 6 nút thao tác.
struct ZeroAccountListView: View {
    @ObservedObject var store: ZeroAdminStore

    @State private var searchText: String = ""
    @State private var selectedFilter: ZeroAccountFilter = .all
    @State private var activeSheet: AccountSheetKind? = nil

    private var filteredList: [ZeroAccount] {
        store.filteredAccounts(query: searchText, filter: selectedFilter)
    }

    var body: some View {
        VStack(spacing: 10) {
            headerBar

            Rectangle()
                .fill(ZeroTheme.hairline)
                .frame(height: 1)
                .padding(.horizontal, -12)

            searchBar

            filterTabs

            ScrollView(.vertical, showsIndicators: false) {
                if filteredList.isEmpty {
                    emptyStateView
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredList) { account in
                            let isExpanded = store.expandedAccountID == account.id
                            accountCard(account, isExpanded: isExpanded)
                        }
                    }
                    .padding(.bottom, 6)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(ZeroTheme.bgInner)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(ZeroTheme.borderCard, lineWidth: 1)
        )
        .sheet(item: $activeSheet) { kind in
            ZeroAccountSheetHost(store: store, kind: kind)
        }
    }

    // MARK: - Header Bar
    private var headerBar: some View {
        HStack(spacing: 7) {
            HStack(spacing: 7) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(ZeroTheme.cyan)
                Text("TÀI KHOẢN (\(store.totalAccountsCount))")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundColor(ZeroTheme.textWhite)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button {
                ZeroHaptics.light()
                activeSheet = .create
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                    Text("Tạo")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                }
                .foregroundColor(ZeroTheme.green)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(ZeroTheme.badgeGreenBg)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(ZeroTheme.borderGreen, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            Button {
                store.refreshAccountsList()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(ZeroTheme.cyan)
                    .rotationEffect(.degrees(store.isSyncing ? 360 : 0))
                    .animation(
                        store.isSyncing
                            ? .linear(duration: 0.7).repeatForever(autoreverses: false)
                            : .default,
                        value: store.isSyncing
                    )
                    .frame(width: 28, height: 27)
                    .background(ZeroTheme.bgRow)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            Button {
                store.returnToMenu()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .bold))
                    Text("Menu")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                }
                .foregroundColor(ZeroTheme.textSecondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(ZeroTheme.bgRow)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Search Bar
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundColor(ZeroTheme.textMuted)

            ZStack(alignment: .leading) {
                if searchText.isEmpty {
                    Text("Tìm UID, tên, email, SĐT...")
                        .font(.system(size: 12, weight: .regular, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                TextField("", text: $searchText)
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundColor(ZeroTheme.textPrimary)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
            }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(ZeroTheme.bgInput)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
        )
    }

    // MARK: - Filter Tabs
    private var filterTabs: some View {
        HStack(spacing: 6) {
            filterButton(title: "Tất cả (\(store.totalAccountsCount))", tab: .all)
            filterButton(title: "Online (\(store.onlineAccountsCount))", tab: .online)
            filterButton(title: "Đã khóa (\(store.lockedAccountsCount))", tab: .locked)
        }
    }

    private func filterButton(title: String, tab: ZeroAccountFilter) -> some View {
        let isSelected = selectedFilter == tab
        return Button {
            ZeroHaptics.soft()
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedFilter = tab
            }
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .semibold : .medium, design: .monospaced))
                .foregroundColor(isSelected ? ZeroTheme.cyan : ZeroTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isSelected ? ZeroTheme.badgeCyanBg : ZeroTheme.bgRow)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(isSelected ? ZeroTheme.borderCyan : ZeroTheme.borderRow, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Account Card (Collapsed + Expanded Accordion)
    private func accountCard(_ account: ZeroAccount, isExpanded: Bool) -> some View {
        VStack(spacing: 0) {
            Button {
                store.toggleExpandedAccount(account.id)
            } label: {
                if isExpanded {
                    expandedHeader(account)
                } else {
                    collapsedRow(account)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                Rectangle()
                    .fill(ZeroTheme.hairline)
                    .frame(height: 1)
                    .padding(.horizontal, 12)

                VStack(spacing: 8.5) {
                    infoRow(label: "Email", value: account.email)
                    infoRow(label: "Số dư ví", value: ZeroFormatter.vnd(account.balance), valueColor: ZeroTheme.textWhite)
                    infoRow(label: "Tổng nạp", value: ZeroFormatter.vnd(account.totalDeposited))
                    infoRow(label: "Ngày tạo", value: account.createdAt)
                    infoRow(label: "Đăng nhập cuối", value: account.lastLogin)
                    infoRow(label: "Địa chỉ IP", value: account.ipAddress)
                    infoRow(label: "Thiết bị", value: account.deviceInfo)
                    infoRow(label: "Đơn hàng", value: account.ordersSummary)
                    infoRow(
                        label: "Trạng thái",
                        value: account.displayStatusDetail,
                        valueColor: account.isLocked ? ZeroTheme.red : ZeroTheme.textPrimary
                    )
                }
                .padding(.horizontal, 12)
                .padding(.top, 11)
                .padding(.bottom, 12)

                actionGrid(for: account)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 11)
            }
        }
        .background(isExpanded ? ZeroTheme.bgRow : ZeroTheme.bgRow.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isExpanded ? ZeroTheme.borderActive : ZeroTheme.borderRow, lineWidth: 1)
        )
    }

    private func collapsedRow(_ account: ZeroAccount) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(ZeroTheme.bgAvatar)
                    .frame(width: 34, height: 34)
                Image(systemName: "person.fill")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(ZeroTheme.textSecondary)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("UID \(account.uid)")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)

                HStack(spacing: 5) {
                    Text(account.username)
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)

                    Text("·")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)

                    tierBadge(account.tier, isVIP: account.isVIP)
                }

                Text(account.email)
                    .font(.system(size: 10.5, weight: .regular, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            statusBadge(account.status, uppercase: false)

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(ZeroTheme.textMuted.opacity(0.75))
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func expandedHeader(_ account: ZeroAccount) -> some View {
        HStack(alignment: .center, spacing: 10) {
            ZStack {
                Circle()
                    .fill(ZeroTheme.bgAvatar)
                    .frame(width: 36, height: 36)
                Image(systemName: "person.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(ZeroTheme.textWhite)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("UID \(account.uid)")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)

                Text(account.username)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    statusBadge(account.status, uppercase: true)
                    tierBadge(account.tier, isVIP: account.isVIP)
                }
            }

            Spacer(minLength: 6)

            HStack(spacing: 4) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("Thu gọn")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
            }
            .foregroundColor(ZeroTheme.textMuted)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }

    private func statusBadge(_ status: ZeroAccountStatus, uppercase: Bool) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(status.dotColor)
                .frame(width: 6, height: 6)
            Text(uppercase ? status.upperBadgeText : status.badgeText)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(status.textColor)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(status.badgeBg)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .strokeBorder(status.badgeBorder, lineWidth: 1)
        )
    }

    private func tierBadge(_ tier: String, isVIP: Bool) -> some View {
        Text(tier)
            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
            .foregroundColor(isVIP ? ZeroTheme.amber : ZeroTheme.textSecondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(isVIP ? ZeroTheme.badgeAmberBg : ZeroTheme.bgInput)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(isVIP ? ZeroTheme.borderAmber : ZeroTheme.borderRow, lineWidth: 1)
            )
    }

    private func infoRow(label: String, value: String, valueColor: Color = ZeroTheme.textPrimary) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .font(.system(size: 11, weight: .regular, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
    }

    private func actionGrid(for account: ZeroAccount) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                actionButton(
                    title: "Sửa TK",
                    icon: "pencil",
                    tint: ZeroTheme.textPrimary,
                    bg: ZeroTheme.bgInput,
                    border: ZeroTheme.borderRow
                ) {
                    ZeroHaptics.light()
                    activeSheet = .edit(account.id)
                }

                actionButton(
                    title: "Cộng/Trừ tiền",
                    icon: "creditcard.fill",
                    tint: ZeroTheme.textPrimary,
                    bg: ZeroTheme.bgInput,
                    border: ZeroTheme.borderRow
                ) {
                    ZeroHaptics.light()
                    activeSheet = .balance(account.id)
                }

                actionButton(
                    title: account.isLocked ? "Mở khóa TK" : "Khóa tài khoản",
                    icon: account.isLocked ? "lock.open.fill" : "lock.fill",
                    tint: account.isLocked ? ZeroTheme.green : ZeroTheme.red,
                    bg: account.isLocked ? ZeroTheme.badgeGreenBg : ZeroTheme.badgeRedBg,
                    border: account.isLocked ? ZeroTheme.borderGreen : ZeroTheme.borderRed
                ) {
                    store.toggleLockAccount(id: account.id)
                }
            }

            HStack(spacing: 6) {
                actionButton(
                    title: "Lịch sử đơn",
                    icon: "folder.fill",
                    tint: ZeroTheme.textPrimary,
                    bg: ZeroTheme.bgInput,
                    border: ZeroTheme.borderRow
                ) {
                    ZeroHaptics.light()
                    activeSheet = .orders(account.id)
                }

                actionButton(
                    title: "Gửi thông báo",
                    icon: "bubble.left.fill",
                    tint: ZeroTheme.textPrimary,
                    bg: ZeroTheme.bgInput,
                    border: ZeroTheme.borderRow
                ) {
                    ZeroHaptics.light()
                    activeSheet = .notify(account.id)
                }

                actionButton(
                    title: "Đổi mật khẩu",
                    icon: "key.fill",
                    tint: ZeroTheme.textPrimary,
                    bg: ZeroTheme.bgInput,
                    border: ZeroTheme.borderRow
                ) {
                    ZeroHaptics.light()
                    activeSheet = .password(account.id)
                }
            }
        }
    }

    private func actionButton(
        title: String,
        icon: String,
        tint: Color,
        bg: Color,
        border: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 24, weight: .light))
                .foregroundColor(ZeroTheme.textMuted)
            Text("Không tìm thấy tài khoản phù hợp")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}
