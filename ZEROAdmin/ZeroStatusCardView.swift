import SwiftUI

struct ZeroStatusCardView: View {
    @ObservedObject var store: ZeroAdminStore

    private static let clockFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return df
    }()

    var body: some View {
        let palette = store.palette
        let theme = store.currentTheme
        let cut = max(7, theme.chamferSize - 1)

        TimelineView(.periodic(from: .now, by: 1.0)) { timeline in
            let timeStr = Self.clockFormatter.string(from: timeline.date)
            let headerAccent = statusHeaderAccent(palette: palette, theme: theme)

            ZStack {
                LinearGradient(
                    colors: [
                        headerAccent.opacity(0.14),
                        ZeroTheme.bgArmorDeep
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                VStack(spacing: 0) {
                    // Header Strip (Tactical Crimson / Classic Emerald Radar / Quantum Cyan-Purple)
                    HStack(spacing: 7) {
                        if store.isSyncing {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: headerAccent))
                                .scaleEffect(0.62)
                                .frame(width: 14, height: 14)
                        } else if theme == .classic && store.powerPhase == .online {
                            ZeroBigRadarBayView(
                                accent: store.isConfigured ? ZeroTheme.green : ZeroTheme.cyan,
                                secondary: ZeroTheme.hazardYellow,
                                size: 22,
                                speed: 58.0
                            )
                        } else {
                            Circle()
                                .fill((store.powerPhase == .online && store.connectionState == .unconfigured) ? headerAccent : store.statusColor)
                                .frame(width: 7, height: 7)
                                .shadow(color: headerAccent, radius: 5)
                        }

                        Text(headerStatusTitle(theme: theme))
                            .font(.system(size: 10.2, weight: .heavy, design: .monospaced))
                            .tracking(0.5)
                            .foregroundColor(headerAccent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        Spacer(minLength: 4)

                        HStack(spacing: 4) {
                            if let pill = store.statusCountdownPill {
                                Text(pill)
                                    .foregroundColor(store.powerPhase == .lockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow)
                                    .fontWeight(.heavy)
                                    .monospacedDigit()
                                Text("·")
                                    .foregroundColor(ZeroTheme.textMuted)
                            } else if let ping = store.pingMs, store.isConfigured {
                                Text("PING \(ping)ms")
                                    .foregroundColor(ZeroTheme.green)
                                    .fontWeight(.bold)
                                Text("·")
                                    .foregroundColor(ZeroTheme.textMuted)
                            }
                            Text(timeStr)
                                .foregroundColor(ZeroTheme.textSecondary)
                                .monospacedDigit()
                        }
                        .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 11)
                    .frame(height: 27)
                    .background(headerAccent.opacity(0.14))
                    .overlay(
                        Rectangle()
                            .fill(headerAccent.opacity(0.45))
                            .frame(height: 0.8),
                        alignment: .bottom
                    )

                    // 5 Vertical Telemetry Columns (Honest Data — NO fake hardcoded counts!)
                    HStack(spacing: 4) {
                        telemetryColumn(
                            icon: "person.2.fill",
                            label: "ONL",
                            value: store.powerPhase == .lockdown
                                ? "0"
                                : (store.isConfigured ? (store.onlineCount.map(String.init) ?? "—") : "—"),
                            tag: "ONL/TOT",
                            primary: store.powerPhase.isHazardVisible ? ZeroTheme.red : (theme == .classic ? ZeroTheme.cyan : (theme == .quantum ? ZeroTheme.quantumCyan : ZeroTheme.hazardYellow)),
                            secondary: store.powerPhase.isHazardVisible ? ZeroTheme.hazardYellow : (theme == .classic ? ZeroTheme.green : (theme == .quantum ? ZeroTheme.quantumPurple : ZeroTheme.emberOrange)),
                            litCount: store.powerPhase == .lockdown ? 1 : (store.isConfigured ? 7 : 3),
                            isStandby: !store.isConfigured && store.powerPhase == .online,
                            theme: theme,
                            showDivider: true
                        )

                        telemetryColumn(
                            icon: "person.badge.key.fill",
                            label: "TK",
                            value: store.isConfigured
                                ? (store.accountCount.map(String.init) ?? "\(store.totalAccountsCount)")
                                : "\(store.totalAccountsCount) TK",
                            tag: "ACTIVE",
                            primary: store.powerPhase.isHazardVisible ? ZeroTheme.hazardYellow : (theme == .classic ? ZeroTheme.green : (theme == .quantum ? ZeroTheme.quantumPurple : ZeroTheme.emberOrange)),
                            secondary: store.powerPhase.isHazardVisible ? ZeroTheme.red : (theme == .classic ? ZeroTheme.cyan : (theme == .quantum ? ZeroTheme.quantumCyan : ZeroTheme.hazardYellow)),
                            litCount: store.isConfigured ? 8 : 5,
                            isStandby: false,
                            theme: theme,
                            showDivider: true
                        )

                        telemetryColumn(
                            icon: "shippingbox.fill",
                            label: "ĐƠN",
                            value: store.isConfigured ? (store.activeOrdersCount.map(String.init) ?? "—") : "WAIT",
                            tag: "QUEUED",
                            primary: store.powerPhase.isHazardVisible ? ZeroTheme.amber : (theme == .classic ? ZeroTheme.green : (theme == .quantum ? ZeroTheme.quantumCyan : ZeroTheme.hazardYellow)),
                            secondary: store.powerPhase.isHazardVisible ? ZeroTheme.red : (theme == .classic ? ZeroTheme.hazardYellow : (theme == .quantum ? ZeroTheme.green : ZeroTheme.amber)),
                            litCount: store.isConfigured ? 6 : 3,
                            isStandby: !store.isConfigured,
                            theme: theme,
                            showDivider: true
                        )

                        telemetryColumn(
                            icon: "lock.shield.fill",
                            label: "DV",
                            value: store.isConfigured ? (serviceRatioText ?? "—") : "—",
                            tag: "GATEWAY",
                            primary: store.powerPhase.isHazardVisible ? ZeroTheme.hazardYellow : (theme == .classic ? ZeroTheme.green : (theme == .quantum ? ZeroTheme.green : ZeroTheme.amber)),
                            secondary: store.powerPhase.isHazardVisible ? ZeroTheme.red : (theme == .classic ? ZeroTheme.green : (theme == .quantum ? ZeroTheme.quantumCyan : ZeroTheme.hazardYellow)),
                            litCount: store.isConfigured ? 9 : 3,
                            isStandby: !store.isConfigured,
                            theme: theme,
                            showDivider: true
                        )

                        telemetryColumn(
                            icon: "bell.badge.fill",
                            label: "THƯ",
                            value: store.powerPhase == .lockdown
                                ? "LOCK"
                                : (store.isConfigured ? (store.unreadMailCount.map(String.init) ?? "—") : "IDLE"),
                            tag: "STATUS",
                            primary: store.powerPhase == .lockdown ? ZeroTheme.red : (theme == .tactical ? ZeroTheme.red : palette.secondaryAccent),
                            secondary: theme == .tactical ? ZeroTheme.neonRed : palette.primaryAccent,
                            litCount: store.powerPhase == .lockdown ? 10 : (store.isConfigured ? 5 : 3),
                            isStandby: !store.isConfigured && store.powerPhase == .online,
                            theme: theme,
                            showDivider: false
                        )
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 7)
                    .padding(.bottom, 6)
                }
            }
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: store.isDetailExpanded ? palette.activeBorder : headerAccent,
                    secondary: palette.secondaryBracketColor,
                    cut: cut,
                    lineWidth: store.isDetailExpanded ? 1.65 : 1.3,
                    showLeftPillar: false,
                    glowStrength: 0.36,
                    showCornerTicks: false
                )
            )
            .shadow(color: headerAccent.opacity(0.20), radius: 8)
            .contentShape(ZeroChamferedShape(cut: cut))
            .onTapGesture {
                ZeroHaptics.light()
                withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                    store.isDetailExpanded.toggle()
                }
            }
        }
    }

    private func headerStatusTitle(theme: ZeroHUDTheme) -> String {
        switch store.powerPhase {
        case .lockdown:  return "SEV-1 BLACKOUT // ALL TERMINALS SEALED"
        case .countdown: return "KILLSWITCH ARMED // PURGE PENDING"
        case .online:
            switch store.connectionState {
            case .unconfigured:
                return "\(theme.label) CORE // STANDBY · CHƯA CẤU HÌNH"
            case .online:
                return "\(theme.label) CORE ONLINE // NOMINAL"
            case .offline:
                return "\(theme.label) CORE // MẤT KẾT NỐI"
            case .maintenance:
                return "SEV-1 BLACKOUT // MAINTENANCE"
            }
        }
    }

    private func statusHeaderAccent(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> Color {
        switch store.powerPhase {
        case .lockdown:  return ZeroTheme.red
        case .countdown: return ZeroTheme.hazardYellow
        case .online:
            switch theme {
            case .classic:  return ZeroTheme.green
            case .tactical: return ZeroTheme.red
            case .quantum:  return ZeroTheme.quantumCyan
            }
        }
    }

    private var serviceRatioText: String? {
        guard let enabled = store.serviceEnabledCount,
              let total = store.serviceTotalCount else {
            return nil
        }
        return "\(enabled)/\(total)"
    }

    private func telemetryColumn(
        icon: String,
        label: String,
        value: String,
        tag: String,
        primary: Color,
        secondary: Color,
        litCount: Int,
        isStandby: Bool,
        theme: ZeroHUDTheme,
        showDivider: Bool
    ) -> some View {
        HStack(spacing: 4) {
            VStack(spacing: 3.5) {
                HStack(spacing: 2.5) {
                    Image(systemName: icon)
                        .font(.system(size: 7.8, weight: .bold))
                        .foregroundColor(primary)
                    Text(label)
                        .font(.system(size: 8.2, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textSecondary)
                }
                .lineLimit(1)

                Text(value)
                    .font(.system(size: 10.6, weight: .heavy, design: .monospaced))
                    .foregroundColor(isStandby ? ZeroTheme.textPrimary.opacity(0.75) : ZeroTheme.textWhite)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)

                // Tall glowing vertical LED meter (Tactical), Spectrum (Quantum), Sleek Bar (Classic)
                if theme == .tactical {
                    ZeroVerticalLEDMeter(
                        litCount: litCount,
                        totalCount: 9,
                        startColor: primary,
                        endColor: secondary,
                        barHeight: 11,
                        isStandbyPulse: isStandby
                    )
                    .padding(.horizontal, 1)
                } else if theme == .quantum {
                    ZeroSpectrumBarsView(
                        primary: primary,
                        secondary: secondary,
                        barCount: 9,
                        height: 11
                    )
                    .padding(.horizontal, 1)
                } else {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(primary.opacity(0.18))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [primary, secondary],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(8, geo.size.width * CGFloat(Double(litCount) / 10.0)))
                                .shadow(color: primary.opacity(0.7), radius: 2.5)
                        }
                    }
                    .frame(height: 4.0)
                    .padding(.vertical, 3.5)
                    .padding(.horizontal, 2)
                }

                // Mini framed tag pill underneath
                Text(tag)
                    .font(.system(size: 6.9, weight: .heavy, design: .monospaced))
                    .foregroundColor(primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 1.8)
                    .background(primary.opacity(0.12))
                    .overlay(
                        ZeroChamferedShape(cut: 2.5)
                            .stroke(primary.opacity(0.62), lineWidth: 0.7)
                    )
            }
            .frame(maxWidth: .infinity)

            if showDivider {
                Rectangle()
                    .fill(ZeroTheme.hairline.opacity(0.85))
                    .frame(width: 0.8, height: 48)
            }
        }
    }
}
