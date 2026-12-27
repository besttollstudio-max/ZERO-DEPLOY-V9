import SwiftUI

/// Card 3: Khu QUẢN LÝ SERVER
/// - Khi bật Đếm ngược hoặc Bảo trì SEV-1: tự động hiện dải băng sọc vàng đen chạy viền trên/dưới
///   kèm thanh cảnh báo trạng thái và làm nổi bật dòng nguồn (CORE ONLINE / SHUTDOWN ARMED / CORE LOCKDOWN).
struct ZeroServerMenuSectionView: View {
    @ObservedObject var store: ZeroAdminStore

    var body: some View {
        VStack(spacing: 0) {
            if store.powerPhase.isHazardVisible {
                ZeroHazardStripeBar(
                    height: 6.5,
                    speed: store.powerPhase == .lockdown ? 34.0 : 22.0
                )
            }

            VStack(spacing: 9) {
                HStack {
                    Text("QUẢN LÝ SERVER")
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundColor(ZeroTheme.textMuted)

                    Spacer()

                    Button {
                        store.triggerSync()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 11, weight: .medium))
                                .rotationEffect(.degrees(store.isSyncing ? 360 : 0))
                                .animation(
                                    store.isSyncing
                                        ? .linear(duration: 0.7).repeatForever(autoreverses: false)
                                        : .default,
                                    value: store.isSyncing
                                )
                            Text("Đồng bộ")
                                .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        }
                        .foregroundColor(ZeroTheme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 2)

                if store.powerPhase.isHazardVisible {
                    alertStatusStrip
                }

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 7) {
                        ForEach(store.modules) { item in
                            if item.id == "power" {
                                powerModuleRow(item)
                            } else {
                                standardModuleRow(item)
                            }
                        }
                    }
                }
            }
            .padding(12)

            if store.powerPhase.isHazardVisible {
                ZeroHazardStripeBar(
                    height: 6.5,
                    speed: store.powerPhase == .lockdown ? 34.0 : 22.0
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(ZeroTheme.bgInner)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    store.powerPhase == .lockdown
                        ? ZeroTheme.borderRed.opacity(0.8)
                        : (store.powerPhase == .countdown ? ZeroTheme.borderAmber.opacity(0.8) : ZeroTheme.borderCard),
                    lineWidth: 1
                )
        )
    }

    private var alertStatusStrip: some View {
        let isLockdown = store.powerPhase == .lockdown
        let tint = isLockdown ? ZeroTheme.red : ZeroTheme.amber
        let bg = isLockdown ? ZeroTheme.badgeRedBg : ZeroTheme.badgeAmberBg
        let border = isLockdown ? ZeroTheme.borderRed : ZeroTheme.borderAmber
        let timeLabel = store.statusCountdownPill ?? "00:00"
        let text = isLockdown
            ? "ĐANG BẢO TRÌ · KHÓA APP KHÁCH (\(timeLabel))"
            : "ĐẾM NGƯỢC KHÓA APP KHÁCH · CÒN \(timeLabel)"

        return Button {
            if let powerItem = store.modules.first(where: { $0.id == "power" }) {
                store.openModule(powerItem)
            }
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
                let pulse = 0.45 + 0.55 * sin(timeline.date.timeIntervalSinceReferenceDate * 6.0)
                HStack(spacing: 7) {
                    Image(systemName: isLockdown ? "exclamationmark.triangle.fill" : "timer")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(tint)

                    Text(text)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .monospacedDigit()

                    Spacer(minLength: 4)

                    Circle()
                        .fill(tint.opacity(pulse))
                        .frame(width: 7, height: 7)
                        .shadow(color: tint.opacity(0.8 * pulse), radius: 4)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(bg.opacity(0.88))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(border.opacity(0.9), lineWidth: 1)
                )
            }
        }
        .buttonStyle(.plain)
    }

    private func powerModuleRow(_ item: ZeroMenuModule) -> some View {
        let phase = store.powerPhase
        let accent: Color = {
            switch phase {
            case .online:    return ZeroTheme.green
            case .countdown: return ZeroTheme.amber
            case .lockdown:  return ZeroTheme.red
            }
        }()
        let rowBg: Color = {
            switch phase {
            case .online:    return ZeroTheme.bgRow
            case .countdown: return ZeroTheme.badgeAmberBg.opacity(0.55)
            case .lockdown:  return ZeroTheme.badgeRedBg.opacity(0.75)
            }
        }()
        let rowBorder: Color = {
            switch phase {
            case .online:    return ZeroTheme.borderRow
            case .countdown: return ZeroTheme.borderAmber
            case .lockdown:  return ZeroTheme.red.opacity(0.8)
            }
        }()
        let badgeBg: Color = {
            switch phase {
            case .online:    return ZeroTheme.badgeGreenBg
            case .countdown: return ZeroTheme.badgeAmberBg
            case .lockdown:  return ZeroTheme.badgeRedBg
            }
        }()
        let badgeBorder: Color = {
            switch phase {
            case .online:    return ZeroTheme.borderGreen
            case .countdown: return ZeroTheme.borderAmber
            case .lockdown:  return ZeroTheme.borderRed
            }
        }()
        let badgeText: String = {
            switch phase {
            case .online:    return "LIVE"
            case .countdown: return ZeroClockFormat.mmss(store.graceRemainingSeconds)
            case .lockdown:  return "SEV-1"
            }
        }()

        return Button {
            store.openModule(item)
        } label: {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(accent)
                    .frame(width: 2.5, height: 18)

                Image(systemName: phase == .lockdown ? "lock.shield.fill" : item.systemIcon)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(accent)
                    .frame(width: 20, alignment: .center)

                Text(phase.menuTitle)
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(phase == .online ? ZeroTheme.textPrimary : ZeroTheme.textWhite)
                    .lineLimit(1)

                Spacer(minLength: 8)

                HStack(spacing: 4) {
                    Circle()
                        .fill(accent)
                        .frame(width: 5.5, height: 5.5)
                    Text(badgeText)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(accent)
                        .monospacedDigit()
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(badgeBg)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(badgeBorder, lineWidth: 1)
                )

                Image(systemName: "chevron.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(phase == .online ? ZeroTheme.textMuted.opacity(0.7) : accent.opacity(0.85))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 11)
            .background(rowBg)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(rowBorder, lineWidth: phase == .lockdown ? 1.2 : 1)
            )
            .shadow(color: phase == .lockdown ? ZeroTheme.red.opacity(0.24) : .clear, radius: 6)
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(ZeroRowPressStyle())
    }

    private func standardModuleRow(_ item: ZeroMenuModule) -> some View {
        Button {
            store.openModule(item)
        } label: {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(item.accentColor)
                    .frame(width: 2.5, height: 18)

                Image(systemName: item.systemIcon)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(item.accentColor)
                    .frame(width: 20, alignment: .center)

                Text(item.title)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundColor(ZeroTheme.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: 8)

                if item.id == "accounts" {
                    Text("\(store.totalAccountsCount)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.cyan)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(ZeroTheme.badgeCyanBg)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(ZeroTheme.borderCyan.opacity(0.75), lineWidth: 1)
                        )
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(ZeroTheme.textMuted.opacity(0.7))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 11)
            .background(ZeroTheme.bgRow)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(ZeroRowPressStyle())
    }
}

private struct ZeroRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .opacity(configuration.isPressed ? 0.86 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
