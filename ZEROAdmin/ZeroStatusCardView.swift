import SwiftUI

struct ZeroStatusCardView: View {
    @ObservedObject var store: ZeroAdminStore

    var body: some View {
        let cut: CGFloat = 9
        let sevText: String = {
            switch store.powerPhase {
            case .online:    return store.isConfigured ? "READY" : "STANDBY"
            case .countdown: return ZeroClockFormat.mmss(store.graceRemainingSeconds)
            case .lockdown:  return "LOCKED"
            }
        }()
        let clientsValue: String = {
            if store.powerPhase == .lockdown { return "0 / \(store.totalAccountsCount)" }
            if let onl = store.onlineCount, let tot = store.accountCount, store.isConfigured {
                return "\(onl) / \(tot)"
            }
            return "\(store.onlineAccountsCount) / \(store.totalAccountsCount)"
        }()
        let trafficValue: String = {
            if let ping = store.pingMs, store.isConfigured {
                return "\(ping) ms"
            }
            return "—"
        }()
        let ordersValue: String = {
            if let ord = store.activeOrdersCount, store.isConfigured {
                return "\(ord) ACTIVE"
            }
            return "— ACTIVE"
        }()
        let servicesValue: String = {
            if let en = store.serviceEnabledCount, let tot = store.serviceTotalCount, store.isConfigured {
                return "\(en) / \(tot)"
            }
            return "— / —"
        }()

        VStack(spacing: 0) {
            // Header đỏ rực giống hệt ảnh mẫu
            HStack(spacing: 7) {
                Circle()
                    .fill(ZeroTheme.red)
                    .frame(width: 7, height: 7)

                Text(store.statusLabel)
                    .font(.system(size: 10.6, weight: .heavy, design: .monospaced))
                    .tracking(0.55)
                    .foregroundColor(ZeroTheme.neonRed)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)

                Spacer(minLength: 4)

                Image(systemName: store.isDetailExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(ZeroTheme.hazardYellow.opacity(0.8))
            }
            .padding(.horizontal, 11)
            .frame(height: 27)
            .background(
                LinearGradient(
                    colors: [Color(red: 56/255, green: 14/255, blue: 18/255), Color(red: 28/255, green: 11/255, blue: 13/255)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .overlay(
                Rectangle().fill(ZeroTheme.red.opacity(0.45)).frame(height: 0.8),
                alignment: .bottom
            )

            // 5 cột chỉ số LED đứng chuẩn mẫu Tactical
            HStack(spacing: 6) {
                metricColumn(
                    icon: "person.2.fill",
                    label: "CLIENTS:",
                    value: clientsValue,
                    valueColor: ZeroTheme.textWhite,
                    litCount: store.powerPhase == .lockdown ? 1 : (store.isConfigured ? 6 : 3),
                    ledStart: ZeroTheme.hazardYellow,
                    ledEnd: ZeroTheme.amber,
                    tag: "ONL / TOT",
                    tagColor: ZeroTheme.hazardYellow
                )

                metricColumn(
                    icon: "bolt.fill",
                    label: "TRAFFIC:",
                    value: trafficValue,
                    valueColor: ZeroTheme.textWhite,
                    litCount: store.isConfigured ? 5 : 2,
                    ledStart: ZeroTheme.amber,
                    ledEnd: ZeroTheme.emberOrange,
                    tag: store.isConfigured ? "LIVE" : "IDLE",
                    tagColor: ZeroTheme.neonRed
                )

                metricColumn(
                    icon: "shippingbox.fill",
                    label: "ĐƠN CHẠY:",
                    value: ordersValue,
                    valueColor: ZeroTheme.textWhite,
                    litCount: store.isConfigured ? 6 : 3,
                    ledStart: ZeroTheme.hazardYellow,
                    ledEnd: ZeroTheme.amber,
                    tag: "QUEUED",
                    tagColor: ZeroTheme.hazardYellow
                )

                metricColumn(
                    icon: "lock.fill",
                    label: "DỊCH VỤ:",
                    value: servicesValue,
                    valueColor: ZeroTheme.textWhite,
                    litCount: store.isConfigured ? 11 : 4,
                    ledStart: ZeroTheme.hazardYellow,
                    ledEnd: ZeroTheme.amber,
                    tag: "ACTIVE",
                    tagColor: ZeroTheme.hazardYellow
                )

                metricColumn(
                    icon: "light.beacon.max.fill",
                    label: "SEV-1:",
                    value: sevText,
                    valueColor: ZeroTheme.neonRed,
                    litCount: store.powerPhase == .lockdown ? 12 : (store.powerPhase == .countdown ? 9 : 6),
                    ledStart: ZeroTheme.red,
                    ledEnd: ZeroTheme.neonRed,
                    tag: "STATUS",
                    tagColor: ZeroTheme.neonRed
                )
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 28/255, green: 12/255, blue: 14/255), ZeroTheme.bgArmorDeep],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(ZeroChamferedShape(cut: cut))
        .overlay(
            ZeroArmorRimOverlay(
                primary: store.isDetailExpanded ? ZeroTheme.hazardYellow : ZeroTheme.amber,
                secondary: ZeroTheme.red,
                cut: cut,
                lineWidth: store.isDetailExpanded ? 1.7 : 1.45,
                showInnerBevel: true,
                showSidePillars: true,
                pillarColor: ZeroTheme.red,
                showNotchBars: true
            )
        )
        .contentShape(ZeroChamferedShape(cut: cut))
        .onTapGesture {
            ZeroHaptics.light()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                store.isDetailExpanded.toggle()
            }
        }
    }

    private func metricColumn(
        icon: String,
        label: String,
        value: String,
        valueColor: Color,
        litCount: Int,
        ledStart: Color,
        ledEnd: Color,
        tag: String,
        tagColor: Color
    ) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 2.5) {
                Image(systemName: icon)
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundColor(tagColor)
                Text(label)
                    .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.hazardYellow.opacity(0.88))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.72)

            Text(value)
                .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                .foregroundColor(valueColor)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.68)

            ZeroVerticalLEDMeter(
                litCount: litCount,
                totalCount: 12,
                startColor: ledStart,
                endColor: ledEnd,
                barHeight: 10
            )

            Text(tag)
                .font(.system(size: 6.9, weight: .bold, design: .monospaced))
                .foregroundColor(tagColor)
                .lineLimit(1)
                .minimumScaleFactor(0.70)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
                .background(tagColor.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .stroke(tagColor.opacity(0.60), lineWidth: 0.7)
                )
        }
        .frame(maxWidth: .infinity)
    }
}
