import SwiftUI

/// Card 3 ([01] CORE KILLSWITCH · BẬT/TẮT SERVER — Cinema HUD Edition v1.4.0)
/// Giữ trọn vẹn thiết kế Cinema HUD sắc nét của v1.3.1 và tự đồng bộ viền/ngàm góc/ánh sáng theo Theme khi CORE ONLINE,
/// đồng thời ưu tiên tuyệt đối tông Vàng/Đỏ báo động SEV-1 khi KILLSWITCH ARMED hoặc BLACKOUT.
struct ZeroPowerControlView: View {
    @ObservedObject var store: ZeroAdminStore

    @State private var sliderHintPulse: Bool = false
    @State private var showEditNoticeSheet: Bool = false
    @State private var showClientPreviewSheet: Bool = false

    var body: some View {
        let palette = store.palette
        let theme = store.currentTheme

        VStack(spacing: 0) {
            ZeroHazardStripeBar(
                height: 7,
                speed: store.powerPhase == .lockdown ? 38.0 : (store.powerPhase == .countdown ? 30.0 : 18.0),
                stripeColor: topBarStripeColor(theme: theme)
            )

            // Header bar
            HStack(spacing: 8) {
                Image(systemName: "power")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(headerAccentColor(palette: palette))
                    .shadow(color: headerAccentColor(palette: palette).opacity(0.85), radius: 6)

                VStack(alignment: .leading, spacing: 1) {
                    Text("[01] CORE KILLSWITCH")
                        .font(.system(size: 11.8, weight: .heavy, design: .monospaced))
                        .tracking(0.6)
                        .foregroundColor(ZeroTheme.textWhite)
                    Text("BẬT/TẮT SERVER · SEV-1 · \(theme.label)")
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.primaryAccent.opacity(0.82))
                }

                Spacer()

                Button {
                    store.returnToMenu()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("Menu")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.textSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(ZeroTheme.bgRow)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(palette.primaryAccent.opacity(0.38), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)

            Rectangle()
                .fill(palette.primaryAccent.opacity(0.24))
                .frame(height: 1)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    reactorStatusBox(palette: palette, theme: theme)

                    tacticalActionBox

                    ZeroInterlockSlider(
                        phase: store.powerPhase,
                        gracePreset: store.selectedGracePreset,
                        highlight: sliderHintPulse
                    ) {
                        handleSliderCompleted()
                    }

                    gracePeriodSection(palette: palette)

                    vipNoticeSection(palette: palette)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
            }

            ZeroHazardStripeBar(
                height: 7,
                speed: store.powerPhase == .lockdown ? 38.0 : (store.powerPhase == .countdown ? 30.0 : 18.0),
                stripeColor: topBarStripeColor(theme: theme)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(palette.cardTintBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.cardBorder, lineWidth: 1.15)
                ZeroHUDCornerBrackets(
                    color: palette.bracketColor.opacity(0.85),
                    secondaryColor: palette.secondaryBracketColor.opacity(0.85),
                    length: 8,
                    lineWidth: theme == .tactical ? 1.8 : 1.25,
                    inset: 4
                )
            }
        )
        .sheet(isPresented: $showEditNoticeSheet) {
            ZeroEditNoticeSheet(store: store, template: store.selectedNoticeTemplate)
        }
        .sheet(isPresented: $showClientPreviewSheet) {
            ZeroClientMaintenancePreviewSheet(store: store)
        }
    }

    private func topBarStripeColor(theme: ZeroHUDTheme) -> Color {
        if store.powerPhase == .lockdown { return ZeroTheme.red }
        if store.powerPhase == .countdown { return ZeroTheme.hazardYellow }
        switch theme {
        case .classic:  return ZeroTheme.hazardYellow
        case .tactical: return ZeroTheme.hazardYellow
        case .quantum:  return ZeroTheme.quantumCyan.opacity(0.85)
        }
    }

