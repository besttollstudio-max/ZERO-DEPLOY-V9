import SwiftUI

struct ZeroServerMenuSectionView: View {
    @ObservedObject var store: ZeroAdminStore

    var body: some View {
        let palette = store.palette
        let theme = store.currentTheme
        let isHazard = store.powerPhase.isHazardVisible

        VStack(spacing: 6) {
            // Dải phân khu công nghiệp toàn chiều rộng có sọc hazard 2 đầu + nút đồng bộ gọn
            ZeroHazardChevronBanner(
                text: isHazard ? "SEV-1 EMERGENCY COMMAND · ACTIVE" : theme.hubBannerTitle,
                primary: isHazard ? palette.primaryAccent : (theme == .tactical ? ZeroTheme.hazardYellow : palette.primaryAccent),
                secondary: palette.secondaryAccent,
                height: 22,
                showSyncButton: true,
                isSyncing: store.isSyncing,
                onSync: { store.triggerSync() }
            )

            if isHazard {
                alertStatusStrip
            }

            // Cụm khối giáp độc lập [01] -> [07] cuộn mượt (không lồng trong 1 hộp bo tròn thừa!)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8) {
                    // [01] HERO: CORE POWER & EMERGENCY KILLSWITCH
                    heroPowerArmorPlate(palette: palette, theme: theme)

                    // [02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY (đồ thị kép toàn chiều rộng)
                    telemetryMonitorArmorPlate(palette: palette, theme: theme)

                    // [03] TÀI KHOẢN & [04] DỊCH VỤ (hàng 2 ô song song)
                    HStack(spacing: 7) {
                        accountsArmorTile(palette: palette, theme: theme)
                        servicesArmorTile(palette: palette, theme: theme)
                    }

                    // [05] CẤU HÌNH SERVER & KEYCHAIN VAULT
                    wideModuleArmorPlate(
                        iconHeader: "gearshape.2.fill",
                        headerTitle: "[05] CẤU HÌNH HỆ THỐNG & CORE VAULT",
                        mainTitle: "CẤU HÌNH SERVER & KEYCHAIN VAULT",
                        subtitle: "HOST: \(store.displayServerHost) · KEYCHAIN",
                        bracketTag: "[ SECURE KEYCHAIN VAULT · ENCRYPTED ]",
                        accent: wideAccent(id: "config", palette: palette, theme: theme),
                        secondary: palette.primaryAccent,
                        hazardFullHeader: false,
                        showHazardTicks: false,
                        iconKind: .gearLock,
                        cut: theme.chamferSize - 1,
                        leftPillar: true
                    ) {
                        store.openModule(id: "config")
                    }

                    // [06] THÔNG BÁO & PUSH REALTIME (Header có sọc cảnh báo toàn phần)
                    wideModuleArmorPlate(
                        iconHeader: "megaphone.fill",
                        headerTitle: "[06] THÔNG BÁO & PUSH REALTIME",
                        mainTitle: "THÔNG BÁO & PHÁT TIN REALTIME",
                        subtitle: "PUSH ENGINE: READY · BROADCAST ARMED",
                        bracketTag: "[ PRIORITY PUSH: BROADCAST READY ]",
                        accent: wideAccent(id: "updates", palette: palette, theme: theme),
                        secondary: ZeroTheme.red,
                        hazardFullHeader: true,
                        showHazardTicks: false,
                        iconKind: .speaker,
                        cut: theme.chamferSize - 1,
                        leftPillar: false
                    ) {
                        store.openModule(id: "updates")
                    }

                    // [07] HỘP THƯ BẢO MẬT
                    wideModuleArmorPlate(
                        iconHeader: "shield.lefthalf.filled",
                        headerTitle: "[07] HỘP THƯ BẢO MẬT",
                        mainTitle: "HỘP THƯ MÃ HÓA & CẢNH BÁO",
                        subtitle: store.isConfigured
                            ? "ENCRYPTED INBOX · \(store.unreadMailCount ?? 0) CHƯA ĐỌC"
                            : "ENCRYPTED INBOX · STANDBY",
                        bracketTag: "[ SECURE RELAY · ZERO TRUST ]",
                        accent: wideAccent(id: "mailbox", palette: palette, theme: theme),
                        secondary: palette.primaryAccent,
                        hazardFullHeader: false,
                        showHazardTicks: true,
                        iconKind: .shield,
                        cut: theme.chamferSize - 1,
                        leftPillar: true
                    ) {
                        store.openModule(id: "mailbox")
                    }
                }
                .padding(.horizontal, 2)
                .padding(.top, 1)
                .padding(.bottom, 4)
            }

