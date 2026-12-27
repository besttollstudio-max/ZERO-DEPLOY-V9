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
        let palette = store.palette
        let theme = store.currentTheme

        VStack(spacing: 10) {
            headerBar(palette: palette)

            Rectangle()
                .fill(palette.primaryAccent.opacity(0.24))
                .frame(height: 1)
                .padding(.horizontal, -12)

            searchBar(palette: palette)

            filterTabs(palette: palette)

            ScrollView(.vertical, showsIndicators: false) {
                if filteredList.isEmpty {
                    emptyStateView(palette: palette)
                } else {
                    LazyVStack(spacing: 9) {
                        ForEach(filteredList) { account in
                            let isExpanded = store.expandedAccountID == account.id
                            if isExpanded {
                                expandedDossierCard(account, palette: palette, theme: theme)
                            } else {
                                collapsedAccountRow(account, palette: palette)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                    .padding(.bottom, 6)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(palette.cardTintBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.cardBorder, lineWidth: 1.15)
                ZeroHUDCornerBrackets(
                    color: palette.bracketColor.opacity(0.82),
                    secondaryColor: palette.secondaryBracketColor.opacity(0.82),
                    length: 8,
                    lineWidth: theme == .tactical ? 1.8 : 1.25,
                    inset: 4
                )
            }
        )
        .sheet(item: $activeSheet) { kind in
            ZeroAccountSheetHost(store: store, kind: kind)
        }
    }

    // MARK: - Header: [03] TÀI KHOẢN + IDENTITY VAULT · LIVE SYNC
    private func headerBar(palette: ZeroHUDPalette) -> some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text("[03]")
                        .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.primaryAccent)
                    Text("TÀI KHOẢN")
                        .font(.system(size: 12, weight: .heavy, design: .monospaced))
                        .tracking(0.4)
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)
                }

                HStack(spacing: 4) {
                    Circle()
                        .fill(ZeroTheme.green)
                        .frame(width: 5, height: 5)
                    Text("IDENTITY VAULT · LIVE SYNC")
                        .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }

            Spacer(minLength: 4)

            // Nút [ + TẠO ] viền xanh neon
            Button {
                ZeroHaptics.light()
                activeSheet = .create
            } label: {
                Text("[ + TẠO ]")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundColor(ZeroTheme.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(ZeroTheme.badgeGreenBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(ZeroTheme.green.opacity(0.85), lineWidth: 1.1)
                    )
                    .shadow(color: ZeroTheme.green.opacity(0.28), radius: 4)
            }
            .buttonStyle(.plain)

            // Nút đồng bộ
            Button {
                store.refreshAccountsList()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(palette.primaryAccent)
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
                            .strokeBorder(palette.primaryAccent.opacity(0.45), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            // Nút < Menu
            Button {
                store.returnToMenu()
            } label: {
                HStack(spacing: 2.5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .bold))
                    Text("Menu")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                }
                .foregroundColor(ZeroTheme.textSecondary)
                .padding(.horizontal, 8)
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

    // MARK: - Thanh tìm kiếm chìm viền phát sáng có nhãn SCAN ở góc phải
    private func searchBar(palette: ZeroHUDPalette) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.primaryAccent)

            ZStack(alignment: .leading) {
                if searchText.isEmpty {
                    Text("Tìm UID, tên, email, SĐT...")
                        .font(.system(size: 11.5, weight: .regular, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                TextField("", text: $searchText)
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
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

            Text("SCAN")
                .font(.system(size: 8.8, weight: .heavy, design: .monospaced))
                .tracking(0.8)
                .foregroundColor(palette.primaryAccent)
                .padding(.horizontal, 6.5)
                .padding(.vertical, 3)
                .background(palette.primaryAccent.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(palette.primaryAccent.opacity(0.65), lineWidth: 0.8)
                )
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8.5)
        .background(ZeroTheme.bgInput)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(palette.primaryAccent.opacity(0.55), lineWidth: 1.05)
        )
        .shadow(color: palette.primaryAccent.opacity(0.16), radius: 5)
    }

    // MARK: - 3 tab lọc HUD: [ TẤT CẢ ], [ ONLINE ], [ LOCKED ]
    private func filterTabs(palette: ZeroHUDPalette) -> some View {
        HStack(spacing: 6) {
            filterButton(
                title: "[ TẤT CẢ · \(store.totalAccountsCount) ]",
                tab: .all,
                activeColor: palette.primaryAccent
            )
            filterButton(
                title: "[ ONLINE · \(store.onlineAccountsCount) ]",
                tab: .online,
                activeColor: ZeroTheme.green
            )
            filterButton(
                title: "[ LOCKED · \(store.lockedAccountsCount) ]",
                tab: .locked,
                activeColor: ZeroTheme.red
            )
        }
    }

    private func filterButton(title: String, tab: ZeroAccountFilter, activeColor: Color) -> some View {
        let isSelected = selectedFilter == tab
        return Button {
            ZeroHaptics.soft()
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedFilter = tab
            }
        } label: {
            Text(title)
                .font(.system(size: 9.6, weight: isSelected ? .heavy : .medium, design: .monospaced))
                .foregroundColor(isSelected ? activeColor : ZeroTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7.5)
                .padding(.horizontal, 3)
                .background(isSelected ? activeColor.opacity(0.14) : ZeroTheme.bgRow)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(isSelected ? activeColor.opacity(0.85) : ZeroTheme.borderRow, lineWidth: isSelected ? 1.15 : 0.9)
                )
                .shadow(color: isSelected ? activeColor.opacity(0.24) : .clear, radius: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Dòng tài khoản khi thu gọn (Thanh nhấn trái + Avatar lục giác mini + Số dư + Đỏ cảnh báo khi LOCKED)
    private func collapsedAccountRow(_ account: ZeroAccount, palette: ZeroHUDPalette) -> some View {
        let isLocked = account.isLocked
        let leftBarColor: Color = isLocked
            ? ZeroTheme.red
            : (account.status == .online ? ZeroTheme.green : palette.primaryAccent)
        let rowBg: Color = isLocked
            ? ZeroTheme.badgeRedBg.opacity(0.72)
            : ZeroTheme.bgRow.opacity(0.88)
        let rowBorder: Color = isLocked
            ? ZeroTheme.red.opacity(0.75)
            : ZeroTheme.borderRow

        return Button {
            store.toggleExpandedAccount(account.id)
        } label: {
            HStack(spacing: 9) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(leftBarColor)
                    .frame(width: 3, height: 38)
                    .shadow(color: leftBarColor.opacity(0.75), radius: 3)

                ZeroHexAvatarView(
                    initials: account.initials,
                    accent: leftBarColor,
                    size: 34,
                    showRadarRing: false
                )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(account.uid)
                            .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                            .foregroundColor(isLocked ? ZeroTheme.neonRed : ZeroTheme.textMuted)
                        tierBadge(account.tier, isVIP: account.isVIP)
                    }

                    Text(account.username)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)

                    Text(ZeroFormatter.vnd(account.balance))
                        .font(.system(size: 10.2, weight: .bold, design: .monospaced))
                        .foregroundColor(isLocked ? ZeroTheme.neonRed : ZeroTheme.green)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 5) {
                    statusBadge(account.status)
                    HStack(spacing: 2) {
                        Text("HỒ SƠ")
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .foregroundColor(isLocked ? ZeroTheme.neonRed.opacity(0.9) : ZeroTheme.textMuted)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundColor(isLocked ? ZeroTheme.neonRed : palette.primaryAccent)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9.5)
            .background(rowBg)
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(rowBorder, lineWidth: isLocked ? 1.2 : 1.0)
            )
            .shadow(color: isLocked ? ZeroTheme.red.opacity(0.22) : .clear, radius: 6)
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Thẻ tài khoản khi bung chi tiết: "HỒ SƠ ĐỐI TƯỢNG" (Double Neon Bezel + L-Brackets + Kính vân chéo + Hex Avatar Radar + 2-col specs + 2x3 commands)
    private func expandedDossierCard(_ account: ZeroAccount, palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let isLocked = account.isLocked
        let primary: Color = isLocked ? ZeroTheme.red : palette.primaryAccent
        let secondary: Color = isLocked ? ZeroTheme.hazardYellow : palette.secondaryAccent

        return TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let pulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * (isLocked ? 5.2 : 2.6))

            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: primary,
                    secondaryAccent: secondary,
                    showCircuit: theme == .quantum && !isLocked,
                    radialOrigin: UnitPoint(x: 0.22, y: 0.16)
                )

                VStack(spacing: 10) {
                    // Top Dossier Strip: UID + SECURITY: VERIFIED + Thu gọn
                    Button {
                        store.toggleExpandedAccount(account.id)
                    } label: {
                        VStack(spacing: 9) {
                            HStack(spacing: 6) {
                                Text("UID \(account.uid)")
                                    .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                                    .foregroundColor(primary)

                                Text("·")
                                    .foregroundColor(ZeroTheme.textMuted)

                                Text(account.securityHeaderCode)
                                    .font(.system(size: 9.0, weight: .heavy, design: .monospaced))
                                    .foregroundColor(isLocked ? ZeroTheme.neonRed : ZeroTheme.green)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)

                                Spacer(minLength: 4)

                                HStack(spacing: 3) {
                                    Image(systemName: "chevron.up")
                                        .font(.system(size: 9, weight: .bold))
                                    Text("Thu gọn")
                                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                }
                                .foregroundColor(ZeroTheme.textMuted)
                            }

                            // Hero Subject Row: Hex Avatar + Radar Ring + Identity & Badges
                            HStack(spacing: 11) {
                                ZeroHexAvatarView(
                                    initials: account.initials,
                                    accent: primary,
                                    secondaryAccent: secondary,
                                    size: 42,
                                    showRadarRing: true
                                )

                                VStack(alignment: .leading, spacing: 5) {
                                    Text(account.username)
                                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                                        .foregroundColor(ZeroTheme.textWhite)
                                        .lineLimit(1)

                                    HStack(spacing: 6) {
                                        statusBadge(account.status)
                                        tierBadge(account.tier, isVIP: account.isVIP)
                                    }

                                    Text("SĐT: \(account.phone)")
                                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                        .foregroundColor(ZeroTheme.textSecondary)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 2)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Rectangle()
                        .fill(primary.opacity(0.28))
                        .frame(height: 1)

                    // Khung thông số 2 cột sắc nét
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            specCell(
                                label: "SỐ DƯ VÍ",
                                value: ZeroFormatter.vnd(account.balance),
                                valueColor: ZeroTheme.green,
                                borderTint: ZeroTheme.green.opacity(0.45)
                            )
                            specCell(
                                label: "TỔNG NẠP",
                                value: ZeroFormatter.vnd(account.totalDeposited),
                                valueColor: ZeroTheme.hazardYellow,
                                borderTint: ZeroTheme.borderRow
                            )
                        }

                        HStack(spacing: 6) {
                            specCell(
                                label: "EMAIL",
                                value: account.email,
                                valueColor: ZeroTheme.textPrimary,
                                borderTint: ZeroTheme.borderRow
                            )
                            specCell(
                                label: "ĐƠN HÀNG",
                                value: account.ordersSummary,
                                valueColor: palette.primaryAccent,
                                borderTint: ZeroTheme.borderRow
                            )
                        }

                        HStack(spacing: 6) {
                            specCell(
                                label: "ĐỊA CHỈ IP",
                                value: account.ipAddress,
                                valueColor: ZeroTheme.textSecondary,
                                borderTint: ZeroTheme.borderRow
                            )
                            specCell(
                                label: "THIẾT BỊ",
                                value: account.deviceInfo,
                                valueColor: ZeroTheme.textSecondary,
                                borderTint: ZeroTheme.borderRow
                            )
                        }

                        HStack(spacing: 6) {
                            specCell(
                                label: "ĐĂNG NHẬP CUỐI",
                                value: account.lastLogin,
                                valueColor: ZeroTheme.textSecondary,
                                borderTint: ZeroTheme.borderRow
                            )
                            specCell(
                                label: "TRẠNG THÁI",
                                value: account.displayStatusDetail,
                                valueColor: isLocked ? ZeroTheme.neonRed : ZeroTheme.green,
                                borderTint: isLocked ? ZeroTheme.red.opacity(0.6) : ZeroTheme.borderRow
                            )
                        }
                    }

                    // Lưới 2x3 gồm 6 nút lệnh chiến thuật rõ màu ngữ nghĩa
                    tacticalActionGrid(for: account, palette: palette)
                }
                .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                ZeroDoubleNeonBezelOverlay(
                    accent: primary,
                    barAccent: secondary,
                    pulse: pulse,
                    cornerRadius: 13,
                    bracketWidth: theme.cornerBracketWidth,
                    showPlasmaBars: false
                )
            )
            .shadow(color: primary.opacity(0.24 + 0.14 * pulse), radius: 10)
        }
    }

    private func specCell(label: String, value: String, valueColor: Color, borderTint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 10.2, weight: .bold, design: .monospaced))
                .foregroundColor(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 6.5)
        .background(Color.black.opacity(0.36))
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(borderTint, lineWidth: 0.85)
        )
    }

    // Lưới 2x3 (6 nút lệnh chiến thuật rõ màu ngữ nghĩa)
    private func tacticalActionGrid(for account: ZeroAccount, palette: ZeroHUDPalette) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                tacticalCommandButton(
                    title: "Sửa TK",
                    icon: "pencil",
                    tint: ZeroTheme.cyan,
                    bg: ZeroTheme.badgeCyanBg.opacity(0.75),
                    border: ZeroTheme.borderCyan
                ) {
                    ZeroHaptics.light()
                    activeSheet = .edit(account.id)
                }

                tacticalCommandButton(
                    title: "Cộng/Trừ ví",
                    icon: "creditcard.fill",
                    tint: ZeroTheme.green,
                    bg: ZeroTheme.badgeGreenBg.opacity(0.78),
                    border: ZeroTheme.borderGreen
                ) {
                    ZeroHaptics.light()
                    activeSheet = .balance(account.id)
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

            HStack(spacing: 6) {
                tacticalCommandButton(
                    title: "Lịch sử đơn",
                    icon: "folder.fill",
                    tint: ZeroTheme.hazardYellow,
                    bg: ZeroTheme.badgeAmberBg.opacity(0.65),
                    border: ZeroTheme.borderAmber
                ) {
                    ZeroHaptics.light()
                    activeSheet = .orders(account.id)
                }

                tacticalCommandButton(
                    title: "Thông báo",
                    icon: "bubble.left.fill",
                    tint: ZeroTheme.quantumLilac,
                    bg: ZeroTheme.badgePurpleBg.opacity(0.72),
                    border: ZeroTheme.borderPurple
                ) {
                    ZeroHaptics.light()
                    activeSheet = .notify(account.id)
                }

                tacticalCommandButton(
                    title: "Đổi mật khẩu",
                    icon: "key.fill",
                    tint: ZeroTheme.amber,
                    bg: ZeroTheme.bgInput,
                    border: ZeroTheme.borderAmber.opacity(0.85)
                ) {
                    ZeroHaptics.light()
                    activeSheet = .password(account.id)
                }
            }
        }
    }

    private func tacticalCommandButton(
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
                    .font(.system(size: 9.8, weight: .bold))
                Text(title)
                    .font(.system(size: 9.6, weight: .bold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 5)
            .padding(.vertical, 8.5)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(border, lineWidth: 1.0)
            )
        }
        .buttonStyle(.plain)
    }

    private func statusBadge(_ status: ZeroAccountStatus) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(status.dotColor)
                .frame(width: 5.5, height: 5.5)
            Text(status.upperBadgeText)
                .font(.system(size: 9.2, weight: .heavy, design: .monospaced))
                .foregroundColor(status.textColor)
        }
        .padding(.horizontal, 6.5)
        .padding(.vertical, 2.5)
        .background(status.badgeBg)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .strokeBorder(status.badgeBorder, lineWidth: 0.95)
        )
    }

    private func tierBadge(_ tier: String, isVIP: Bool) -> some View {
        Text(tier)
            .font(.system(size: 9.0, weight: .bold, design: .monospaced))
            .foregroundColor(isVIP ? ZeroTheme.hazardYellow : ZeroTheme.textSecondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(isVIP ? ZeroTheme.badgeAmberBg : ZeroTheme.bgInput)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(isVIP ? ZeroTheme.borderAmber : ZeroTheme.borderRow, lineWidth: 0.9)
            )
    }

    private func emptyStateView(palette: ZeroHUDPalette) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 26, weight: .light))
                .foregroundColor(palette.primaryAccent.opacity(0.65))
            Text("Không tìm thấy hồ sơ phù hợp")
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}