    private func headerAccentColor(palette: ZeroHUDPalette) -> Color {
        switch store.powerPhase {
        case .online:    return palette.primaryAccent
        case .countdown: return ZeroTheme.hazardYellow
        case .lockdown:  return ZeroTheme.red
        }
    }

    // MARK: - 1. Khung HUD Lõi Phản Ứng (Viền Đôi Neon + Kính Vân Chéo + Vòng Sóng + Phóng Xạ + ECG)
    private func reactorStatusBox(palette: ZeroHUDPalette, theme: ZeroHUDTheme) -> some View {
        let phase = store.powerPhase
        let accent: Color = {
            switch phase {
            case .online:
                switch theme {
                case .classic:  return ZeroTheme.green
                case .tactical: return ZeroTheme.hazardYellow
                case .quantum:  return ZeroTheme.quantumCyan
                }
            case .countdown: return ZeroTheme.amber
            case .lockdown:  return ZeroTheme.red
            }
        }()
        let barAccent: Color = {
            switch phase {
            case .online:
                switch theme {
                case .classic:  return ZeroTheme.neonGreen
                case .tactical: return ZeroTheme.red
                case .quantum:  return ZeroTheme.quantumPurple
                }
            case .countdown: return ZeroTheme.hazardYellow
            case .lockdown:  return ZeroTheme.neonRed
            }
        }()
        let titleText: String = {
            switch phase {
            case .online:    return "REACTOR CORE ONLINE"
            case .countdown: return "LOCKDOWN IN \(ZeroClockFormat.mmss(store.graceRemainingSeconds))"
            case .lockdown:  return "SYSTEM BLACKOUT"
            }
        }()
        let subText: String = {
            switch phase {
            case .online:
                return "ALL NODES ACTIVE · GATEWAY OPEN"
            case .countdown:
                return "KILLSWITCH ARMED · CLIENT PURGE PENDING"
            case .lockdown:
                let rem = store.selectedMaintenanceDuration == .indefinite
                    ? "MANUAL OVERRIDE"
                    : "T-MINUS \(ZeroClockFormat.hhmmss(store.maintenanceRemainingSeconds))"
                return "SEV-1 SEALED · \(rem)"
            }
        }()
        let microLeft: String = {
            switch phase {
            case .online:    return "PWR: 100% NOMINAL"
            case .countdown: return "GRACE: ARMED"
            case .lockdown:  return "PWR: 0% SEVERED"
            }
        }()
        let microRight: String = {
            switch phase {
            case .online:    return "ACCESS: OPEN"
            case .countdown: return "SYNC: BROADCAST"
            case .lockdown:  return "CLIENTS: SEALED"
            }
        }()

        return TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let pulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * (phase == .online ? 2.8 : 5.5))

