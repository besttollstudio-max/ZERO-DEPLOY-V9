import SwiftUI

struct ZeroServerMenuSectionView: View {
    @ObservedObject var store: ZeroAdminStore

    var body: some View {
        let palette = store.palette
        let theme = store.currentTheme
        let isHazard = store.powerPhase.isHazardVisible

        VStack(spacing: 0) {
            if isHazard {
                ZeroHazardStripeBar(
                    height: 6.5,
                    speed: store.powerPhase == .lockdown ? 38.0 : 26.0
                )
            }

            VStack(spacing: 8) {
                // Hub Header Bar
                hubHeaderBar(palette: palette, theme: theme)

                if isHazard {
                    alertStatusStrip
                }

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 9) {
                        // [01] Khối lớn nổi bật nhất: CORE POWER & KILLSWITCH
                        heroPowerBlock(palette: palette, theme: theme)

                        // [02] Khối GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY kèm đồ thị đường vector mini
                        telemetryMonitorBlock(palette: palette, theme: theme)

                        // Hàng 2 ô song song: [03] QUẢN LÝ TÀI KHOẢN & [04] QUẢN LÝ DỊCH VỤ
                        HStack(spacing: 8) {
                            accountsTile(palette: palette, theme: theme)
                            servicesTile(palette: palette, theme: theme)
                        }

                        // [05] CẤU HÌNH SERVER & KEYCHAIN VAULT
                        compactModuleCard(
                            code: "05",
                            title: "CẤU HÌNH SERVER & KEYCHAIN VAULT",
                            subtitle: "HOST: \(store.displayServerHost) · KEYCHAIN ENCRYPTED",
                            icon: "gearshape.2.fill",
                            accent: theme == .tactical ? ZeroTheme.red : (theme == .quantum ? ZeroTheme.quantumCyan : ZeroTheme.cyan),
                            badge: "VAULT",
                            showHazardHeader: false,
                            palette: palette,
                            theme: theme
                        ) {
                            store.openModule(id: "config")
                        }

                        // [06] THÔNG BÁO & PUSH REALTIME
                        compactModuleCard(
                            code: "06",
                            title: "THÔNG BÁO & PUSH REALTIME",
                            subtitle: "BROADCAST ENGINE · LIVE DISPATCH READY",
                            icon: "megaphone.fill",
                            accent: theme == .quantum ? ZeroTheme.amber : ZeroTheme.hazardYellow,
                            badge: "PUSH",
                            showHazardHeader: true,
                            palette: palette,
                            theme: theme
                        ) {
                            store.openModule(id: "updates")
                        }

                        // [07] HỘP THƯ BẢO MẬT
                        compactModuleCard(
                            code: "07",
                            title: "HỘP THƯ BẢO MẬT",
                            subtitle: store.isConfigured
                                ? "ENCRYPTED INBOX · \(store.unreadMailCount ?? 0) CHƯA ĐỌC"
                                : "ENCRYPTED INBOX · STANDBY",
                            icon: "shield.lefthalf.filled",
                            accent: theme == .quantum ? ZeroTheme.quantumPurple : (theme == .tactical ? ZeroTheme.amber : ZeroTheme.slate),
                            badge: store.isConfigured ? "\(store.unreadMailCount ?? 0)" : "SECURE",
                            showHazardHeader: false,
                            palette: palette,
                            theme: theme
                        ) {
                            store.openModule(id: "mailbox")
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(11)

            if isHazard {
                ZeroHazardStripeBar(
                    height: 6.5,
                    speed: store.powerPhase == .lockdown ? 38.0 : 26.0
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(palette.cardTintBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.cardBorder, lineWidth: 1.15)
                ZeroHUDCornerBrackets(
                    color: palette.bracketColor.opacity(0.75),
                    secondaryColor: palette.secondaryBracketColor.opacity(0.75),
                    length: 8,
                    lineWidth: theme == .tactical ? 1.8 : 1.2,
                    inset: 4
                )
            }
        )
    }

    private func hubHeaderBar(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(palette.primaryAccent)
                .frame(width: 3, height: 13)
                .shadow(color: palette.primaryAccent.opacity(0.8), radius: 3)

            Text(store.powerPhase.isHazardVisible ? "SEV-1 EMERGENCY COMMAND" : theme.hubBannerTitle)
                .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                .tracking(0.5)
                .foregroundColor(store.powerPhase.isHazardVisible ? palette.primaryAccent : ZeroTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer(minLength: 4)

            Button {
                store.triggerSync()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10.5, weight: .semibold))
                        .rotationEffect(.degrees(store.isSyncing ? 360 : 0))
                        .animation(
                            store.isSyncing
                                ? .linear(duration: 0.7).repeatForever(autoreverses: false)
                                : .default,
                            value: store.isSyncing
                        )
                    Text("Đồng bộ")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                }
                .foregroundColor(palette.primaryAccent)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(ZeroTheme.bgRow)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(palette.primaryAccent.opacity(0.4), lineWidth: 0.9)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 2)
    }

    // MARK: - Alert Strip (khi Countdown / Blackout)
    private var alertStatusStrip: some View {
        let isLockdown = store.powerPhase == .lockdown
        let tint = isLockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow
        let bg = isLockdown ? ZeroTheme.badgeRedBg : ZeroTheme.badgeAmberBg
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
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(tint)

                    Text(text)
                        .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                        .foregroundColor(tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .monospacedDigit()

                    Spacer(minLength: 4)

                    Circle()
                        .fill(tint.opacity(pulse))
                        .frame(width: 7, height: 7)
                        .shadow(color: tint.opacity(0.95 * pulse), radius: 5)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(bg.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(border.opacity(0.75 + 0.25 * pulse), lineWidth: 1.15)
                )
                .shadow(color: border.opacity(0.24 * pulse), radius: 6)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - [01] CORE POWER & KILLSWITCH (Hero Block)
    private func heroPowerBlock(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let phase = store.powerPhase
        let accent: Color = {
            switch phase {
            case .lockdown:  return ZeroTheme.red
            case .countdown: return ZeroTheme.hazardYellow
            case .online:
                switch theme {
                case .classic:  return ZeroTheme.green
                case .tactical: return ZeroTheme.red
                case .quantum:  return ZeroTheme.quantumCyan
                }
            }
        }()
        let barAccent: Color = {
            switch phase {
            case .lockdown:  return ZeroTheme.neonRed
            case .countdown: return ZeroTheme.red
            case .online:
                switch theme {
                case .classic:  return ZeroTheme.hazardYellow
                case .tactical: return ZeroTheme.hazardYellow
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
        let subLine: String = {
            switch phase {
            case .online:    return "REACTOR NOMINAL · SEV-1 READY"
            case .countdown: return "PURGE ARMED · T-MINUS \(ZeroClockFormat.mmss(store.graceRemainingSeconds))"
            case .lockdown:  return "ALL CLIENT APPS SEALED · HTTP 503"
            }
        }()

        return Button {
            store.openModule(id: "power")
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                let pulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * (phase == .online ? 2.6 : 5.6))

                ZStack {
                    ZeroTacticalGlassBackdrop(
                        accent: accent,
                        secondaryAccent: barAccent,
                        showCircuit: theme == .quantum && phase == .online,
                        radialOrigin: UnitPoint(x: 0.16, y: 0.5)
                    )

                    VStack(spacing: 8) {
                        // Top module code header
                        HStack(spacing: 6) {
                            Image(systemName: phase == .lockdown ? "lock.shield.fill" : "power")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(barAccent)
                            Text("[01] CORE POWER & KILLSWITCH")
                                .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                                .tracking(0.4)
                                .foregroundColor(barAccent)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)

                            Spacer(minLength: 4)

                            HStack(spacing: 4) {
                                Circle()
                                    .fill(accent)
                                    .frame(width: 5.5, height: 5.5)
                                Text(badgeText)
                                    .font(.system(size: 9.2, weight: .heavy, design: .monospaced))
                                    .foregroundColor(accent)
                                    .monospacedDigit()
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(accent.opacity(0.8), lineWidth: 0.9)
                            )
                        }

                        // Main body: Radiation Emblem + Phase Title + ECG + CONTROL >
                        HStack(spacing: 10) {
                            ZeroRadiationEmblemView(
                                phase: phase,
                                size: 46,
                                onlineTheme: theme
                            )

                            VStack(alignment: .leading, spacing: 4) {
                                Text(phase.menuTitle)
                                    .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                                    .foregroundColor(phase == .online ? ZeroTheme.textWhite : barAccent)
                                    .shadow(color: accent.opacity(0.55), radius: 4)
                                    .lineLimit(1)

                                Text(subLine)
                                    .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                                    .monospacedDigit()

                                HStack(spacing: 7) {
                                    ZeroECGWaveformView(
                                        phase: phase,
                                        width: 84,
                                        height: 24,
                                        onlineTheme: theme
                                    )

                                    Spacer(minLength: 2)

                                    HStack(spacing: 3) {
                                        Image(systemName: "bolt.fill")
                                            .font(.system(size: 9, weight: .bold))
                                        Text("CONTROL")
                                            .font(.system(size: 9.6, weight: .heavy, design: .monospaced))
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 8.5, weight: .heavy))
                                    }
                                    .foregroundColor(barAccent)
                                    .padding(.horizontal, 8.5)
                                    .padding(.vertical, 5.5)
                                    .background(Color.black.opacity(0.52))
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .strokeBorder(barAccent.opacity(0.85), lineWidth: 1.0)
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    ZeroDoubleNeonBezelOverlay(
                        accent: accent,
                        barAccent: barAccent,
                        pulse: pulse,
                        cornerRadius: 12,
                        bracketWidth: theme.cornerBracketWidth,
                        showPlasmaBars: true
                    )
                )
                .shadow(color: accent.opacity(phase == .online ? 0.16 : (0.28 + 0.18 * pulse)), radius: 9)
            }
        }
        .buttonStyle(ZeroRowPressStyle())
    }

    // MARK: - [02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY
    private func telemetryMonitorBlock(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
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
                return "\(orders) ĐƠN ĐANG CHẠY · PING \(store.pingMs.map { "\($0)ms" } ?? "—")"
            }
            return "TELEMETRY VECTOR · CHỜ KẾT NỐI SERVER"
        }()

        return Button {
            store.openModule(id: "monitor")
        } label: {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: primary,
                    secondaryAccent: secondary,
                    showCircuit: theme == .quantum && !store.powerPhase.isHazardVisible,
                    radialOrigin: UnitPoint(x: 0.8, y: 0.4)
                )

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(primary)
                        Text("[02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY")
                            .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                            .foregroundColor(primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(primary.opacity(0.8))
                    }

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("GIÁM SÁT REALTIME")
                                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                            Text(statusLine)
                                .font(.system(size: 8.8, weight: .medium, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        ZeroMiniTelemetryChartView(
                            theme: theme,
                            primaryColor: primary,
                            secondaryColor: secondary,
                            isAlert: store.powerPhase.isHazardVisible
                        )
                        .frame(width: 112, height: 40)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(primary.opacity(0.55), lineWidth: 1.05)
                    ZeroHUDCornerBrackets(
                        color: primary.opacity(0.85),
                        secondaryColor: secondary.opacity(0.85),
                        length: 7,
                        lineWidth: theme == .tactical ? 1.8 : 1.2,
                        inset: 4
                    )
                }
            )
        }
        .buttonStyle(ZeroRowPressStyle())
    }

    // MARK: - [03] QUẢN LÝ TÀI KHOẢN (Ô trái)
    private func accountsTile(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let accent: Color = {
            if store.powerPhase.isHazardVisible { return palette.primaryAccent }
            switch theme {
            case .classic:  return ZeroTheme.cyan
            case .tactical: return ZeroTheme.hazardYellow
            case .quantum:  return ZeroTheme.quantumPurple
            }
        }()

        return Button {
            store.openModule(id: "accounts")
        } label: {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: accent,
                    secondaryAccent: palette.primaryAccent,
                    showCircuit: false,
                    radialOrigin: UnitPoint(x: 0.2, y: 0.25)
                )

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 4) {
                        Text("[03]")
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(accent)
                        Spacer()
                        Text("\(store.totalAccountsCount) TK")
                            .font(.system(size: 9.2, weight: .heavy, design: .monospaced))
                            .foregroundColor(accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(accent.opacity(0.7), lineWidth: 0.8)
                            )
                    }

                    HStack(spacing: 7) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(accent.opacity(0.14))
                                .frame(width: 28, height: 28)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(accent.opacity(0.55), lineWidth: 0.9)
                                )
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(accent)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("TÀI KHOẢN")
                                .font(.system(size: 11.2, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                            Text("\(store.onlineAccountsCount) ONL · \(store.lockedAccountsCount) LOCK")
                                .font(.system(size: 8.6, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }

                    HStack {
                        Text("[ IDENTITY VAULT ]")
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .foregroundColor(accent.opacity(0.9))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundColor(accent)
                    }
                }
                .padding(10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(accent.opacity(0.62), lineWidth: 1.05)
                    ZeroHUDCornerBrackets(
                        color: accent.opacity(0.88),
                        length: 7,
                        lineWidth: theme == .tactical ? 1.8 : 1.2,
                        inset: 4
                    )
                }
            )
        }
        .buttonStyle(ZeroRowPressStyle())
    }

