import SwiftUI

struct ZeroServerMenuSectionView: View {
    @ObservedObject var store: ZeroAdminStore

    var body: some View {
        let isHazard = store.powerPhase.isHazardVisible

        VStack(spacing: 6) {
            // Dải phân khu công nghiệp trên (chạm để đồng bộ nhanh)
            Button {
                store.triggerSync()
            } label: {
                ZeroHazardChevronBanner(
                    text: isHazard
                        ? "SEV-1 EMERGENCY DIRECTIVE · LOCKOUT ACTIVE"
                        : "TACTICAL DIRECTIVE: EXECUTIVE OPERATIONS CONTROL",
                    primary: isHazard ? ZeroTheme.red : ZeroTheme.hazardYellow,
                    height: 21,
                    isSyncing: store.isSyncing
                )
            }
            .buttonStyle(.plain)

            if isHazard {
                alertStatusStrip
            }

            // Danh sách các khối giáp độc lập [01] -> [07] cuộn mượt 60/120fps
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8) {
                    // [01] CORE POWER & EMERGENCY KILLSWITCH
                    heroPowerCard

                    // [02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY
                    telemetryMonitorCard

                    // Hàng 2 ô song song: [03] QUẢN LÝ TÀI KHOẢN & [04] QUẢN LÝ DỊCH VỤ
                    HStack(spacing: 8) {
                        accountsTile
                        servicesTile
                    }

                    // [05] CẤU HÌNH HỆ THỐNG & CORE VAULT
                    configVaultCard

                    // [06] THÔNG BÁO & PUSH REALTIME (Header có sọc cảnh báo đỏ-cam toàn phần)
                    broadcastPushCard

                    // [07] HỘP THƯ BẢO MẬT (giữ trọn đủ 7 module của v1.3.1)
                    mailboxCard
                }
                .padding(.horizontal, 1)
                .padding(.vertical, 1)
            }