            ZStack {
                ZeroCinemaHUDGlassLayer(
                    accent: accent,
                    secondaryAccent: barAccent,
                    waveOriginX: 0.16,
                    isFastPulse: phase != .online
                )

                if phase == .online && theme == .quantum {
                    ZeroQuantumCircuitOverlay(
                        primaryColor: ZeroTheme.quantumCyan,
                        secondaryColor: ZeroTheme.quantumPurple,
                        opacity: 0.24
                    )
                }

                VStack(spacing: 5) {
                    HStack {
                        Text(microLeft)
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .foregroundColor(barAccent.opacity(0.86))
                        Spacer()
                        Text(microRight)
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .foregroundColor(barAccent.opacity(0.86))
                    }
                    .padding(.horizontal, 18)

                    HStack(spacing: 10) {
                        ZeroRadiationEmblemView(
                            phase: phase,
                            size: 46,
                            onlineTheme: theme
                        )

                        VStack(alignment: .leading, spacing: 3) {
                            Text(titleText)
                                .font(.system(size: 12.5, weight: .heavy, design: .monospaced))
                                .foregroundColor(phase == .online ? accent : barAccent)
                                .shadow(color: accent.opacity(0.75), radius: 5)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                                .monospacedDigit()

                            Text(subText)
                                .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textPrimary.opacity(0.88))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .monospacedDigit()
                        }

                        Spacer(minLength: 4)

                        ZeroECGWaveformView(
                            phase: phase,
                            width: 60,
                            height: 40,
                            onlineTheme: theme
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 4)
                }
                .padding(.vertical, 10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                ZeroDoubleNeonBezelOverlay(
                    accent: accent,
                    barAccent: barAccent,
                    pulse: pulse,
                    cornerRadius: 13,
                    bracketWidth: theme.cornerBracketWidth,
                    showPlasmaBars: true
                )
            )
            .shadow(color: accent.opacity(0.22 + 0.18 * pulse), radius: 11)
            .shadow(color: accent.opacity(0.32), radius: 3)
        }
    }

    // MARK: - 2. Nút Hành Động Chiến Thuật Đơn (Giữ nguyên nguyên bản Cinema HUD cảnh báo tối cao)
    private var tacticalActionBox: some View {
        let phase = store.powerPhase
        let isReopen = (phase == .lockdown)
        let isCountdown = (phase == .countdown)

        let accent: Color = isReopen ? ZeroTheme.green : (isCountdown ? ZeroTheme.amber : ZeroTheme.red)
        let barAccent: Color = isReopen ? ZeroTheme.neonGreen : (isCountdown ? ZeroTheme.hazardYellow : ZeroTheme.amber)

        let mainTitle: String = {
            switch phase {
            case .online:
                return store.selectedGracePreset == .immediate
                    ? "ENGAGE SEV-1 BLACKOUT"
                    : "INITIATE LOCKDOWN SEQUENCE"
            case .countdown:
                return "ABORT SHUTDOWN SEQUENCE"
            case .lockdown:
                return "RESTORE REACTOR CORE"
            }
        }()

        let line1: String = {
            switch phase {
            case .online:
                return store.selectedGracePreset == .immediate
                    ? "[ INSTANT PURGE · SEVER ALL CLIENT ACCESS ]"
                    : "[ T-MINUS \(store.selectedGracePreset.label.uppercased()) · CLIENT ACCESS WILL BE SEALED ]"
            case .countdown:
                return "[ KILLSWITCH LIVE · \(ZeroClockFormat.mmss(store.graceRemainingSeconds)) TO TOTAL LOCKOUT ]"
            case .lockdown:
                return "[ ALL CLIENT APPS SEALED · HTTP 503 LOCKED ]"
            }
        }()

        let line2: String = {
            switch phase {
            case .online:    return "[ PROTOCOL: OMEGA KILLSWITCH · ARMED ]"
            case .countdown: return "[ TAP TO ABORT · SLIDE BELOW TO FORCE NOW ]"
            case .lockdown:  return "[ OVERRIDE PROTOCOL: REIGNITE CORE · READY ]"
            }
        }()

        let iconName: String = {
            switch phase {
            case .online:    return "exclamationmark.triangle.fill"
            case .countdown: return "xmark.shield.fill"
            case .lockdown:  return "bolt.shield.fill"
            }
        }()

        return Button {
            handleActionBoxTap()
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                let pulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * (isReopen ? 3.4 : 5.4))

                ZStack {
                    ZeroCinemaHUDGlassLayer(
                        accent: accent,
                        secondaryAccent: barAccent,
                        waveOriginX: 0.87,
                        isFastPulse: !isReopen
                    )

                    HStack {
                        ZeroEnergyArcFlank(accent: barAccent, pulse: pulse)
                            .padding(.leading, 8)
                        Spacer()
                    }

                    HStack(spacing: 6) {
                        VStack(alignment: .center, spacing: 4.5) {
                            HStack(spacing: 6) {
                                Image(systemName: iconName)
                                    .font(.system(size: 12.5, weight: .heavy))
                                    .foregroundColor(isReopen ? ZeroTheme.neonGreen : accent)
                                    .shadow(color: accent.opacity(0.9), radius: 4)

                                Text(mainTitle)
                                    .font(.system(size: 12, weight: .heavy, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textWhite)
                                    .shadow(color: accent.opacity(0.6), radius: 4)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }

                            Text(line1)
                                .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                                .foregroundColor(isReopen ? ZeroTheme.neonGreen : ZeroTheme.neonRed)
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)
                                .monospacedDigit()

                            Text(line2)
                                .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textSecondary.opacity(0.85))
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.leading, 22)

                        ZeroSirenBeaconView(
                            accent: accent,
                            isAlertMode: !isReopen,
                            size: 46
                        )
                        .padding(.trailing, 10)
                    }
                    .padding(.vertical, 14)
                }
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay(
                    ZeroDoubleNeonBezelOverlay(
                        accent: accent,
                        barAccent: barAccent,
                        pulse: pulse,
                        cornerRadius: 13,
                        bracketWidth: store.currentTheme.cornerBracketWidth,
                        showPlasmaBars: true
                    )
                )
                .shadow(color: accent.opacity(0.28 + 0.22 * pulse), radius: 12)
                .shadow(color: accent.opacity(0.35), radius: 3)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - 3. Đặt Thời Gian Đếm Ngược Trước Khi Khóa (Grace Period)
    private func gracePeriodSection(palette: ZeroHUDPalette) -> some View {
        let displaySeconds: Int = {
            switch store.powerPhase {
            case .online:    return store.selectedGracePreset.rawValue
            case .countdown: return store.graceRemainingSeconds
            case .lockdown:  return store.maintenanceRemainingSeconds
            }
        }()
        let parts = ZeroClockFormat.spacedHHMMSS(displaySeconds)
        let clockCaption: String = {
            switch store.powerPhase {
            case .online:    return "T-MINUS BEFORE CLIENT LOCKOUT"
            case .countdown: return "TERMINATING ALL CLIENT ACCESS IN"
            case .lockdown:
                return store.selectedMaintenanceDuration == .indefinite
                    ? "INDEFINITE BLACKOUT · MANUAL OVERRIDE"
                    : "BLACKOUT DURATION REMAINING"
            }
        }()
        let clockColor: Color = {
            switch store.powerPhase {
            case .online:    return ZeroTheme.hazardYellow
            case .countdown: return ZeroTheme.amber
            case .lockdown:  return ZeroTheme.neonRed
            }
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "timer")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(ZeroTheme.hazardYellow)
                Text("SHUTDOWN TIMER (GRACE PERIOD)")
                    .font(.system(size: 10.2, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundColor(ZeroTheme.hazardYellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            HStack(spacing: 5) {
                ForEach(ZeroGracePreset.allCases) { preset in
                    let isSelected = store.selectedGracePreset == preset
                    Button {
                        store.selectGracePreset(preset)
                    } label: {
                        HStack(spacing: 2) {
                            Text(preset.label)
                                .font(.system(size: 10.2, weight: isSelected ? .heavy : .medium, design: .monospaced))
                            if preset.isRecommended && isSelected {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 7.5))
                            }
                        }
                        .foregroundColor(isSelected ? ZeroTheme.hazardYellow : ZeroTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 3)
                        .background(isSelected ? ZeroTheme.badgeAmberBg : ZeroTheme.bgRow)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(isSelected ? ZeroTheme.hazardYellow : ZeroTheme.borderRow, lineWidth: isSelected ? 1.2 : 1)
                        )
                        .shadow(color: isSelected ? ZeroTheme.hazardYellow.opacity(0.28) : .clear, radius: 5)
                    }
                    .buttonStyle(.plain)
                    .disabled(store.powerPhase != .online)
                    .opacity(store.powerPhase == .online ? 1.0 : 0.52)
                }
            }

            HStack(spacing: 10) {
                VStack(spacing: 3) {
                    if store.powerPhase == .lockdown && store.selectedMaintenanceDuration == .indefinite {
                        Text("[  ∞  :  ∞  ]")
                            .font(.system(size: 17, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.neonRed)
                    } else {
                        Text("[ \(parts.h) : \(parts.m) : \(parts.s) ]")
                            .font(.system(size: 16.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(clockColor)
                            .shadow(color: clockColor.opacity(0.45), radius: 5)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    Text(clockCaption)
                        .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .padding(.horizontal, 6)
                .background(ZeroTheme.bgRow)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            store.powerPhase == .online ? palette.primaryAccent.opacity(0.35) : clockColor.opacity(0.75),
                            lineWidth: 1.1
                        )
                )

                VStack(alignment: .trailing, spacing: 6) {
                    Button {
                        store.cycleMaintenanceDuration()
                    } label: {
                        HStack(spacing: 4) {
                            Text("ETA:")
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textMuted)
                            Text(store.selectedMaintenanceDuration.shortLabel)
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(palette.primaryAccent)
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 9))
                                .foregroundColor(palette.primaryAccent.opacity(0.85))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5.5)
                        .background(ZeroTheme.bgRow)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(palette.primaryAccent.opacity(0.4), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 6) {
                        Text("Auto-Open")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                        Toggle("", isOn: $store.autoReopenOnFinish)
                            .labelsHidden()
                            .tint(ZeroTheme.green)
                            .scaleEffect(0.78)
                            .frame(width: 40, height: 22)
                    }
                }
            }
        }
    }

    // MARK: - 4. Chọn Mẫu Khung Thông Báo Bảo Trì VIP (3 Kiểu Khung HUD)
    private func vipNoticeSection(palette: ZeroHUDPalette) -> some View {
        let tpl = store.selectedNoticeTemplate
        let countdownText = store.powerPhase == .countdown
            ? ZeroClockFormat.mmss(store.graceRemainingSeconds)
            : (store.selectedGracePreset == .immediate ? "INSTANT" : ZeroClockFormat.mmss(store.selectedGracePreset.rawValue))

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(tpl.accentColor)
                    Text("CLIENT LOCKOUT BROADCAST")
                        .font(.system(size: 10.2, weight: .bold, design: .monospaced))
                        .tracking(0.4)
                        .foregroundColor(tpl.accentColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }

                Spacer()

                Button {
                    ZeroHaptics.light()
                    showClientPreviewSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "eye.fill")
                            .font(.system(size: 9.5))
                        Text("Preview")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(palette.primaryAccent)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 4.5)
                    .background(palette.primaryAccent.opacity(0.14))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(palette.primaryAccent.opacity(0.75), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 5) {
                ForEach(ZeroNoticeTemplate.allCases) { item in
                    let isSelected = store.selectedNoticeTemplate == item
                    Button {
                        store.selectNoticeTemplate(item)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: item.tabIcon)
                                .font(.system(size: 9.5, weight: .bold))
                            Text(item.tabTitle)
                                .font(.system(size: 9.5, weight: isSelected ? .heavy : .medium, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .foregroundColor(isSelected ? item.accentColor : ZeroTheme.textMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7.5)
                        .padding(.horizontal, 4)
                        .background(isSelected ? item.bgTint : ZeroTheme.bgRow)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(isSelected ? item.accentColor : ZeroTheme.borderRow, lineWidth: isSelected ? 1.2 : 1)
                        )
                        .shadow(color: isSelected ? item.accentColor.opacity(0.24) : .clear, radius: 5)
                    }
                    .buttonStyle(.plain)
                }
            }

            ZStack {
                ZeroCinemaHUDGlassLayer(
                    accent: tpl.accentColor,
                    secondaryAccent: tpl.accentColor,
                    waveOriginX: 0.12,
                    isFastPulse: tpl == .sevEmergency
                )

                if tpl == .sevEmergency {
                    VStack {
                        ZeroHazardStripeBar(height: 4, speed: 18, isAnimated: true)
                        Spacer()
                        ZeroHazardStripeBar(height: 4, speed: 18, isAnimated: true)
                    }
                }

                ZeroHUDCornerBrackets(color: tpl.accentColor, length: 9, lineWidth: 1.6, inset: 5)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 6) {
                        Image(systemName: tpl == .sevEmergency ? "exclamationmark.octagon.fill" : (tpl == .vipGold ? "bell.badge.fill" : "bolt.horizontal.circle.fill"))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(tpl.accentColor)

                        Text(
                            store.powerPhase == .lockdown
                                ? "ACCESS SEALED · SEV-1 BLACKOUT"
                                : "WARNING · CLIENT LOCKOUT IN \(countdownText)"
                        )
                        .font(.system(size: 10.2, weight: .heavy, design: .monospaced))
                        .foregroundColor(tpl.accentColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .monospacedDigit()

                        Spacer(minLength: 4)

                        Button {
                            ZeroHaptics.light()
                            showEditNoticeSheet = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(ZeroTheme.textWhite)
                                .padding(5.5)
                                .background(ZeroTheme.bgOuter.opacity(0.75))
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .strokeBorder(tpl.accentColor.opacity(0.45), lineWidth: 0.8)
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    Text("\(store.currentNoticeHeadline) · ETA: \(store.selectedMaintenanceDuration.fullLabel)")
                        .font(.system(size: 9.3, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(store.currentNoticeBody)
                        .font(.system(size: 9.8, weight: .regular, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 5) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 9))
                            .foregroundColor(tpl.accentColor)
                        Text("LIVE PUSH · \(tpl.badgeCode) · CLIENT TERMINALS LOCKED")
                            .font(.system(size: 8.3, weight: .bold, design: .monospaced))
                            .foregroundColor(tpl.accentColor.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.70)
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, tpl == .sevEmergency ? 14 : 12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(tpl.borderColor, lineWidth: 1.2)
            )
            .shadow(color: tpl.accentColor.opacity(0.22), radius: 8)
        }
    }

    // MARK: - Actions
    private func handleActionBoxTap() {
        switch store.powerPhase {
        case .countdown:
            store.cancelGraceCountdown()
        case .online, .lockdown:
            ZeroHaptics.warning()
            withAnimation(.easeInOut(duration: 0.25)) {
                sliderHintPulse = true
            }
            Task {
                try? await Task.sleep(nanoseconds: 700_000_000)
                withAnimation(.easeOut(duration: 0.25)) {
                    sliderHintPulse = false
                }
            }
            store.showToast(
                store.powerPhase == .lockdown
                    ? "SLIDE INTERLOCK BELOW TO RESTORE CORE"
                    : "SLIDE SAFETY INTERLOCK BELOW TO CONFIRM"
            )
        }
    }

    private func handleSliderCompleted() {
        switch store.powerPhase {
        case .online:
            store.triggerShutdownFromSlider()
        case .countdown:
            store.engageLockdownImmediately()
        case .lockdown:
            store.reopenServerFromLockdown(autoTriggered: false)
        }
    }
}

