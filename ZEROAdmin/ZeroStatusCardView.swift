import SwiftUI

/// Card 2: Khung Trạng Thái 2 tầng — chạm để mở / thu gọn CHI TIẾT SERVER.
/// Tự đổi tông màu cảnh báo khi đang ĐẾM NGƯỢC hoặc BẢO TRÌ SEV-1.
struct ZeroStatusCardView: View {
    @ObservedObject var store: ZeroAdminStore

    private static let clockFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return df
    }()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { timeline in
            let timeStr = Self.clockFormatter.string(from: timeline.date)

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    if store.isSyncing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: ZeroTheme.textMuted))
                            .scaleEffect(0.68)
                            .frame(width: 12, height: 12)
                    } else {
                        Circle()
                            .fill(store.statusColor)
                            .frame(width: 7, height: 7)
                            .shadow(
                                color: dotGlowColor,
                                radius: 5
                            )
                    }

                    Text(store.statusLabel)
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .tracking(0.6)
                        .foregroundColor(statusLabelTextColor)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    HStack(spacing: 5) {
                        Text(store.appVersion)
                            .foregroundColor(store.powerPhase == .lockdown ? ZeroTheme.textSecondary : ZeroTheme.cyan)

                        if let pill = store.statusCountdownPill {
                            Text("·")
                                .foregroundColor(ZeroTheme.textMuted)
                            Text(pill)
                                .foregroundColor(store.powerPhase == .lockdown ? ZeroTheme.red : ZeroTheme.amber)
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
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 9)

                Rectangle()
                    .fill(store.powerPhase == .lockdown ? ZeroTheme.borderRed.opacity(0.45) : ZeroTheme.hairline)
                    .frame(height: 1)

                HStack(spacing: 0) {
                    metricCell(
                        label: "ONL",
                        value: store.powerPhase == .lockdown
                            ? "0"
                            : (store.isConfigured ? store.onlineCount.map(String.init) : nil),
                        valueColor: store.powerPhase == .lockdown ? ZeroTheme.red : ZeroTheme.green
                    )
                    verticalDivider
                    metricCell(
                        label: "TK",
                        value: store.isConfigured ? store.accountCount.map(String.init) : nil,
                        valueColor: ZeroTheme.textPrimary
                    )
                    verticalDivider
                    metricCell(
                        label: "ĐƠN",
                        value: store.isConfigured ? store.activeOrdersCount.map(String.init) : nil,
                        valueColor: ZeroTheme.cyan
                    )
                    verticalDivider
                    metricCell(
                        label: "DV",
                        value: store.isConfigured ? serviceRatioText : nil,
                        valueColor: ZeroTheme.amber
                    )
                    verticalDivider
                    metricCell(
                        label: "THƯ",
                        value: store.isConfigured ? store.unreadMailCount.map(String.init) : nil,
                        valueColor: ZeroTheme.textPrimary
                    )
                }
                .padding(.top, 9)
                .padding(.bottom, 6)
                .padding(.horizontal, 4)

                Capsule()
                    .fill(handleColor)
                    .frame(width: 28, height: 2.5)
                    .padding(.bottom, 6)
            }
            .background(cardBgColor)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(cardBorderColor, lineWidth: 1)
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
        case .lockdown:  return ZeroTheme.red.opacity(0.75)
        case .countdown: return ZeroTheme.amber.opacity(0.70)
        case .online:    return store.connectionState == .online ? ZeroTheme.green.opacity(0.55) : .clear
        }
    }

    private var statusLabelTextColor: Color {
        switch store.powerPhase {
        case .lockdown:  return ZeroTheme.red
        case .countdown: return ZeroTheme.amber
        case .online:    return store.isConfigured ? ZeroTheme.textPrimary : ZeroTheme.textMuted
        }
    }

    private var cardBgColor: Color {
        switch store.powerPhase {
        case .lockdown:  return Color(red: 26/255, green: 15/255, blue: 19/255)
        case .countdown: return Color(red: 24/255, green: 21/255, blue: 18/255)
        case .online:    return ZeroTheme.bgInner
        }
    }

    private var cardBorderColor: Color {
        if store.isDetailExpanded {
            return ZeroTheme.cyan.opacity(0.50)
        }
        switch store.powerPhase {
        case .lockdown:  return ZeroTheme.borderRed.opacity(0.90)
        case .countdown: return ZeroTheme.borderAmber.opacity(0.85)
        case .online:    return ZeroTheme.borderCard
        }
    }

    private var handleColor: Color {
        if store.isDetailExpanded { return ZeroTheme.cyan.opacity(0.65) }
        switch store.powerPhase {
        case .lockdown:  return ZeroTheme.red.opacity(0.55)
        case .countdown: return ZeroTheme.amber.opacity(0.55)
        case .online:    return ZeroTheme.borderCard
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
            .frame(width: 1, height: 13)
    }

    private func metricCell(label: String, value: String?, valueColor: Color) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10.5, weight: .regular, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
            if let v = value {
                Text(v)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(valueColor)
            }
        }
        .frame(maxWidth: .infinity)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}