    // MARK: - [04] QUẢN LÝ DỊCH VỤ (Ô phải)
    private func servicesTile(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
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

        return Button {
            store.openModule(id: "services")
        } label: {
            ZStack {
                ZeroTacticalGlassBackdrop(
                    accent: accent,
                    secondaryAccent: palette.secondaryAccent,
                    showCircuit: false,
                    radialOrigin: UnitPoint(x: 0.8, y: 0.25)
                )

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 4) {
                        Text("[04]")
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(accent)
                        Spacer()
                        Text("SLA")
                            .font(.system(size: 8.8, weight: .heavy, design: .monospaced))
                            .foregroundColor(accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(accent.opacity(0.65), lineWidth: 0.8)
                            )
                    }

                    HStack(spacing: 7) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(accent.opacity(0.14))
                                .frame(width: 28, height: 28)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(accent.opacity(0.55), lineWidth: 0.9)
                                )
                            Image(systemName: "square.grid.2x2.fill")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(accent)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("DỊCH VỤ")
                                .font(.system(size: 11.2, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                            Text(ratioText)
                                .font(.system(size: 8.6, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }

                    HStack {
                        Text("[ GATEWAY ]")
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .foregroundColor(accent.opacity(0.9))
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundColor(accent)
                    }
                }
                .padding(10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(accent.opacity(0.62), lineWidth: 1.05)
                    ZeroHUDCornerBrackets(
                        color: accent.opacity(0.88),
                        length: 7,
                        lineWidth: theme == .tactical ? 1.8 : 1.2,
                        inset: 4
                    )
                }
            )
        }
        .buttonStyle(ZeroRowPressStyle())
    }