// MARK: - Thanh Trượt An Toàn Interlock Slider
private struct ZeroInterlockSlider: View {
    let phase: ZeroPowerPhase
    let gracePreset: ZeroGracePreset
    let highlight: Bool
    let onComplete: () -> Void

    @State private var dragX: CGFloat = 0
    @State private var didTrigger: Bool = false

    private let thumbWidth: CGFloat = 60
    private let trackHeight: CGFloat = 44

    private var promptText: String {
        switch phase {
        case .online:
            if gracePreset == .immediate {
                return ">>> SLIDE TO ENGAGE BLACKOUT SEV-1"
            }
            return ">>> SLIDE TO ARM COUNTDOWN \(ZeroClockFormat.mmss(gracePreset.rawValue))"
        case .countdown:
            return ">>> SLIDE TO FORCE IMMEDIATE LOCKOUT"
        case .lockdown:
            return ">>> SLIDE TO OVERRIDE & RESTORE CORE"
        }
    }

    private var accentColor: Color {
        switch phase {
        case .online:    return ZeroTheme.hazardYellow
        case .countdown: return ZeroTheme.red
        case .lockdown:  return ZeroTheme.green
        }
    }

    var body: some View {
        GeometryReader { geo in
            let maxSlide = max(1, geo.size.width - thumbWidth - 8)
            let progress = min(1, max(0, dragX / maxSlide))

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(ZeroTheme.bgRow)

                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(accentColor.opacity(0.18 + 0.20 * Double(progress)))
                    .frame(width: min(geo.size.width, dragX + thumbWidth + 4))

                HStack {
                    Spacer().frame(width: thumbWidth + 10)
                    Text(promptText)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(
                            highlight
                                ? accentColor
                                : ZeroTheme.textSecondary.opacity(max(0.15, 1.0 - Double(progress) * 1.3))
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                    Spacer(minLength: 8)
                }

                ZStack {
                    ZeroHazardStripeBar(
                        height: trackHeight - 8,
                        speed: 0,
                        stripeColor: accentColor.opacity(0.42),
                        trackColor: Color(red: 22/255, green: 24/255, blue: 30/255),
                        isAnimated: false
                    )
                    .frame(width: thumbWidth, height: trackHeight - 8)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(accentColor, lineWidth: 1.2)
                    )

                    Image(systemName: phase == .lockdown ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(accentColor)
                        .shadow(color: accentColor.opacity(0.75), radius: 4)
                }
                .offset(x: 4 + dragX)
                .gesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            let clamped = min(maxSlide, max(0, value.translation.width))
                            dragX = clamped
                        }
                        .onEnded { _ in
                            if dragX >= maxSlide * 0.74 && !didTrigger {
                                didTrigger = true
                                ZeroHaptics.heavy()
                                onComplete()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    dragX = 0
                                }
                                Task {
                                    try? await Task.sleep(nanoseconds: 250_000_000)
                                    didTrigger = false
                                }
                            } else {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                    dragX = 0
                                }
                            }
                        }
                )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(
                        highlight ? accentColor : ZeroTheme.borderCard,
                        lineWidth: highlight ? 1.5 : 1.0
                    )
            )
            .shadow(color: highlight ? accentColor.opacity(0.42) : .clear, radius: 9)
        }
        .frame(height: trackHeight)
    }
}