            // Dải chân trang HUD chuẩn điện ảnh
            ZeroHazardChevronBanner(
                text: isHazard ? "EMERGENCY LOCKOUT ACTIVE · ADMIN OVERRIDE ONLY" : theme.footerBannerTitle,
                primary: isHazard ? ZeroTheme.red : (theme == .tactical ? ZeroTheme.hazardYellow : palette.primaryAccent),
                secondary: palette.secondaryAccent,
                height: 19,
                showSyncButton: false
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private enum WideIconKind {
        case gearLock
        case speaker
        case shield
    }

    private func wideAccent(id: String, palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> Color {
        if store.powerPhase.isHazardVisible { return palette.primaryAccent }
        switch id {
        case "config":
            switch theme {
            case .classic:  return ZeroTheme.cyan
            case .tactical: return ZeroTheme.emberOrange
            case .quantum:  return ZeroTheme.quantumCyan
            }
        case "updates":
            switch theme {
            case .classic:  return ZeroTheme.hazardYellow
            case .tactical: return ZeroTheme.red
            case .quantum:  return ZeroTheme.amber
            }
        default:
            switch theme {
            case .classic:  return ZeroTheme.slate
            case .tactical: return ZeroTheme.amber
            case .quantum:  return ZeroTheme.quantumPurple
            }
        }
    }

    // MARK: - Alert Strip (Countdown / Blackout)
    private var alertStatusStrip: some View {
        let isLockdown = store.powerPhase == .lockdown
        let tint = isLockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow
        let border = isLockdown ? ZeroTheme.red : ZeroTheme.hazardYellow
        let timeLabel = store.statusCountdownPill ?? "00:00"
        let text = isLockdown
            ? "BLACKOUT ACTIVE · ALL CLIENTS SEALED (\(timeLabel))"
            : "KILLSWITCH ARMED · CLIENT PURGE IN \(timeLabel)"

        return Button {
            store.openModule(id: "power")
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                let pulse = 0.45 + 0.55 * sin(timeline.date.timeIntervalSinceReferenceDate * 6.5)
                HStack(spacing: 7) {
                    Image(systemName: isLockdown ? "exclamationmark.triangle.fill" : "timer")
                        .font(.system(size: 10.5, weight: .heavy))
                        .foregroundColor(tint)

                    Text(text)
                        .font(.system(size: 9.4, weight: .heavy, design: .monospaced))
                        .foregroundColor(tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                        .monospacedDigit()

                    Spacer(minLength: 4)

                    Circle()
                        .fill(tint.opacity(pulse))
                        .frame(width: 7, height: 7)
                        .shadow(color: tint.opacity(pulse), radius: 5)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(isLockdown ? ZeroTheme.badgeRedBg : ZeroTheme.badgeAmberBg)
                .clipShape(ZeroChamferedShape(cut: 6))
                .overlay(
                    ZeroChamferedShape(cut: 6)
                        .stroke(border.opacity(0.75 + 0.25 * pulse), lineWidth: 1.2)
                )
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - [01] HERO: CORE POWER & EMERGENCY KILLSWITCH
    private func heroPowerArmorPlate(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let phase = store.powerPhase
        let headerAccent: Color = {
            switch phase {
            case .lockdown:  return ZeroTheme.red
            case .countdown: return ZeroTheme.hazardYellow
            case .online:
                switch theme {
                case .classic:  return ZeroTheme.hazardYellow
                case .tactical: return ZeroTheme.hazardYellow
                case .quantum:  return ZeroTheme.quantumCyan
                }
            }
        }()
        let bodyAccent: Color = {
            switch phase {
            case .lockdown:  return ZeroTheme.red
            case .countdown: return ZeroTheme.amber
            case .online:
                switch theme {
                case .classic:  return ZeroTheme.green
                case .tactical: return ZeroTheme.red
                case .quantum:  return ZeroTheme.quantumCyan
                }
            }
        }()
        let secAccent: Color = {
            switch phase {
            case .lockdown:  return ZeroTheme.neonRed
            case .countdown: return ZeroTheme.hazardYellow
            case .online:
                switch theme {
                case .classic:  return ZeroTheme.green
                case .tactical: return ZeroTheme.red
                case .quantum:  return ZeroTheme.quantumPurple
                }
            }
        }()
        let badgeText: String = {
            switch phase {
            case .online:    return "LIVE"
            case .countdown: return ZeroClockFormat.mmss(store.graceRemainingSeconds)
            case .lockdown:  return "SEALED"
            }
        }()
        let protocolTag: String = {
            switch phase {
            case .online:    return "[ LOCKDOWN PROTOCOL: ARMED ]"
            case .countdown: return "[ PURGE T-MINUS: \(ZeroClockFormat.mmss(store.graceRemainingSeconds)) ]"
            case .lockdown:  return "[ SEV-1 BLACKOUT · HTTP 503 ]"
            }
        }()
        let subLine: String = {
            switch phase {
            case .online:    return "REACTOR NOMINAL · SEV-1 READY"
            case .countdown: return "BROADCAST LIVE · SEALING CLIENTS"
            case .lockdown:  return "ALL CLIENT APPS SEALED"
            }
        }()
        let cut = theme.chamferSize

        return Button {
            store.openModule(id: "power")
        } label: {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: bodyAccent,
                    secondaryAccent: headerAccent,
                    showCircuit: theme == .quantum && phase == .online,
                    radialOrigin: UnitPoint(x: 0.14, y: 0.56)
                )

                VStack(spacing: 0) {
                    ZeroArmorHeaderBar(
                        icon: phase == .lockdown ? "lock.shield.fill" : "power",
                        title: "[01] CORE POWER & EMERGENCY KILLSWITCH",
                        accent: headerAccent,
                        rightBadge: badgeText,
                        showHazardTicks: true,
                        tintOpacity: 0.24,
                        barHeight: 23
                    )

                    HStack(spacing: 10) {
                        // Biểu tượng phóng xạ rực sáng (lớn 54pt!)
                        ZeroRadiationEmblemView(
                            phase: phase,
                            size: 52,
                            onlineTheme: theme
                        )
                        .padding(.leading, 2)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 5) {
                                Text(phase.menuTitle)
                                    .font(.system(size: 12.6, weight: .heavy, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textWhite)
                                    .shadow(color: bodyAccent.opacity(0.65), radius: 4)
                                    .lineLimit(1)
                                Spacer(minLength: 2)
                            }

                            HStack(spacing: 4) {
                                Circle()
                                    .fill(bodyAccent)
                                    .frame(width: 5, height: 5)
                                    .shadow(color: bodyAccent, radius: 3)
                                Text(subLine)
                                    .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }

                            // Sóng nhịp tim ECG rực sáng TRẢI HẾT CHIỀU NGANG!
                            ZeroFullWidthECGView(
                                phase: phase,
                                waveColor: bodyAccent,
                                secondaryColor: secAccent,
                                height: 30,
                                isQuantumSine: theme == .quantum
                            )

                            // Bottom tactical strip: [ LOCKDOWN PROTOCOL: ARMED ] + ⚡ CONTROL >
                            HStack(spacing: 6) {
                                Text(protocolTag)
                                    .font(.system(size: 7.7, weight: .heavy, design: .monospaced))
                                    .foregroundColor(phase == .online && theme == .classic ? ZeroTheme.green : (theme == .quantum && phase == .online ? ZeroTheme.quantumCyan : ZeroTheme.neonRed))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.70)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2.5)
                                    .background(bodyAccent.opacity(0.14))
                                    .overlay(
                                        ZeroChamferedShape(cut: 3)
                                            .stroke(bodyAccent.opacity(0.78), lineWidth: 0.85)
                                    )

                                Spacer(minLength: 2)

                                HStack(spacing: 3) {
                                    Image(systemName: "bolt.fill")
                                        .font(.system(size: 8.8, weight: .black))
                                    Text(theme == .quantum && phase == .online ? "ACTIVATE" : "CONTROL")
                                        .font(.system(size: 8.8, weight: .heavy, design: .monospaced))
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 8.0, weight: .black))
                                }
                                .foregroundColor(headerAccent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.8)
                                .background(Color.black.opacity(0.55))
                                .overlay(
                                    ZeroChamferedShape(cut: 3)
                                        .stroke(headerAccent.opacity(0.9), lineWidth: 0.9)
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 8)
                    .padding(.bottom, 9)
                }
            }
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: headerAccent,
                    secondary: bodyAccent,
                    cut: cut,
                    lineWidth: 1.55,
                    showLeftPillar: true,
                    pillarColor: bodyAccent,
                    glowStrength: phase == .online ? 0.42 : 0.65,
                    showCornerTicks: true
                )
            )
            .shadow(color: bodyAccent.opacity(phase == .online ? 0.24 : 0.42), radius: 10)
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY (Full-Width Dual-Curve Chart)
    private func telemetryMonitorArmorPlate(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let primary: Color = {
            if store.powerPhase.isHazardVisible { return palette.primaryAccent }
            switch theme {
            case .classic:  return ZeroTheme.green
            case .tactical: return ZeroTheme.hazardYellow
            case .quantum:  return ZeroTheme.quantumCyan
            }
        }()
        let secondary: Color = {
            if store.powerPhase.isHazardVisible { return palette.secondaryAccent }
            switch theme {
            case .classic:  return ZeroTheme.cyan
            case .tactical: return ZeroTheme.red
            case .quantum:  return ZeroTheme.quantumPurple
            }
        }()
        let statusLine: String = {
            if let orders = store.activeOrdersCount, store.isConfigured {
                return "\(orders) ACTIVE QUEUES · PING \(store.pingMs.map { "\($0)ms" } ?? "—")"
            }
            return "TELEMETRY VECTOR · CHỜ KẾT NỐI SERVER"
        }()
        let badge = store.isConfigured ? "LIVE" : "STANDBY"
        let cut = max(8, theme.chamferSize - 1)

        return Button {
            store.openModule(id: "monitor")
        } label: {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: primary,
                    secondaryAccent: secondary,
                    showCircuit: theme == .quantum && !store.powerPhase.isHazardVisible,
                    radialOrigin: UnitPoint(x: 0.72, y: 0.65)
                )

                VStack(spacing: 0) {
                    ZeroArmorHeaderBar(
                        icon: "chart.xyaxis.line",
                        title: "[02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY",
                        accent: primary,
                        rightBadge: store.isConfigured ? "ACTIVE" : "READY",
                        showHazardTicks: true,
                        tintOpacity: 0.18,
                        barHeight: 22
                    )

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            VStack(alignment: .leading, spacing: 1.5) {
                                Text("GIÁM SÁT REALTIME & TIẾN ĐỘ ĐƠN CHẠY")
                                    .font(.system(size: 10.6, weight: .heavy, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textWhite)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)

                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(primary)
                                        .frame(width: 4.5, height: 4.5)
                                    Text(statusLine)
                                        .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                                        .foregroundColor(ZeroTheme.textSecondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.72)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(primary)
                        }

                        // Đồ thị kép phát sáng TRẢI HẾT CHIỀU NGANG!
                        ZeroPanoramicTelemetryChartView(
                            theme: theme,
                            primaryColor: primary,
                            secondaryColor: secondary,
                            readoutBadge: badge,
                            height: 46,
                            isAlert: store.powerPhase.isHazardVisible
                        )
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 7)
                    .padding(.bottom, 9)
                }
            }
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: primary,
                    secondary: secondary,
                    cut: cut,
                    lineWidth: 1.35,
                    showLeftPillar: false,
                    glowStrength: 0.34,
                    showCornerTicks: false
                )
            )
            .shadow(color: primary.opacity(0.16), radius: 7)
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [03] QUẢN LÝ TÀI KHOẢN (Side-by-Side Tile Left)
    private func accountsArmorTile(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let accent: Color = {
            if store.powerPhase.isHazardVisible { return palette.primaryAccent }
            switch theme {
            case .classic:  return ZeroTheme.cyan
            case .tactical: return ZeroTheme.hazardYellow
            case .quantum:  return ZeroTheme.quantumPurple
            }
        }()
        let cut = max(7, theme.chamferSize - 2)

        return Button {
            store.openModule(id: "accounts")
        } label: {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: accent,
                    secondaryAccent: palette.primaryAccent,
                    showCircuit: false,
                    radialOrigin: UnitPoint(x: 0.18, y: 0.55)
                )

                VStack(spacing: 0) {
                    ZeroArmorHeaderBar(
                        icon: "person.2.fill",
                        title: "[03] TÀI KHOẢN",
                        accent: accent,
                        rightBadge: "\(store.totalAccountsCount) TK",
                        showHazardTicks: true,
                        tintOpacity: 0.22,
                        barHeight: 21
                    )

                    HStack(spacing: 8) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 27, weight: .bold))
                            .foregroundColor(accent)
                            .shadow(color: accent.opacity(0.65), radius: 6)
                            .frame(width: 32)

                        VStack(alignment: .leading, spacing: 3.5) {
                            Text("QUẢN LÝ TK")
                                .font(.system(size: 10.6, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)

                            Text("\(store.onlineAccountsCount) ONL · \(store.lockedAccountsCount) LOCK")
                                .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)

                            HStack(spacing: 2) {
                                Text("[ VAULT ]")
                                    .font(.system(size: 7.4, weight: .heavy, design: .monospaced))
                                    .foregroundColor(accent)
                                    .padding(.horizontal, 4.5)
                                    .padding(.vertical, 1.5)
                                    .background(accent.opacity(0.14))
                                    .overlay(
                                        ZeroChamferedShape(cut: 2.5)
                                            .stroke(accent.opacity(0.68), lineWidth: 0.7)
                                    )
                                Spacer(minLength: 2)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 8.5, weight: .black))
                                    .foregroundColor(accent)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 9)
                }
            }
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: accent,
                    secondary: palette.primaryAccent,
                    cut: cut,
                    lineWidth: 1.3,
                    showLeftPillar: false,
                    glowStrength: 0.34,
                    showCornerTicks: false
                )
            )
            .shadow(color: accent.opacity(0.18), radius: 6)
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [04] QUẢN LÝ DỊCH VỤ (Side-by-Side Tile Right — Isometric 3D Cubes!)
    private func servicesArmorTile(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let accent: Color = {
            if store.powerPhase.isHazardVisible { return palette.secondaryAccent }
            switch theme {
            case .classic:  return ZeroTheme.hazardYellow
            case .tactical: return ZeroTheme.amber
            case .quantum:  return ZeroTheme.green
            }
        }()
        let ratioText: String = {
            if let en = store.serviceEnabledCount, let tot = store.serviceTotalCount, store.isConfigured {
                return "\(en)/\(tot) ACTIVE"
            }
            return "STANDBY"
        }()
        let cut = max(7, theme.chamferSize - 2)

        return Button {
            store.openModule(id: "services")
        } label: {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: accent,
                    secondaryAccent: palette.secondaryAccent,
                    showCircuit: false,
                    radialOrigin: UnitPoint(x: 0.22, y: 0.55)
                )

                VStack(spacing: 0) {
                    ZeroArmorHeaderBar(
                        icon: "shippingbox.fill",
                        title: "[04] DỊCH VỤ",
                        accent: accent,
                        rightBadge: "SLA",
                        showHazardTicks: false,
                        tintOpacity: 0.22,
                        barHeight: 21
                    )

                    HStack(spacing: 8) {
                        ZeroIsometricCubesIcon(color: accent, size: 32)

                        VStack(alignment: .leading, spacing: 3.5) {
                            Text("QUẢN LÝ DV")
                                .font(.system(size: 10.6, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)

                            Text(ratioText)
                                .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)

                            HStack(spacing: 2) {
                                Text("[ GATEWAY ]")
                                    .font(.system(size: 7.4, weight: .heavy, design: .monospaced))
                                    .foregroundColor(accent)
                                    .padding(.horizontal, 4.5)
                                    .padding(.vertical, 1.5)
                                    .background(accent.opacity(0.14))
                                    .overlay(
                                        ZeroChamferedShape(cut: 2.5)
                                            .stroke(accent.opacity(0.68), lineWidth: 0.7)
                                    )
                                Spacer(minLength: 2)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 8.5, weight: .black))
                                    .foregroundColor(accent)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 9)
                }
            }
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: accent,
                    secondary: palette.secondaryAccent,
                    cut: cut,
                    lineWidth: 1.3,
                    showLeftPillar: false,
                    glowStrength: 0.34,
                    showCornerTicks: false
                )
            )
            .shadow(color: accent.opacity(0.18), radius: 6)
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [05], [06], [07] Wide Machined Armor Modules
    private func wideModuleArmorPlate(
        iconHeader: String,
        headerTitle: String,
        mainTitle: String,
        subtitle: String,
        bracketTag: String,
        accent: Color,
        secondary: Color,
        hazardFullHeader: Bool,
        showHazardTicks: Bool,
        iconKind: WideIconKind,
        cut: CGFloat,
        leftPillar: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: accent,
                    secondaryAccent: secondary,
                    showCircuit: store.currentTheme == .quantum && !store.powerPhase.isHazardVisible,
                    radialOrigin: UnitPoint(x: 0.14, y: 0.55)
                )

                VStack(spacing: 0) {
                    ZeroArmorHeaderBar(
                        icon: iconHeader,
                        title: headerTitle,
                        accent: accent,
                        rightBadge: nil,
                        showHazardTicks: showHazardTicks,
                        hazardFullWidth: hazardFullHeader,
                        tintOpacity: 0.20,
                        barHeight: 21
                    )

                    HStack(spacing: 11) {
                        Group {
                            switch iconKind {
                            case .gearLock: ZeroGearLockIcon(color: accent, size: 32)
                            case .speaker:  ZeroBroadcastSpeakerIcon(color: accent, size: 32)
                            case .shield:   ZeroShieldCoreIcon(color: accent, size: 32)
                            }
                        }
                        .padding(.leading, 3)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(mainTitle)
                                .font(.system(size: 10.6, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)

                            HStack(spacing: 4) {
                                Circle()
                                    .fill(accent)
                                    .frame(width: 4.5, height: 4.5)
                                Text(subtitle)
                                    .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }

                            Text(bracketTag)
                                .font(.system(size: 7.4, weight: .heavy, design: .monospaced))
                                .foregroundColor(accent)
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.8)
                                .background(accent.opacity(0.14))
                                .overlay(
                                    ZeroChamferedShape(cut: 2.5)
                                        .stroke(accent.opacity(0.65), lineWidth: 0.7)
                                )
                        }

                        Spacer(minLength: 4)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 10.5, weight: .black))
                            .foregroundColor(accent)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8.5)
                }
            }
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: accent,
                    secondary: secondary,
                    cut: cut,
                    lineWidth: 1.25,
                    showLeftPillar: leftPillar,
                    pillarColor: accent,
                    glowStrength: 0.30,
                    showCornerTicks: false
                )
            )
            .shadow(color: accent.opacity(0.14), radius: 6)
        }
        .buttonStyle(ZeroArmorPressStyle())
    }
}

private struct ZeroArmorPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.982 : 1.0)
            .brightness(configuration.isPressed ? 0.06 : 0.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