    // MARK: - [05], [06], [07] Compact Tactical Cards
    private func compactModuleCard(
        code: String,
        title: String,
        subtitle: String,
        icon: String,
        accent: Color,
        badge: String,
        showHazardHeader: Bool,
        palette: ZeroHUDPalette,
        theme: ZeroHUDTheme,
        action: @escaping () -> Void
    ) -> some View {
        let effectiveAccent = store.powerPhase.isHazardVisible ? palette.primaryAccent : accent

        return Button(action: action) {
            VStack(spacing: 0) {
                if showHazardHeader {
                    ZeroHazardStripeBar(
                        height: 3.5,
                        speed: 0,
                        stripeColor: effectiveAccent.opacity(0.68),
                        trackColor: ZeroTheme.bgInner,
                        isAnimated: false
                    )
                }

                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(effectiveAccent)
                        .frame(width: 2.8, height: 28)

                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(effectiveAccent.opacity(0.14))
                            .frame(width: 30, height: 30)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(effectiveAccent.opacity(0.5), lineWidth: 0.9)
                            )
                        Image(systemName: icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(effectiveAccent)
                    }

                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 5) {
                            Text("[\(code)]")
                                .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                                .foregroundColor(effectiveAccent)
                            Text(title)
                                .font(.system(size: 10.8, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                        }

                        Text(subtitle)
                            .font(.system(size: 8.6, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.74)
                    }

                    Spacer(minLength: 4)

                    Text(badge)
                        .font(.system(size: 8.6, weight: .bold, design: .monospaced))
                        .foregroundColor(effectiveAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(ZeroTheme.bgInner)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(effectiveAccent.opacity(0.55), lineWidth: 0.8)
                        )

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(effectiveAccent.opacity(0.8))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9.5)
            }
            .background(ZeroTheme.bgRow)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(effectiveAccent.opacity(0.38), lineWidth: 1.0)
            )
        }
        .buttonStyle(ZeroRowPressStyle())
    }
}

private struct ZeroRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