// MARK: - Sheet Chỉnh Sửa Nội Dung Thông Báo Bảo Trì
private struct ZeroEditNoticeSheet: View {
    @ObservedObject var store: ZeroAdminStore
    let template: ZeroNoticeTemplate
    @Environment(\.dismiss) private var dismiss

    @State private var headline: String
    @State private var bodyText: String

    init(store: ZeroAdminStore, template: ZeroNoticeTemplate) {
        self.store = store
        self.template = template
        let savedHead = store.customNoticeHeadlines[template] ?? template.defaultHeadline
        let savedBody = store.customNoticeBodies[template] ?? template.defaultBody
        _headline = State(initialValue: savedHead)
        _bodyText = State(initialValue: savedBody)
    }

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EDIT BROADCAST PAYLOAD")
                            .font(.system(size: 13, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                        Text(template.tabTitle)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(template.accentColor)
                    }
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Text("Đóng")
                            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(ZeroTheme.bgRow)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Tiêu đề thông báo (Header)")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                    TextField("Nhập tiêu đề...", text: $headline)
                        .font(.system(size: 12.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .padding(11)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(template.accentColor.opacity(0.45), lineWidth: 1)
                        )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Nội dung hiển thị trên App khách")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                    TextEditor(text: $bodyText)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .scrollContentBackground(.hidden)
                        .frame(height: 130)
                        .padding(8)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(template.accentColor.opacity(0.45), lineWidth: 1)
                        )
                }

