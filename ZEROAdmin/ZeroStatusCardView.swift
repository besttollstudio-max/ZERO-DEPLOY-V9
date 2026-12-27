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

        TimelineView(.periodic(from: .now, by: 1.0)) { timeline in
            let timeStr = Self.clockFormatter.string(from: timeline.date)

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    if store.isSyncing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: palette.primaryAccent))
                            .scaleEffect(0.68)
                            .frame(width: 18, height: 18)
                    } else if theme == .classic && store.powerPhase == .online {
                        ZeroTacticalRadarView(
                            accent: store.isConfigured ? ZeroTheme.green : ZeroTheme.cyan,
                            size: 20,
                            speed: 54.0,
                            showTicks: false
                        )
                    } else {
                        Circle()
                            .fill(store.statusColor)
                            .frame(width: 8, height: 8)
                            .shadow(color: dotGlowColor, radius: 6)
                    }

                    Text(store.statusLabel)
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .tracking(0.5)
                        .foregroundColor(statusLabelTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Spacer(minLength: 4)

                    HStack(spacing: 5) {
                        Text(store.appVersion)
                            .foregroundColor(store.powerPhase == .lockdown ? ZeroTheme.textSecondary : palette.primaryAccent)
                            .fontWeight(.bold)

                        if let pill = store.statusCountdownPill {
                            Text("·")
                                .foregroundColor(ZeroTheme.textMuted)
                            Text(pill)
                                .foregroundColor(store.powerPhase == .lockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow)
                                .monospacedDigit()
                        } else if let ping = store.pingMs, store.isConfigured {
                            Text("·")
                                .foregroundColor(ZeroTheme.textMuted)
                            Text("\(ping)ms")
                                .foregroundColor(ZeroTheme.green)
                        }

                        Text("·")
                            .foregroundColor(ZeroTheme.textMuted)
                        Text(timeStr)
                            .foregroundColor(ZeroTheme.textMuted)
                            .monospacedDigit()
                    }
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)
                }
                .padding(.horizontal, 12)
                .padding(.top, 9)
                .padding(.bottom, 8)

                Rectangle()
                    .fill(store.powerPhase == .lockdown ? ZeroTheme.borderRed.opacity(0.45) : palette.primaryAccent.opacity(0.22))
                    .frame(height: 1)

                HStack(spacing: 0) {
                    metricCell(
                        label: "ONL",
                        value: store.powerPhase == .lockdown
                            ? "0"
                            : (store.isConfigured ? store.onlineCount.map(String.init) : nil),
                        valueColor: store.powerPhase == .lockdown ? ZeroTheme.red : palette.primaryAccent,
                        barFraction: store.powerPhase == .lockdown ? 0.08 : (store.isConfigured ? 0.72 : 0.25),
                        barSecondary: palette.secondaryAccent
                    )
                    verticalDivider
                    metricCell(
                        label: "TK",
                        value: store.isConfigured
                            ? store.accountCount.map(String.init)
                            : "\(store.totalAccountsCount)",
                        valueColor: ZeroTheme.textPrimary,
                        barFraction: store.isConfigured ? 0.65 : 0.40,
                        barSecondary: palette.primaryAccent
                    )
                    verticalDivider
                    metricCell(
                        label: "ĐƠN",
                        value: store.isConfigured ? store.activeOrdersCount.map(String.init) : nil,
                        valueColor: palette.secondaryAccent,
                        barFraction: store.isConfigured ? 0.58 : 0.22,
                        barSecondary: palette.tertiaryAccent
                    )
                    verticalDivider
                    metricCell(
                        label: "DV",
                        value: store.isConfigured ? serviceRatioText : nil,
                        valueColor: palette.tertiaryAccent,
                        barFraction: store.isConfigured ? 0.90 : 0.20,
                        barSecondary: palette.primaryAccent
                    )
                    verticalDivider
                    metricCell(
                        label: "THƯ",
                        value: store.isConfigured ? store.unreadMailCount.map(String.init) : nil,
                        valueColor: ZeroTheme.textPrimary,
                        barFraction: store.isConfigured ? 0.35 : 0.15,
                        barSecondary: palette.secondaryAccent
                    )
                }
                .padding(.top, 8)
                .padding(.bottom, 5)
                .padding(.horizontal, 6)

                Capsule()
                    .fill(handleColor)
                    .frame(width: 30, height: 2.5)
                    .padding(.bottom, 5)
            }
            .background(palette.cardTintBackground)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(cardBorderColor, lineWidth: 1.15)
                    ZeroHUDCornerBrackets(
                        color: palette.bracketColor.opacity(0.75),
                        secondaryColor: palette.secondaryBracketColor.opacity(0.75),
                        length: 7,
                        lineWidth: theme == .tactical ? 1.8 : 1.2,
                        inset: 4
                    )
                }
            )
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .onTapGesture {
                ZeroHaptics.light()
                withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                    store.isDetailExpanded.toggle()
                }
            }
        }
    }

    private var dotGlowColor: Color {
        switch store.powerPhase {
        case .lockdown:  return ZeroTheme.red.opacity(0.88)
        case .countdown: return ZeroTheme.hazardYellow.opacity(0.85)
        case .online:    return store.connectionState == .online ? store.palette.primaryAccent.opacity(0.65) : .clear
        }
    }

    private var statusLabelTextColor: Color {
        switch store.powerPhase {
        case .lockdown:  return ZeroTheme.neonRed
        case .countdown: return ZeroTheme.hazardYellow
        case .online:    return store.isConfigured ? store.palette.primaryAccent : ZeroTheme.textSecondary
        }
    }

    private var cardBorderColor: Color {
        if store.isDetailExpanded {
            return store.palette.activeBorder
        }
        return store.palette.cardBorder
    }

    private var handleColor: Color {
        if store.isDetailExpanded { return store.palette.primaryAccent }
        switch store.powerPhase {
        case .lockdown:  return ZeroTheme.red.opacity(0.75)
        case .countdown: return ZeroTheme.hazardYellow.opacity(0.75)
        case .online:    return store.palette.primaryAccent.opacity(0.45)
        }
    }

    private var serviceRatioText: String? {
        guard let enabled = store.serviceEnabledCount,
              let total = store.serviceTotalCount else {
            return nil
        }
        return "\(enabled)/\(total)"
    }

    private var verticalDivider: some View {
        Rectangle()
            .fill(ZeroTheme.hairline)
            .frame(width: 1, height: 22)
    }

    private func metricCell(
        label: String,
        value: String?,
        valueColor: Color,
        barFraction: Double,
        barSecondary: Color
    ) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 3) {
                Text(label)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textMuted)
                Text(value ?? "—")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(value != nil ? valueColor : ZeroTheme.textMuted.opacity(0.7))
                    .monospacedDigit()
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)

            ZeroStatusMeterBar(
                theme: store.currentTheme,
                fillFraction: barFraction,
                primaryColor: value != nil ? valueColor : ZeroTheme.textMuted.opacity(0.6),
                secondaryColor: barSecondary
            )
            .padding(.horizontal, 5)
        }
        .frame(maxWidth: .infinity)
    }
}
