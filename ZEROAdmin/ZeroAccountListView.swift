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
        let cut = theme.chamferSize

        ZStack {
            ZeroTacticalGlassBackdrop(
                accent: palette.primaryAccent,
                secondaryAccent: palette.secondaryAccent,
                showCircuit: theme == .quantum,
                radialOrigin: UnitPoint(x: 0.25, y: 0.15)
            )

            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "person.2.fill",
                    title: "[03] TÀI KHOẢN · IDENTITY VAULT",
                    accent: palette.primaryAccent,
                    rightBadge: "LIVE SYNC",
                    showHazardTicks: true,
                    tintOpacity: 0.22,
                    barHeight: 24
                )

                VStack(spacing: 8.5) {
                    actionToolbar(palette: palette)

                    searchBar(palette: palette)

                    filterTabs(palette: palette)

                    ScrollView(.vertical, showsIndicators: false) {
                        if filteredList.isEmpty {
                            emptyStateView(palette: palette)
                        } else {
                            LazyVStack(spacing: 8.5) {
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
                .padding(10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .clipShape(ZeroChamferedShape(cut: cut))
        .overlay(
            ZeroArmorRimOverlay(
                primary: palette.primaryAccent,
                secondary: palette.secondaryAccent,
                cut: cut,
                lineWidth: 1.4,
                showLeftPillar: false,
                glowStrength: 0.34,
                showCornerTicks: true
            )
        )
        .sheet(item: $activeSheet) { kind in
            ZeroAccountSheetHost(store: store, kind: kind)
        }
    }

    private func actionToolbar(palette: ZeroHUDPalette) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(ZeroTheme.green)
                    .frame(width: 5.5, height: 5.5)
                    .shadow(color: ZeroTheme.green, radius: 3)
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
                            .stroke(ZeroTheme.green.opacity(0.92), lineWidth: 1.05)
                    )
                    .shadow(color: ZeroTheme.green.opacity(0.32), radius: 4)
            }
            .buttonStyle(.plain)

            Button {
                store.refreshAccountsList()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 10.5, weight: .heavy))
                    .foregroundColor(palette.primaryAccent)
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
                            .stroke(palette.primaryAccent.opacity(0.60), lineWidth: 0.95)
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
                        .stroke(ZeroTheme.borderRow.opacity(0.95), lineWidth: 0.95)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func searchBar(palette: ZeroHUDPalette) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(palette.primaryAccent)

            ZStack(alignment: .leading) {
                if searchText.isEmpty {
                    Text("Tìm UID, tên, email, SĐT...")
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                TextField("", text: $searchText)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
            }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12.5))
                        .foregroundColor(ZeroTheme.textMuted)
                }
                .buttonStyle(.plain)
            }

            Text("SCAN")
                .font(.system(size: 8.4, weight: .heavy, design: .monospaced))
                .tracking(0.8)
                .foregroundColor(palette.primaryAccent)
                .padding(.horizontal, 6.5)
                .padding(.vertical, 2.5)
                .background(palette.primaryAccent.opacity(0.16))
                .clipShape(ZeroChamferedShape(cut: 3))
                .overlay(
                    ZeroChamferedShape(cut: 3)
                        .stroke(palette.primaryAccent.opacity(0.75), lineWidth: 0.8)
                )
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.45))
        .clipShape(ZeroChamferedShape(cut: 6))
        .overlay(
            ZeroChamferedShape(cut: 6)
                .stroke(palette.primaryAccent.opacity(0.68), lineWidth: 1.05)
        )
        .shadow(color: palette.primaryAccent.opacity(0.20), radius: 5)
    }

    private func filterTabs(palette: ZeroHUDPalette) -> some View {
        HStack(spacing: 6) {
            filterButton(title: "[ TẤT CẢ · \(store.totalAccountsCount) ]", tab: .all, activeColor: palette.primaryAccent)
            filterButton(title: "[ ONLINE · \(store.onlineAccountsCount) ]", tab: .online, activeColor: ZeroTheme.green)
            filterButton(title: "[ LOCKED · \(store.lockedAccountsCount) ]", tab: .locked, activeColor: ZeroTheme.red)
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
                .font(.system(size: 9.2, weight: isSelected ? .heavy : .semibold, design: .monospaced))
                .foregroundColor(isSelected ? activeColor : ZeroTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6.5)
                .padding(.horizontal, 3)
                .background(isSelected ? activeColor.opacity(0.18) : Color.black.opacity(0.38))
                .clipShape(ZeroChamferedShape(cut: 5))
                .overlay(
                    ZeroChamferedShape(cut: 5)
                        .stroke(isSelected ? activeColor.opacity(0.92) : ZeroTheme.borderRow, lineWidth: isSelected ? 1.15 : 0.85)
                )
                .shadow(color: isSelected ? activeColor.opacity(0.28) : .clear, radius: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Dòng tài khoản khi thu gọn
    private func collapsedAccountRow(_ account: ZeroAccount, palette: ZeroHUDPalette) -> some View {
        let isLocked = account.isLocked
        let leftBarColor: Color = isLocked
            ? ZeroTheme.red
            : (account.status == .online ? ZeroTheme.green : palette.primaryAccent)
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
                    .shadow(color: leftBarColor.opacity(0.85), radius: 3)

                ZeroHexAvatarView(
                    initials: account.initials,
                    accent: leftBarColor,
                    size: 34,
                    showRadarRing: false
                )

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
                    .stroke(isLocked ? ZeroTheme.red.opacity(0.88) : leftBarColor.opacity(0.45), lineWidth: isLocked ? 1.3 : 0.95)
            )
            .shadow(color: isLocked ? ZeroTheme.red.opacity(0.28) : .clear, radius: 6)
            .contentShape(ZeroChamferedShape(cut: 7))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Thẻ bung chi tiết: "HỒ SƠ ĐỐI TƯỢNG" (Chamfered Armor Dossier!)
    private func expandedDossierCard(_ account: ZeroAccount, palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let isLocked = account.isLocked
        let primary: Color = isLocked ? ZeroTheme.red : palette.primaryAccent
        let secondary: Color = isLocked ? ZeroTheme.hazardYellow : palette.secondaryAccent
        let cut: CGFloat = 10

        return ZStack {
            ZeroTacticalGlassBackdrop(
                accent: primary,
                secondaryAccent: secondary,
                showCircuit: theme == .quantum && !isLocked,
                radialOrigin: UnitPoint(x: 0.22, y: 0.16)
            )

            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: isLocked ? "lock.shield.fill" : "person.crop.rectangle.fill",
                    title: "UID \(account.uid) · \(account.securityHeaderCode)",
                    accent: isLocked ? ZeroTheme.neonRed : primary,
                    rightBadge: account.status.upperBadgeText,
                    showHazardTicks: true,
                    tintOpacity: 0.24,
                    barHeight: 22
                )

                VStack(spacing: 9) {
                    Button {
                        store.toggleExpandedAccount(account.id)
                    } label: {
                        HStack(spacing: 11) {
                            ZeroHexAvatarView(
                                initials: account.initials,
                                accent: primary,
                                secondaryAccent: secondary,
                                size: 42,
                                showRadarRing: true
                            )

                            VStack(alignment: .leading, spacing: 4.5) {
                                Text(account.username)
                                    .font(.system(size: 13.2, weight: .heavy, design: .monospaced))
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

                    // Khung thông số 2 cột sắc nét
                    VStack(spacing: 5.5) {
                        HStack(spacing: 5.5) {
                            specCell(label: "SỐ DƯ VÍ", value: ZeroFormatter.vnd(account.balance), valueColor: ZeroTheme.green, borderTint: ZeroTheme.green.opacity(0.55))
                            specCell(label: "TỔNG NẠP", value: ZeroFormatter.vnd(account.totalDeposited), valueColor: ZeroTheme.hazardYellow, borderTint: ZeroTheme.borderRow)
                        }
                        HStack(spacing: 5.5) {
                            specCell(label: "EMAIL", value: account.email, valueColor: ZeroTheme.textPrimary, borderTint: ZeroTheme.borderRow)
                            specCell(label: "ĐƠN HÀNG", value: account.ordersSummary, valueColor: palette.primaryAccent, borderTint: ZeroTheme.borderRow)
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

                    // Lưới 2x3 gồm 6 nút lệnh chiến thuật rõ màu ngữ nghĩa
                    tacticalActionGrid(for: account)
                }
                .padding(10)
            }
        }
        .clipShape(ZeroChamferedShape(cut: cut))
        .overlay(
            ZeroArmorRimOverlay(
                primary: primary,
                secondary: secondary,
                cut: cut,
                lineWidth: 1.5,
                showLeftPillar: true,
                pillarColor: primary,
                glowStrength: 0.42,
                showCornerTicks: true
            )
        )
        .shadow(color: primary.opacity(0.28), radius: 10)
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
                    ZeroHaptics.light()
                    activeSheet = .edit(account.id)
                }
                tacticalCommandButton(title: "Cộng/Trừ ví", icon: "creditcard.fill", tint: ZeroTheme.green, bg: ZeroTheme.badgeGreenBg.opacity(0.82), border: ZeroTheme.green.opacity(0.75)) {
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
            HStack(spacing: 5.5) {
                tacticalCommandButton(title: "Lịch sử đơn", icon: "folder.fill", tint: ZeroTheme.hazardYellow, bg: ZeroTheme.badgeAmberBg.opacity(0.72), border: ZeroTheme.hazardYellow.opacity(0.72)) {
                    ZeroHaptics.light()
                    activeSheet = .orders(account.id)
                }
                tacticalCommandButton(title: "Thông báo", icon: "bubble.left.fill", tint: ZeroTheme.quantumLilac, bg: ZeroTheme.badgePurpleBg.opacity(0.78), border: ZeroTheme.borderPurple) {
                    ZeroHaptics.light()
                    activeSheet = .notify(account.id)
                }
                tacticalCommandButton(title: "Đổi mật khẩu", icon: "key.fill", tint: ZeroTheme.amber, bg: ZeroTheme.bgInput, border: ZeroTheme.amber.opacity(0.75)) {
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
            HStack(spacing: 3.5) {
                Image(systemName: icon)
                    .font(.system(size: 9.5, weight: .bold))
                Text(title)
                    .font(.system(size: 9.2, weight: .heavy, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
            }
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
            .background(bg)
            .clipShape(ZeroChamferedShape(cut: 4))
            .overlay(
                ZeroChamferedShape(cut: 4)
                    .stroke(border, lineWidth: 0.95)
            )
        }
        .buttonStyle(.plain)
    }

    private func statusBadge(_ status: ZeroAccountStatus) -> some View {
        HStack(spacing: 3.5) {
            Circle()
                .fill(status.dotColor)
                .frame(width: 5, height: 5)
            Text(status.upperBadgeText)
                .font(.system(size: 8.8, weight: .heavy, design: .monospaced))
                .foregroundColor(status.textColor)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(status.badgeBg)
        .clipShape(ZeroChamferedShape(cut: 3))
        .overlay(
            ZeroChamferedShape(cut: 3)
                .stroke(status.badgeBorder, lineWidth: 0.85)
        )
    }

    private func tierBadge(_ tier: String, isVIP: Bool) -> some View {
        Text(tier)
            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
            .foregroundColor(isVIP ? ZeroTheme.hazardYellow : ZeroTheme.textSecondary)
            .padding(.horizontal, 5.5)
            .padding(.vertical, 1.8)
            .background(isVIP ? ZeroTheme.badgeAmberBg : ZeroTheme.bgInput)
            .clipShape(ZeroChamferedShape(cut: 3))
            .overlay(
                ZeroChamferedShape(cut: 3)
                    .stroke(isVIP ? ZeroTheme.borderAmber : ZeroTheme.borderRow, lineWidth: 0.8)
            )
    }

    private func emptyStateView(palette: ZeroHUDPalette) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 26, weight: .light))
                .foregroundColor(palette.primaryAccent.opacity(0.65))
            Text("Không tìm thấy hồ sơ phù hợp")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}