                HStack(spacing: 10) {
                    Button {
                        store.resetCustomNotice(for: template)
                        headline = template.defaultHeadline
                        bodyText = template.defaultBody
                    } label: {
                        Text("Mặc định")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(ZeroTheme.bgRow)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.saveCustomNotice(for: template, headline: headline, body: bodyText)
                        dismiss()
                    } label: {
                        Text("Lưu Broadcast")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(template.accentColor)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(template.bgTint)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(template.borderColor, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
            .padding(16)
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Sheet Xem Trước Màn Hình Khóa Bảo Trì Trên App Khách (Cinema Lockdown Screen)
private struct ZeroClientMaintenancePreviewSheet: View {
    @ObservedObject var store: ZeroAdminStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let tpl = store.selectedNoticeTemplate
        let accent = tpl.accentColor
        let previewClock: String = {
            if store.powerPhase == .countdown {
                return ZeroClockFormat.hhmmss(store.graceRemainingSeconds)
            }
            if store.selectedMaintenanceDuration == .indefinite {
                return "INDEFINITE"
            }
            return ZeroClockFormat.hhmmss(
                store.powerPhase == .lockdown
                    ? store.maintenanceRemainingSeconds
                    : store.selectedMaintenanceDuration.rawValue
            )
        }()

        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()

            VStack(spacing: 0) {
                ZeroHazardStripeBar(height: 8, speed: 34)

                HStack {
                    Text("CLIENT LOCKOUT PREVIEW · 503")
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Text("Đóng")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(ZeroTheme.bgRow)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                Spacer()

                TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                    let pulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 4.5)

                    ZStack {
                        ZeroCinemaHUDGlassLayer(
                            accent: accent,
                            secondaryAccent: accent,
                            waveOriginX: 0.5,
                            isFastPulse: true
                        )

                        VStack(spacing: 15) {
                            ZeroRadiationEmblemView(
                                phase: tpl == .sevEmergency ? .lockdown : (tpl == .vipGold ? .countdown : .online),
                                size: 76,
                                onlineTheme: store.currentTheme
                            )

                            Text("ACCESS DENIED // \(tpl.badgeCode)")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .tracking(1.3)
                                .foregroundColor(accent)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(tpl.bgTint)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .strokeBorder(accent, lineWidth: 1.1)
                                )

                            Text(store.currentNoticeHeadline)
                                .font(.system(size: 14.5, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .multilineTextAlignment(.center)

                            Text(store.currentNoticeBody)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundColor(ZeroTheme.textPrimary.opacity(0.9))
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)

                            VStack(spacing: 4) {
                                Text(store.powerPhase == .countdown ? "LOCKOUT INITIATES IN" : "ESTIMATED RESTORE TIME")
                                    .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textMuted)
                                Text(previewClock)
                                    .font(.system(size: 24, weight: .heavy, design: .monospaced))
                                    .foregroundColor(accent)
                                    .shadow(color: accent.opacity(0.65), radius: 6)
                                    .monospacedDigit()
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(accent.opacity(0.65), lineWidth: 1.1)
                            )

                            HStack(spacing: 6) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 11))
                                    .foregroundColor(accent)
                                Text("TERMINAL SEALED · ADMIN OVERRIDE ONLY")
                                    .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textSecondary)
                            }
                        }
                        .padding(20)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        ZeroDoubleNeonBezelOverlay(
                            accent: accent,
                            barAccent: accent,
                            pulse: pulse,
                            cornerRadius: 16,
                            bracketWidth: store.currentTheme.cornerBracketWidth,
                            showPlasmaBars: true
                        )
                    )
                    .shadow(color: accent.opacity(0.28 + 0.22 * pulse), radius: 14)
                    .padding(.horizontal, 18)
                }

                Spacer()

                ZeroHazardStripeBar(height: 8, speed: 34)
            }
        }
        .preferredColorScheme(.dark)
    }
}