            // Dải chân trang HUD chuẩn quân sự
            ZeroHazardChevronBanner(
                text: isHazard
                    ? "SEV-1 BLACKOUT ACTIVE · ADMIN OVERRIDE ONLY"
                    : "TACTICAL COMMAND CORE \(store.appVersion) · ENCRYPTED COMBAT PROTOCOL",
                primary: isHazard ? ZeroTheme.red : ZeroTheme.hazardYellow,
                height: 19,
                isSyncing: false
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // MARK: - Alert Strip khi đếm ngược / Blackout
    private var alertStatusStrip: some View {
        let isLockdown = store.powerPhase == .lockdown
        let tint = isLockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow
        let timeLabel = store.statusCountdownPill ?? "00:00"
        let text = isLockdown
            ? "BLACKOUT ACTIVE · ALL CLIENTS SEALED (\(timeLabel))"
            : "KILLSWITCH ARMED · CLIENT PURGE IN \(timeLabel)"

        return Button {
            store.openModule(id: "power")
        } label: {
            HStack(spacing: 7) {
                Image(systemName: isLockdown ? "exclamationmark.triangle.fill" : "timer")
                    .font(.system(size: 10.5, weight: .heavy))
                    .foregroundColor(tint)

                Text(text)
                    .font(.system(size: 9.2, weight: .heavy, design: .monospaced))
                    .foregroundColor(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .monospacedDigit()

                Spacer(minLength: 4)

                Circle()
                    .fill(tint)
                    .frame(width: 6.5, height: 6.5)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6.5)
            .background(isLockdown ? ZeroTheme.badgeRedBg : ZeroTheme.badgeAmberBg)
            .clipShape(ZeroChamferedShape(cut: 6))
            .overlay(
                ZeroChamferedShape(cut: 6)
                    .stroke(isLockdown ? ZeroTheme.red : ZeroTheme.hazardYellow, lineWidth: 1.2)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - [01] CORE POWER & EMERGENCY KILLSWITCH
    private var heroPowerCard: some View {
        let phase = store.powerPhase
        let cut: CGFloat = 10
        let subLine: String = {
            switch phase {
            case .online:
                return store.isConfigured
                    ? "CORE ONLINE · \(store.onlineCount ?? 0) CLIENTS · 100% NOMINAL"
                    : "CORE ONLINE · REACTOR NOMINAL · SEV-1 READY"
            case .countdown:
                return "KILLSWITCH ARMED · T-MINUS \(ZeroClockFormat.mmss(store.graceRemainingSeconds))"
            case .lockdown:
                return "SEV-1 BLACKOUT · ALL CLIENT APPS SEALED"
            }
        }()
        let protocolTag: String = {
            switch phase {
            case .online:    return "[ LOCKDOWN PROTOCOL: ARMED ]"
            case .countdown: return "[ PURGE COUNTDOWN: \(ZeroClockFormat.mmss(store.graceRemainingSeconds)) ]"
            case .lockdown:  return "[ ALL CLIENTS SEALED · HTTP 503 ]"
            }
        }()

        return Button {
            store.openModule(id: "power")
        } label: {
            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: phase == .lockdown ? "lock.shield.fill" : "power",
                    title: "[01] CORE POWER & EMERGENCY KILLSWITCH",
                    accent: ZeroTheme.hazardYellow,
                    headerBg: Color(red: 56/255, green: 26/255, blue: 14/255),
                    rightBadge: nil,
                    showHazardTicks: true,
                    hazardColor: ZeroTheme.red,
                    barHeight: 23
                )

                HStack(spacing: 11) {
                    ZeroRadiationEmblemView(phase: phase, size: 50, onlineTheme: .tactical)
                        .padding(.leading, 2)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(phase == .online ? "CORE POWER & SERVER KILLSWITCH (SEV-1)" : phase.menuTitle)
                            .font(.system(size: 11.2, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        HStack(spacing: 4) {
                            Circle()
                                .fill(phase == .countdown ? ZeroTheme.hazardYellow : ZeroTheme.red)
                                .frame(width: 5, height: 5)
                            Text(subLine)
                                .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .monospacedDigit()
                        }

                        ZeroFullWidthECGView(
                            phase: phase,
                            waveColor: phase == .countdown ? ZeroTheme.amber : ZeroTheme.red,
                            height: 32
                        )

                        HStack(spacing: 6) {
                            Text(protocolTag)
                                .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.neonRed)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(ZeroTheme.red.opacity(0.14))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                                        .stroke(ZeroTheme.red.opacity(0.72), lineWidth: 0.8)
                                )

                            Spacer(minLength: 2)

                            HStack(spacing: 3) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 8.8, weight: .black))
                                Text("CONTROL")
                                    .font(.system(size: 9.0, weight: .heavy, design: .monospaced))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 8.0, weight: .black))
                            }
                            .foregroundColor(ZeroTheme.hazardYellow)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.top, 8)
                .padding(.bottom, 9)
            }
            .background(
                LinearGradient(
                    colors: [ZeroTheme.bgCrimsonCard, ZeroTheme.bgCrimsonDeep, ZeroTheme.bgArmorDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: ZeroTheme.hazardYellow,
                    secondary: ZeroTheme.amber,
                    cut: cut,
                    lineWidth: 1.55,
                    showInnerBevel: true,
                    showSidePillars: true,
                    pillarColor: ZeroTheme.red,
                    showNotchBars: false
                )
            )
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY
    private var telemetryMonitorCard: some View {
        let cut: CGFloat = 9
        let subLine: String = {
            if let orders = store.activeOrdersCount, store.isConfigured {
                return "\(orders) RUNNING QUEUES · LATENCY: \(store.pingMs.map { "\($0)ms" } ?? "—")"
            }
            return "TELEMETRY STANDBY · CHỜ KẾT NỐI SERVER"
        }()
        let badge = store.isConfigured ? "LIVE" : "STANDBY"

        return Button {
            store.openModule(id: "monitor")
        } label: {
            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "chart.xyaxis.line",
                    title: "[02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY",
                    accent: ZeroTheme.hazardYellow,
                    headerBg: Color(red: 42/255, green: 34/255, blue: 14/255),
                    rightBadge: nil,
                    showHazardTicks: false,
                    barHeight: 22
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text("GIÁM SÁT REALTIME & TIẾN ĐỘ ĐƠN CHẠY")
                        .font(.system(size: 11.0, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(spacing: 4) {
                        Circle()
                            .fill(ZeroTheme.hazardYellow)
                            .frame(width: 4.5, height: 4.5)
                        Text(subLine)
                            .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }

                    ZeroPanoramicTelemetryChartView(
                        primaryColor: ZeroTheme.hazardYellow,
                        secondaryColor: ZeroTheme.red,
                        readoutBadge: badge,
                        height: 52
                    )
                }
                .padding(.horizontal, 10)
                .padding(.top, 7)
                .padding(.bottom, 9)
            }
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
                    primary: ZeroTheme.goldDimBorder,
                    secondary: ZeroTheme.goldBorder,
                    cut: cut,
                    lineWidth: 1.25,
                    showInnerBevel: false,
                    showSidePillars: false,
                    showNotchBars: false
                )
            )
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [03] QUẢN LÝ TÀI KHOẢN (Ô trái)
    private var accountsTile: some View {
        let cut: CGFloat = 8

        return Button {
            store.openModule(id: "accounts")
        } label: {
            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "person.2.fill",
                    title: "[03] QUẢN LÝ TÀI KHOẢN",
                    accent: ZeroTheme.hazardYellow,
                    headerBg: Color(red: 46/255, green: 36/255, blue: 14/255),
                    rightBadge: nil,
                    showHazardTicks: true,
                    hazardColor: ZeroTheme.goldBorder,
                    barHeight: 21
                )

                HStack(spacing: 8) {
                    Image(systemName: "person.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(ZeroTheme.amber)
                        .frame(width: 30)

                    VStack(alignment: .leading, spacing: 3.5) {
                        Text("QUẢN LÝ TÀI KHOẢN")
                            .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        HStack(spacing: 3) {
                            Circle()
                                .fill(ZeroTheme.amber)
                                .frame(width: 4, height: 4)
                            Text("\(store.totalAccountsCount) ACCOUNTS · \(store.onlineAccountsCount) ONL")
                                .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.70)
                        }

                        HStack(spacing: 3) {
                            Text("[ IDENTITY VAULT ]")
                                .font(.system(size: 7.2, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.hazardYellow)
                                .lineLimit(1)
                                .minimumScaleFactor(0.70)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1.8)
                                .background(ZeroTheme.hazardYellow.opacity(0.10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                                        .stroke(ZeroTheme.goldBorder, lineWidth: 0.7)
                                )
                            Spacer(minLength: 1)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(ZeroTheme.hazardYellow)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 9)
            }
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
                    lineWidth: 1.25,
                    showInnerBevel: false,
                    showSidePillars: false,
                    showNotchBars: false
                )
            )
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [04] QUẢN LÝ DỊCH VỤ (Ô phải)
    private var servicesTile: some View {
        let cut: CGFloat = 8
        let ratioText: String = {
            if let en = store.serviceEnabledCount, let tot = store.serviceTotalCount, store.isConfigured {
                return "\(en)/\(tot) ACTIVE"
            }
            return "STANDBY · READY"
        }()

        return Button {
            store.openModule(id: "services")
        } label: {
            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "shippingbox.fill",
                    title: "[04] QUẢN LÝ DỊCH VỤ",
                    accent: ZeroTheme.hazardYellow,
                    headerBg: Color(red: 46/255, green: 36/255, blue: 14/255),
                    rightBadge: nil,
                    showHazardTicks: false,
                    barHeight: 21
                )

                HStack(spacing: 8) {
                    ZeroIsometricCubesIcon(color: ZeroTheme.hazardYellow, size: 30)

                    VStack(alignment: .leading, spacing: 3.5) {
                        Text("QUẢN LÝ DỊCH VỤ")
                            .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        HStack(spacing: 3) {
                            Circle()
                                .fill(ZeroTheme.amber)
                                .frame(width: 4, height: 4)
                            Text(ratioText)
                                .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.70)
                        }

                        HStack(spacing: 3) {
                            Text("[ GATEWAY ONLINE ]")
                                .font(.system(size: 7.2, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.hazardYellow)
                                .lineLimit(1)
                                .minimumScaleFactor(0.70)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1.8)
                                .background(ZeroTheme.hazardYellow.opacity(0.10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                                        .stroke(ZeroTheme.goldBorder, lineWidth: 0.7)
                                )
                            Spacer(minLength: 1)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(ZeroTheme.hazardYellow)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 9)
            }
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
                    lineWidth: 1.25,
                    showInnerBevel: false,
                    showSidePillars: false,
                    showNotchBars: false
                )
            )
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [05] CẤU HÌNH HỆ THỐNG & CORE VAULT
    private var configVaultCard: some View {
        let cut: CGFloat = 9

        return Button {
            store.openModule(id: "config")
        } label: {
            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "gearshape.fill",
                    title: "[05] CẤU HÌNH HỆ THỐNG & CORE VAULT",
                    accent: ZeroTheme.amber,
                    headerBg: Color(red: 58/255, green: 24/255, blue: 14/255),
                    rightBadge: nil,
                    showHazardTicks: false,
                    barHeight: 21
                )

                HStack(spacing: 12) {
                    ZeroGearLockIcon(color: ZeroTheme.emberOrange, size: 34)
                        .padding(.leading, 3)

                    VStack(alignment: .leading, spacing: 3.5) {
                        Text("CẤU HÌNH SERVER & KEYCHAIN VAULT")
                            .font(.system(size: 10.6, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                            .minimumScaleFactor(0.74)

                        HStack(spacing: 4) {
                            Circle()
                                .fill(ZeroTheme.red)
                                .frame(width: 4.5, height: 4.5)
                            Text("HOST: \(store.displayServerHost) · HMAC-256")
                                .font(.system(size: 8.1, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }

                        Text("[ SECURE KEYCHAIN VAULT · ENCRYPTED ]")
                            .font(.system(size: 7.6, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.hazardYellow)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(ZeroTheme.amber.opacity(0.10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .stroke(ZeroTheme.goldBorder, lineWidth: 0.75)
                            )
                    }

                    Spacer(minLength: 4)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(ZeroTheme.amber)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
            }
            .background(
                LinearGradient(
                    colors: [ZeroTheme.bgRustDeep, ZeroTheme.bgArmorDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: ZeroTheme.rustBorder,
                    secondary: ZeroTheme.crimsonBorder,
                    cut: cut,
                    lineWidth: 1.3,
                    showInnerBevel: false,
                    showSidePillars: false,
                    showNotchBars: false
                )
            )
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [06] THÔNG BÁO & PUSH REALTIME (Header có sọc cảnh báo đỏ-cam toàn phần)
    private var broadcastPushCard: some View {
        let cut: CGFloat = 9

        return Button {
            store.openModule(id: "updates")
        } label: {
            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "light.beacon.max.fill",
                    title: "[06] THÔNG BÁO & PUSH REALTIME",
                    accent: ZeroTheme.hazardYellow,
                    headerBg: Color(red: 54/255, green: 18/255, blue: 16/255),
                    rightBadge: nil,
                    showHazardTicks: false,
                    hazardFullWidth: true,
                    hazardColor: ZeroTheme.emberOrange,
                    barHeight: 22
                )

                HStack(spacing: 12) {
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 27, weight: .bold))
                        .foregroundColor(ZeroTheme.red)
                        .frame(width: 34)
                        .padding(.leading, 3)

                    VStack(alignment: .leading, spacing: 3.5) {
                        Text("THÔNG BÁO & PHÁT TIN REALTIME (BROADCAST)")
                            .font(.system(size: 10.4, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                            .minimumScaleFactor(0.70)

                        HStack(spacing: 4) {
                            Circle()
                                .fill(ZeroTheme.red)
                                .frame(width: 4.5, height: 4.5)
                            Text("PUSH ENGINE: READY · CLIENT BROADCAST")
                                .font(.system(size: 8.1, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }

                        Text("[ PRIORITY PUSH: SEV-1 BROADCAST ]")
                            .font(.system(size: 7.6, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.neonRed)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(ZeroTheme.red.opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .stroke(ZeroTheme.crimsonBorder, lineWidth: 0.75)
                            )
                    }

                    Spacer(minLength: 4)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(ZeroTheme.neonRed)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
            }
            .background(
                LinearGradient(
                    colors: [ZeroTheme.bgCrimsonDeep, ZeroTheme.bgArmorDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: ZeroTheme.crimsonBorder,
                    secondary: ZeroTheme.rustBorder,
                    cut: cut,
                    lineWidth: 1.3,
                    showInnerBevel: false,
                    showSidePillars: false,
                    showNotchBars: false
                )
            )
        }
        .buttonStyle(ZeroArmorPressStyle())
    }

    // MARK: - [07] HỘP THƯ BẢO MẬT
    private var mailboxCard: some View {
        let cut: CGFloat = 9

        return Button {
            store.openModule(id: "mailbox")
        } label: {
            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "shield.lefthalf.filled",
                    title: "[07] HỘP THƯ BẢO MẬT",
                    accent: ZeroTheme.amber,
                    headerBg: Color(red: 40/255, green: 30/255, blue: 14/255),
                    rightBadge: nil,
                    showHazardTicks: true,
                    hazardColor: ZeroTheme.goldDimBorder,
                    barHeight: 21
                )

                HStack(spacing: 12) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 27, weight: .bold))
                        .foregroundColor(ZeroTheme.amber)
                        .frame(width: 34)
                        .padding(.leading, 3)

                    VStack(alignment: .leading, spacing: 3.5) {
                        Text("HỘP THƯ MÃ HÓA & CẢNH BÁO HỆ THỐNG")
                            .font(.system(size: 10.4, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        HStack(spacing: 4) {
                            Circle()
                                .fill(ZeroTheme.hazardYellow)
                                .frame(width: 4.5, height: 4.5)
                            Text(store.isConfigured
                                ? "ENCRYPTED INBOX · \(store.unreadMailCount ?? 0) CHƯA ĐỌC"
                                : "ENCRYPTED INBOX · STANDBY")
                                .font(.system(size: 8.1, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }

                        Text("[ ZERO TRUST RELAY · SEALED ]")
                            .font(.system(size: 7.6, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.hazardYellow)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(ZeroTheme.amber.opacity(0.10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .stroke(ZeroTheme.goldDimBorder, lineWidth: 0.75)
                            )
                    }

                    Spacer(minLength: 4)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(ZeroTheme.amber)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
            }
            .background(
                LinearGradient(
                    colors: [ZeroTheme.bgOliveDeep, ZeroTheme.bgArmorDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: ZeroTheme.goldDimBorder,
                    secondary: ZeroTheme.goldBorder,
                    cut: cut,
                    lineWidth: 1.25,
                    showInnerBevel: false,
                    showSidePillars: false,
                    showNotchBars: false
                )
            )
        }
        .buttonStyle(ZeroArmorPressStyle())
    }
}

private struct ZeroArmorPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}
