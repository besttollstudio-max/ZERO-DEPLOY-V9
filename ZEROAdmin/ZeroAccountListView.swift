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

struct ZeroAccountListView: View {
    @ObservedObject var store: ZeroAdminStore

    @State private var searchText: String = ""
    @State private var selectedFilter: ZeroAccountFilter = .all
    @State private var activeSheet: AccountSheetKind? = nil

    private var filteredList: [ZeroAccount] {
        store.filteredAccounts(query: searchText, filter: selectedFilter)
    }

    var body: some View {
        let cut: CGFloat = 10

        VStack(spacing: 0) {
            ZeroArmorHeaderBar(
                icon: "person.2.fill",
                title: "[03] TÀI KHOẢN · IDENTITY VAULT",
                accent: ZeroTheme.hazardYellow,
                headerBg: Color(red: 46/255, green: 34/255, blue: 14/255),
                rightBadge: "LIVE SYNC",
                showHazardTicks: true,
                hazardColor: ZeroTheme.goldBorder,
                barHeight: 24
            )

            VStack(spacing: 8) {
                actionToolbar
                searchBar
                filterTabs

                ScrollView(.vertical, showsIndicators: false) {
                    if filteredList.isEmpty {
                        emptyStateView
                    } else {
                        LazyVStack(spacing: 8) {
                            ForEach(filteredList) { account in
                                let isExpanded = store.expandedAccountID == account.id
                                if isExpanded {
                                    expandedDossierCard(account)
                                } else {
                                    collapsedAccountRow(account)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                        .padding(.bottom, 6)
                    }
                }
            }
            .padding(10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(
            LinearGradient(
                colors: [ZeroTheme.bgOliveDeep, ZeroTheme.bgArmorDeep],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(ZeroChamferedShape(cut: cut))
        .overlay(
            ZeroArmorRimOverlay(
                primary: ZeroTheme.goldBorder,
                secondary: ZeroTheme.goldDimBorder,
                cut: cut,
                lineWidth: 1.4,
                showInnerBevel: true,
                showSidePillars: false,
                showNotchBars: true
            )
        )
        .sheet(item: $activeSheet) { kind in
            ZeroAccountSheetHost(store: store, kind: kind)
        }
    }

    private var actionToolbar: some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(ZeroTheme.green)
                    .frame(width: 5.5, height: 5.5)
                Text("\(store.totalAccountsCount) HỒ SƠ")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
            }

            Spacer(minLength: 4)

            Button {
                ZeroHaptics.light()
                activeSheet = .create
            } label: {
                Text("[ + TẠO ]")
                    .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                    .foregroundColor(ZeroTheme.green)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 5.5)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(ZeroChamferedShape(cut: 4))
                    .overlay(
                        ZeroChamferedShape(cut: 4)
                            .stroke(ZeroTheme.green.opacity(0.92), lineWidth: 1.0)
                    )
            }
            .buttonStyle(.plain)

            Button {
                store.refreshAccountsList()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 10.5, weight: .heavy))
                    .foregroundColor(ZeroTheme.hazardYellow)
                    .rotationEffect(.degrees(store.isSyncing ? 360 : 0))
                    .animation(
                        store.isSyncing
                            ? .linear(duration: 0.7).repeatForever(autoreverses: false)
                            : .default,
                        value: store.isSyncing
                    )
                    .frame(width: 28, height: 26)
                    .background(ZeroTheme.bgRow)
                    .clipShape(ZeroChamferedShape(cut: 4))
                    .overlay(
                        ZeroChamferedShape(cut: 4)
                            .stroke(ZeroTheme.goldBorder, lineWidth: 0.9)
                    )
            }
            .buttonStyle(.plain)

            Button {
                store.returnToMenu()
            } label: {
                HStack(spacing: 2.5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.2, weight: .black))
                    Text("Menu")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                .foregroundColor(ZeroTheme.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5.5)
                .background(ZeroTheme.bgRow)
                .clipShape(ZeroChamferedShape(cut: 4))
                .overlay(
                    ZeroChamferedShape(cut: 4)
                        .stroke(ZeroTheme.borderRow, lineWidth: 0.9)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(ZeroTheme.hazardYellow)

            ZStack(alignment: .leading) {
                if searchText.isEmpty {
                    Text("Tìm UID, tên, email, SĐT...")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                TextField("", text: $searchText)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
            }

            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12.5))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .buttonStyle(.plain)
            }

            Text("SCAN")
                .font(.system(size: 8.4, weight: .heavy, design: .monospaced))
                .tracking(0.8)
                .foregroundColor(ZeroTheme.hazardYellow)
                .padding(.horizontal, 6.5)
                .padding(.vertical, 2.5)
                .background(ZeroTheme.hazardYellow.opacity(0.14))
                .clipShape(ZeroChamferedShape(cut: 3))
                .overlay(
                    ZeroChamferedShape(cut: 3)
                        .stroke(ZeroTheme.goldBorder, lineWidth: 0.8)
                )
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.45))
        .clipShape(ZeroChamferedShape(cut: 6))
        .overlay(
            ZeroChamferedShape(cut: 6)
                .stroke(ZeroTheme.goldBorder, lineWidth: 1.0)
        )
    }

    private var filterTabs: some View {
        HStack(spacing: 6) {
            filterButton(title: "[ TẤT CẢ · \(store.totalAccountsCount) ]", tab: .all, activeColor: ZeroTheme.hazardYellow)
            filterButton(title: "[ ONLINE · \(store.onlineAccountsCount) ]", tab: .online, activeColor: ZeroTheme.green)
            filterButton(title: "[ LOCKED · \(store.lockedAccountsCount) ]", tab: .locked, activeColor: ZeroTheme.red)
        }
    }

    private func filterButton(title: String, tab: ZeroAccountFilter, activeColor: Color) -> some View {
        let isSelected = selectedFilter == tab
        return Button {
            ZeroHaptics.soft()
            withAnimation(.easeInOut(duration: 0.16)) { selectedFilter = tab }
        } label: {
            Text(title)
                .font(.system(size: 9.2, weight: isSelected ? .heavy : .semibold, design: .monospaced))
                .foregroundColor(isSelected ? activeColor : ZeroTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6.5)
                .padding(.horizontal, 3)
                .background(isSelected ? activeColor.opacity(0.16) : Color.black.opacity(0.38))
                .clipShape(ZeroChamferedShape(cut: 5))
                .overlay(
                    ZeroChamferedShape(cut: 5)
                        .stroke(isSelected ? activeColor : ZeroTheme.borderRow, lineWidth: isSelected ? 1.1 : 0.85)
                )
        }
        .buttonStyle(.plain)
    }

    private func collapsedAccountRow(_ account: ZeroAccount) -> some View {
        let isLocked = account.isLocked
        let leftBarColor: Color = isLocked
            ? ZeroTheme.red
            : (account.status == .online ? ZeroTheme.green : ZeroTheme.hazardYellow)
        let rowBg: Color = isLocked
            ? ZeroTheme.badgeRedBg.opacity(0.78)
            : Color.black.opacity(0.46)

        return Button {
            store.toggleExpandedAccount(account.id)
        } label: {
            HStack(spacing: 9) {
                Rectangle()
                    .fill(leftBarColor)
                    .frame(width: 3, height: 38)

                ZeroHexAvatarView(initials: account.initials, accent: leftBarColor, size: 34, showRadarRing: false)

                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 5) {
                        Text(account.uid)
                            .font(.system(size: 9.0, weight: .heavy, design: .monospaced))
                            .foregroundColor(isLocked ? ZeroTheme.neonRed : ZeroTheme.textMuted)
                        tierBadge(account.tier, isVIP: account.isVIP)
                    }

                    Text(account.username)
                        .font(.system(size: 11.8, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)

                    Text(ZeroFormatter.vnd(account.balance))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(isLocked ? ZeroTheme.neonRed : ZeroTheme.green)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 4) {
                    statusBadge(account.status)
                    HStack(spacing: 2) {
                        Text("HỒ SƠ")
                            .font(.system(size: 7.8, weight: .heavy, design: .monospaced))
                            .foregroundColor(isLocked ? ZeroTheme.neonRed : ZeroTheme.textMuted)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8.2, weight: .black))
                            .foregroundColor(isLocked ? ZeroTheme.neonRed : leftBarColor)
                    }
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 9)
            .background(rowBg)
            .clipShape(ZeroChamferedShape(cut: 7))
            .overlay(
                ZeroChamferedShape(cut: 7)
                    .stroke(isLocked ? ZeroTheme.red : leftBarColor.opacity(0.55), lineWidth: isLocked ? 1.3 : 0.95)
            )
            .contentShape(ZeroChamferedShape(cut: 7))
        }
        .buttonStyle(.plain)
    }

    private func expandedDossierCard(_ account: ZeroAccount) -> some View {
        let isLocked = account.isLocked
        let primary: Color = isLocked ? ZeroTheme.red : ZeroTheme.hazardYellow
        let secondary: Color = isLocked ? ZeroTheme.neonRed : ZeroTheme.amber
        let cut: CGFloat = 9

        return VStack(spacing: 0) {
            ZeroArmorHeaderBar(
                icon: isLocked ? "lock.shield.fill" : "person.crop.rectangle.fill",
                title: "UID \(account.uid) · \(account.securityHeaderCode)",
                accent: isLocked ? ZeroTheme.neonRed : primary,
                headerBg: isLocked ? ZeroTheme.badgeRedBg : Color(red: 48/255, green: 34/255, blue: 12/255),
                rightBadge: account.status.upperBadgeText,
                showHazardTicks: true,
                hazardColor: primary,
                barHeight: 22
            )

            VStack(spacing: 9) {
                Button {
                    store.toggleExpandedAccount(account.id)
                } label: {
                    HStack(spacing: 11) {
                        ZeroHexAvatarView(initials: account.initials, accent: primary, secondaryAccent: secondary, size: 40, showRadarRing: true)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(account.username)
                                .font(.system(size: 13.0, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)

                            HStack(spacing: 6) {
                                statusBadge(account.status)
                                tierBadge(account.tier, isVIP: account.isVIP)
                            }

                            Text("SĐT: \(account.phone)")
                                .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 2)

                        VStack(spacing: 2) {
                            Image(systemName: "chevron.up")
                                .font(.system(size: 9.5, weight: .black))
                            Text("GỌN")
                                .font(.system(size: 8.0, weight: .heavy, design: .monospaced))
                        }
                        .foregroundColor(primary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                VStack(spacing: 5.5) {
                    HStack(spacing: 5.5) {
                        specCell(label: "SỐ DƯ VÍ", value: ZeroFormatter.vnd(account.balance), valueColor: ZeroTheme.green, borderTint: ZeroTheme.green.opacity(0.55))
                        specCell(label: "TỔNG NẠP", value: ZeroFormatter.vnd(account.totalDeposited), valueColor: ZeroTheme.hazardYellow, borderTint: ZeroTheme.borderRow)
                    }
                    HStack(spacing: 5.5) {
                        specCell(label: "EMAIL", value: account.email, valueColor: ZeroTheme.textPrimary, borderTint: ZeroTheme.borderRow)
                        specCell(label: "ĐƠN HÀNG", value: account.ordersSummary, valueColor: ZeroTheme.hazardYellow, borderTint: ZeroTheme.borderRow)
                    }
                    HStack(spacing: 5.5) {
                        specCell(label: "ĐỊA CHỈ IP", value: account.ipAddress, valueColor: ZeroTheme.textSecondary, borderTint: ZeroTheme.borderRow)
                        specCell(label: "THIẾT BỊ", value: account.deviceInfo, valueColor: ZeroTheme.textSecondary, borderTint: ZeroTheme.borderRow)
                    }
                    HStack(spacing: 5.5) {
                        specCell(label: "ĐĂNG NHẬP CUỐI", value: account.lastLogin, valueColor: ZeroTheme.textSecondary, borderTint: ZeroTheme.borderRow)
                        specCell(label: "TRẠNG THÁI", value: account.displayStatusDetail, valueColor: isLocked ? ZeroTheme.neonRed : ZeroTheme.green, borderTint: isLocked ? ZeroTheme.red.opacity(0.7) : ZeroTheme.borderRow)
                    }
                }

                tacticalActionGrid(for: account)
            }
            .padding(10)
        }
        .background(
            LinearGradient(
                colors: isLocked ? [ZeroTheme.bgCrimsonDeep, ZeroTheme.bgArmorDeep] : [ZeroTheme.bgOliveDeep, ZeroTheme.bgArmorDeep],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(ZeroChamferedShape(cut: cut))
        .overlay(
            ZeroArmorRimOverlay(
                primary: primary,
                secondary: secondary,
                cut: cut,
                lineWidth: 1.45,
                showInnerBevel: true,
                showSidePillars: true,
                pillarColor: primary,
                showNotchBars: false
            )
        )
    }

    private func specCell(label: String, value: String, valueColor: Color, borderTint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2.5) {
            Text(label)
                .font(.system(size: 7.8, weight: .heavy, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                .foregroundColor(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.70)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 7.5)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.45))
        .clipShape(ZeroChamferedShape(cut: 4))
        .overlay(
            ZeroChamferedShape(cut: 4)
                .stroke(borderTint, lineWidth: 0.8)
        )
    }

    private func tacticalActionGrid(for account: ZeroAccount) -> some View {
        VStack(spacing: 5.5) {
            HStack(spacing: 5.5) {
                tacticalCommandButton(title: "Sửa TK", icon: "pencil", tint: ZeroTheme.cyan, bg: ZeroTheme.badgeCyanBg.opacity(0.8), border: ZeroTheme.cyan.opacity(0.75)) {
                    ZeroHaptics.light(); activeSheet = .edit(account.id)
                }
                tacticalCommandButton(title: "Cộng/Trừ ví", icon: "creditcard.fill", tint: ZeroTheme.green, bg: ZeroTheme.badgeGreenBg.opacity(0.82), border: ZeroTheme.green.opacity(0.75)) {
                    ZeroHaptics.light(); activeSheet = .balance(account.id)
                }
                tacticalCommandButton(
                    title: account.isLocked ? "Mở khóa TK" : "Khóa TK",
                    icon: account.isLocked ? "lock.open.fill" : "lock.fill",
                    tint: account.isLocked ? ZeroTheme.green : ZeroTheme.neonRed,
                    bg: account.isLocked ? ZeroTheme.badgeGreenBg : ZeroTheme.badgeRedBg,
                    border: account.isLocked ? ZeroTheme.green : ZeroTheme.red
                ) {
                    store.toggleLockAccount(id: account.id)
                }
            }
            HStack(spacing: 5.5) {
                tacticalCommandButton(title: "Lịch sử đơn", icon: "folder.fill", tint: ZeroTheme.hazardYellow, bg: ZeroTheme.badgeAmberBg.opacity(0.72), border: ZeroTheme.hazardYellow.opacity(0.72)) {
                    ZeroHaptics.light(); activeSheet = .orders(account.id)
                }
                tacticalCommandButton(title: "Thông báo", icon: "bubble.left.fill", tint: ZeroTheme.quantumLilac, bg: ZeroTheme.badgePurpleBg.opacity(0.78), border: ZeroTheme.borderPurple) {
                    ZeroHaptics.light(); activeSheet = .notify(account.id)
                }
                tacticalCommandButton(title: "Đổi mật khẩu", icon: "key.fill", tint: ZeroTheme.amber, bg: ZeroTheme.bgInput, border: ZeroTheme.amber.opacity(0.75)) {
                    ZeroHaptics.light(); activeSheet = .password(account.id)
                }
            }
        }
    }

    private func tacticalCommandButton(title: String, icon: String, tint: Color, bg: Color, border: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 3.5) {
                Image(systemName: icon).font(.system(size: 9.5, weight: .bold))
                Text(title).font(.system(size: 9.2, weight: .heavy, design: .monospaced)).lineLimit(1).minimumScaleFactor(0.70)
            }
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
            .background(bg)
            .clipShape(ZeroChamferedShape(cut: 4))
            .overlay(ZeroChamferedShape(cut: 4).stroke(border, lineWidth: 0.95))
        }
        .buttonStyle(.plain)
    }

    private func statusBadge(_ status: ZeroAccountStatus) -> some View {
        HStack(spacing: 3.5) {
            Circle().fill(status.dotColor).frame(width: 5, height: 5)
            Text(status.upperBadgeText).font(.system(size: 8.8, weight: .heavy, design: .monospaced)).foregroundColor(status.textColor)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(status.badgeBg)
        .clipShape(ZeroChamferedShape(cut: 3))
        .overlay(ZeroChamferedShape(cut: 3).stroke(status.badgeBorder, lineWidth: 0.85))
    }

    private func tierBadge(_ tier: String, isVIP: Bool) -> some View {
        Text(tier)
            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
            .foregroundColor(isVIP ? ZeroTheme.hazardYellow : ZeroTheme.textSecondary)
            .padding(.horizontal, 5.5)
            .padding(.vertical, 1.8)
            .background(isVIP ? ZeroTheme.badgeAmberBg : ZeroTheme.bgInput)
            .clipShape(ZeroChamferedShape(cut: 3))
            .overlay(ZeroChamferedShape(cut: 3).stroke(isVIP ? ZeroTheme.borderAmber : ZeroTheme.borderRow, lineWidth: 0.8))
    }

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 26, weight: .light))
                .foregroundColor(ZeroTheme.hazardYellow.opacity(0.65))
            Text("Không tìm thấy hồ sơ phù hợp")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}
