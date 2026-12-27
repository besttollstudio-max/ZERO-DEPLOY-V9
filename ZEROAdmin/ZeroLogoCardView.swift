import SwiftUI

/// Card 1: Logo LED ma trận chấm tròn ZERO (35×7) + Multi-Theme HUD Engine
/// - CLASSIC: LED vàng-bạc ấm kèm tâm ngắm 2 bên, ngàm góc Emerald-Vàng.
/// - TACTICAL: LED vàng Hazard rực kèm vòng quét radar xoay bên phải, ngàm góc dày.
/// - QUANTUM: LED chuyển sắc Cyan-Tím + họa tiết đường mạch PCB + vòng ngắm lượng tử xoay.
/// - KILLSWITCH ARMED / SEV-1 BLACKOUT: Quy tắc ưu tiên an toàn ép toàn bộ sang Vàng/Đỏ báo động.
struct ZeroLogoCardView: View {
    @ObservedObject var store: ZeroAdminStore

    private static let rawRows: [String] = [
        "#######..#######..######....######.",
        ".....##..##.......##...##..##....##",
        "....##...##.......##...##..##....##",
        "...##....######...######...##....##",
        "..##.....##.......##..##...##....##",
        ".##......##.......##...##..##....##",
        "#######..#######..##...##...######."
    ]

    private static let colsCount: Int = 35
    private static let rowsCount: Int = 7

    private static let activeDots: [(col: Int, row: Int)] = {
        var dots: [(Int, Int)] = []
        dots.reserveCapacity(140)
        for (r, line) in rawRows.enumerated() {
            for (c, ch) in line.enumerated() where ch == "#" {
                dots.append((c, r))
            }
        }
        return dots
    }()

    @State private var sweepEpoch: TimeInterval = Date.timeIntervalSinceReferenceDate

    var body: some View {
        let phase = store.powerPhase
        let theme = store.currentTheme
        let palette = store.palette

        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let elapsed = max(0.0, timeline.date.timeIntervalSinceReferenceDate - sweepEpoch)
            let alarmPulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 5.6)

            ZStack {
                cardBackground(phase: phase, theme: theme)

                if phase == .online && theme == .quantum {
                    ZeroQuantumCircuitOverlay(
                        primaryColor: ZeroTheme.quantumCyan,
                        secondaryColor: ZeroTheme.quantumPurple,
                        opacity: 0.28
                    )
                }

                VStack(spacing: 0) {
                    // Khu hiển thị LED ma trận ZERO + phụ kiện HUD theo theme
                    logoStage(elapsed: elapsed, phase: phase, theme: theme, palette: palette)
                        .padding(.horizontal, 14)
                        .padding(.top, 12)
                        .padding(.bottom, 8)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            ZeroHaptics.soft()
                            sweepEpoch = Date.timeIntervalSinceReferenceDate
                        }

                    Rectangle()
                        .fill(dividerColor(phase: phase, palette: palette, pulse: alarmPulse))
                        .frame(height: 1)
                        .padding(.horizontal, 14)

                    // Dòng chữ định danh
                    HStack(spacing: 6) {
                        Text("ZERO")
                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                        Text("ADMIN")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(adminWordColor(phase: phase, theme: theme))
                        Text("·")
                            .font(.system(size: 11, weight: .regular, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                        Text(subtitleText(phase: phase, theme: theme))
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .tracking(0.6)
                            .foregroundColor(subtitleColor(phase: phase, theme: theme, pulse: alarmPulse))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    .padding(.top, 7)
                    .padding(.bottom, 6)

                    // Thanh chuyển nhanh 3 giao diện động: [ CLASSIC ] · [ TACTICAL ] · [ QUANTUM ]
                    themeSwitcherStrip(phase: phase, activeTheme: theme, palette: palette)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 9)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(cardBorderColor(phase: phase, palette: palette, pulse: alarmPulse), lineWidth: phase == .online ? 1.15 : 1.45)

                    ZeroHUDCornerBrackets(
                        color: palette.bracketColor,
                        secondaryColor: palette.secondaryBracketColor,
                        length: phase == .online ? theme.cornerBracketLength : 12,
                        lineWidth: phase == .online ? theme.cornerBracketWidth : 2.0,
                        inset: 5
                    )
                }
            )
            .shadow(
                color: cardShadowColor(phase: phase, palette: palette, pulse: alarmPulse),
                radius: phase == .online ? 8 : 13
            )
        }
    }

    @ViewBuilder
    private func logoStage(elapsed: TimeInterval, phase: ZeroPowerPhase, theme: ZeroHUDTheme, palette: ZeroHUDPalette) -> some View {
        if phase == .online && theme == .tactical {
            HStack(spacing: 10) {
                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    drawLEDLogo(in: &context, size: size, elapsed: elapsed, phase: phase, theme: theme)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(CGFloat(Self.colsCount) / CGFloat(Self.rowsCount), contentMode: .fit)

                ZeroTacticalRadarView(
                    accent: ZeroTheme.hazardYellow,
                    secondary: ZeroTheme.red,
                    size: 52,
                    speed: 74.0,
                    showTicks: true
                )
            }
            .padding(.horizontal, 4)
        } else if phase == .online && theme == .quantum {
            HStack(spacing: 10) {
                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    drawLEDLogo(in: &context, size: size, elapsed: elapsed, phase: phase, theme: theme)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(CGFloat(Self.colsCount) / CGFloat(Self.rowsCount), contentMode: .fit)

                ZeroQuantumReticleView(
                    primary: ZeroTheme.quantumCyan,
                    secondary: ZeroTheme.quantumPurple,
                    size: 46
                )
            }
            .padding(.horizontal, 4)
        } else {
            HStack(spacing: 6) {
                if phase == .online {
                    ZeroCrosshairMiniView(color: ZeroTheme.hazardYellow.opacity(0.85), size: 17)
                }

                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    drawLEDLogo(in: &context, size: size, elapsed: elapsed, phase: phase, theme: theme)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(CGFloat(Self.colsCount) / CGFloat(Self.rowsCount), contentMode: .fit)
                .padding(.horizontal, phase == .online ? 2 : 8)

                if phase == .online {
                    ZeroCrosshairMiniView(color: ZeroTheme.hazardYellow.opacity(0.85), size: 17)
                }
            }
        }
    }

    private func themeSwitcherStrip(phase: ZeroPowerPhase, activeTheme: ZeroHUDTheme, palette: ZeroHUDPalette) -> some View {
        HStack(spacing: 5) {
            ForEach(Array(ZeroHUDTheme.allCases.enumerated()), id: \.element.id) { idx, item in
                let isSelected = activeTheme == item
                let pillAccent: Color = {
                    if phase == .lockdown { return ZeroTheme.red }
                    if phase == .countdown { return ZeroTheme.hazardYellow }
                    switch item {
                    case .classic:  return ZeroTheme.green
                    case .tactical: return ZeroTheme.hazardYellow
                    case .quantum:  return ZeroTheme.quantumCyan
                    }
                }()
                let pillBg: Color = {
                    if !isSelected { return ZeroTheme.bgRow.opacity(0.75) }
                    if phase == .lockdown { return ZeroTheme.badgeRedBg }
                    if phase == .countdown { return ZeroTheme.badgeAmberBg }
                    switch item {
                    case .classic:  return ZeroTheme.badgeGreenBg
                    case .tactical: return ZeroTheme.badgeAmberBg
                    case .quantum:  return ZeroTheme.badgeQuantumBg
                    }
                }()

                Button {
                    store.selectTheme(item)
                } label: {
                    Text("[ \(item.label) ]")
                        .font(.system(size: 9.2, weight: isSelected ? .heavy : .medium, design: .monospaced))
                        .foregroundColor(isSelected ? pillAccent : ZeroTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(pillBg)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(
                                    isSelected ? pillAccent.opacity(0.88) : ZeroTheme.borderRow.opacity(0.8),
                                    lineWidth: isSelected ? 1.15 : 0.8
                                )
                        )
                        .shadow(color: isSelected ? pillAccent.opacity(0.30) : .clear, radius: 4)
                }
                .buttonStyle(.plain)

                if idx < ZeroHUDTheme.allCases.count - 1 {
                    Text("·")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted.opacity(0.7))
                }
            }
        }
    }

    private func adminWordColor(phase: ZeroPowerPhase, theme: ZeroHUDTheme) -> Color {
        switch phase {
        case .lockdown:  return ZeroTheme.red
        case .countdown: return ZeroTheme.hazardYellow
        case .online:
            switch theme {
            case .classic:  return ZeroTheme.cyan
            case .tactical: return ZeroTheme.red
            case .quantum:  return ZeroTheme.quantumCyan
            }
        }
    }

    private func subtitleText(phase: ZeroPowerPhase, theme: ZeroHUDTheme) -> String {
        switch phase {
        case .online:    return theme.hubSubtitle
        case .countdown: return "KILLSWITCH ARMED"
        case .lockdown:  return "BLACKOUT PROTOCOL"
        }
    }

    private func subtitleColor(phase: ZeroPowerPhase, theme: ZeroHUDTheme, pulse: Double) -> Color {
        switch phase {
        case .lockdown:  return ZeroTheme.neonRed.opacity(0.75 + 0.25 * pulse)
        case .countdown: return ZeroTheme.hazardYellow.opacity(0.75 + 0.25 * pulse)
        case .online:
            switch theme {
            case .classic:  return ZeroTheme.hazardYellow.opacity(0.92)
            case .tactical: return ZeroTheme.hazardYellow
            case .quantum:  return ZeroTheme.quantumLilac
            }
        }
    }

    @ViewBuilder
    private func cardBackground(phase: ZeroPowerPhase, theme: ZeroHUDTheme) -> some View {
        switch phase {
        case .lockdown:
            RadialGradient(
                gradient: Gradient(colors: [
                    Color(red: 56/255, green: 14/255, blue: 20/255),
                    Color(red: 20/255, green: 12/255, blue: 16/255)
                ]),
                center: .center,
                startRadius: 10,
                endRadius: 220
            )
        case .countdown:
            RadialGradient(
                gradient: Gradient(colors: [
                    Color(red: 46/255, green: 30/255, blue: 12/255),
                    Color(red: 18/255, green: 16/255, blue: 18/255)
                ]),
                center: .center,
                startRadius: 10,
                endRadius: 220
            )
        case .online:
            switch theme {
            case .classic:
                RadialGradient(
                    gradient: Gradient(colors: [
                        Color(red: 20/255, green: 30/255, blue: 32/255),
                        ZeroTheme.bgInner
                    ]),
                    center: .center,
                    startRadius: 10,
                    endRadius: 210
                )
            case .tactical:
                RadialGradient(
                    gradient: Gradient(colors: [
                        Color(red: 36/255, green: 24/255, blue: 16/255),
                        ZeroTheme.bgInner
                    ]),
                    center: UnitPoint(x: 0.35, y: 0.45),
                    startRadius: 10,
                    endRadius: 220
                )
            case .quantum:
                RadialGradient(
                    gradient: Gradient(colors: [
                        Color(red: 16/255, green: 28/255, blue: 44/255),
                        Color(red: 24/255, green: 16/255, blue: 36/255),
                        ZeroTheme.bgInner
                    ]),
                    center: UnitPoint(x: 0.48, y: 0.42),
                    startRadius: 10,
                    endRadius: 230
                )
            }
        }
    }

    private func dividerColor(phase: ZeroPowerPhase, palette: ZeroHUDPalette, pulse: Double) -> Color {
        switch phase {
        case .lockdown:  return ZeroTheme.borderRed.opacity(0.60 + 0.35 * pulse)
        case .countdown: return ZeroTheme.borderAmber.opacity(0.55 + 0.30 * pulse)
        case .online:    return palette.primaryAccent.opacity(0.28)
        }
    }

    private func cardBorderColor(phase: ZeroPowerPhase, palette: ZeroHUDPalette, pulse: Double) -> Color {
        switch phase {
        case .lockdown:  return ZeroTheme.red.opacity(0.60 + 0.40 * pulse)
        case .countdown: return ZeroTheme.hazardYellow.opacity(0.58 + 0.40 * pulse)
        case .online:    return palette.cardBorder
        }
    }

    private func cardShadowColor(phase: ZeroPowerPhase, palette: ZeroHUDPalette, pulse: Double) -> Color {
        switch phase {
        case .lockdown:  return ZeroTheme.red.opacity(0.30 + 0.24 * pulse)
        case .countdown: return ZeroTheme.hazardYellow.opacity(0.24)
        case .online:    return palette.primaryAccent.opacity(0.14)
        }
    }

    private func drawLEDLogo(
        in context: inout GraphicsContext,
        size: CGSize,
        elapsed: TimeInterval,
        phase: ZeroPowerPhase,
        theme: ZeroHUDTheme
    ) {
        let cols = Double(Self.colsCount)
        let rows = Double(Self.rowsCount)
        guard size.width > 8, size.height > 8 else { return }

        let cell = min(size.width / cols, size.height / rows)
        let totalW = cell * cols
        let totalH = cell * rows
        let originX = (size.width - totalW) * 0.5
        let originY = (size.height - totalH) * 0.5
        let dotDiameter = max(2.2, cell * 0.68)
        let halfDot = dotDiameter * 0.5

        // 1. BLACKOUT SEV-1 (ưu tiên tuyệt đối)
        if phase == .lockdown {
            let blinkCycle: Double = 1.15
            let p = elapsed.truncatingRemainder(dividingBy: blinkCycle) / blinkCycle
            let pulseLvl: Double
            if p < 0.16 {
                pulseLvl = 0.38 + (p / 0.16) * 0.62
            } else if p < 0.58 {
                pulseLvl = 1.0
            } else if p < 0.80 {
                pulseLvl = max(0.38, 1.0 - (p - 0.58) / 0.22 * 0.62)
            } else {
                pulseLvl = 0.38
            }

            let sweepProg = (elapsed * 0.85).truncatingRemainder(dividingBy: 1.0)
            let beamX = -4.0 + sweepProg * (cols + 8.0)

            let dim = ZeroTheme.logoRedDimRGB
            let peak = ZeroTheme.logoRedPeakRGB

            for dot in Self.activeDots {
                let cx = originX + (Double(dot.col) + 0.5) * cell
                let cy = originY + (Double(dot.row) + 0.5) * cell

                let dBeam = (Double(dot.col) - beamX) / 4.2
                let beamBoost = exp(-(dBeam * dBeam)) * 0.45
                let lvl = min(1.0, pulseLvl * 0.88 + beamBoost)

                let r = min(1.0, dim.r + (peak.r - dim.r) * lvl)
                let g = min(1.0, dim.g + (peak.g - dim.g) * lvl + beamBoost * 0.22)
                let b = min(1.0, dim.b + (peak.b - dim.b) * lvl + beamBoost * 0.22)

                let glowD = dotDiameter * (1.25 + 0.90 * lvl)
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)),
                    with: .color(ZeroTheme.red.opacity(0.34 * lvl))
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - halfDot, y: cy - halfDot, width: dotDiameter, height: dotDiameter)),
                    with: .color(Color(red: r, green: g, blue: b))
                )
            }
            return
        }

        // 2. QUANTUM THEME (Chuyển sắc ngang Cyan #00F0FF -> Tím Neon #BD00FF + tia sáng quét)
        if phase == .online && theme == .quantum {
            let cycle: Double = 3.2
            let sweepDur: Double = 1.65
            let phaseT = elapsed.truncatingRemainder(dividingBy: cycle)
            let isSweeping = phaseT < sweepDur
            let prog = isSweeping ? (phaseT / sweepDur) : 0.0
            let env = isSweeping ? min(1.0, sin(.pi * prog) * 1.25) : 0.0
            let beamCenter = -4.0 + prog * (cols + 8.0)

            let left = ZeroTheme.logoQuantLeftRGB
            let right = ZeroTheme.logoQuantRightRGB

            for dot in Self.activeDots {
                let cx = originX + (Double(dot.col) + 0.5) * cell
                let cy = originY + (Double(dot.row) + 0.5) * cell
                let tCol = Double(dot.col) / max(1.0, cols - 1.0)

                let d = (Double(dot.col) - beamCenter) / 3.8
                let boost = isSweeping ? env * exp(-(d * d)) : 0.0

                let baseR = left.r + (right.r - left.r) * tCol
                let baseG = left.g + (right.g - left.g) * tCol
                let baseB = left.b + (right.b - left.b) * tCol

                let r = min(1.0, baseR * 0.82 + (1.0 - baseR * 0.82) * boost * 0.72)
                let g = min(1.0, baseG * 0.82 + (1.0 - baseG * 0.82) * boost * 0.72)
                let b = min(1.0, baseB * 0.90 + (1.0 - baseB * 0.90) * boost * 0.60)

                let glowD = dotDiameter * (1.28 + 0.75 * boost)
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)),
                    with: .color(Color(red: baseR, green: baseG, blue: baseB).opacity(0.24 + 0.28 * boost))
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - halfDot, y: cy - halfDot, width: dotDiameter, height: dotDiameter)),
                    with: .color(Color(red: r, green: g, blue: b))
                )
            }
            return
        }

        // 3. COUNTDOWN / TACTICAL / CLASSIC
        let isWarn = (phase == .countdown)
        let isTactical = (phase == .online && theme == .tactical)
        let cycle: Double = isWarn ? 1.65 : (isTactical ? 2.6 : 3.8)
        let sweepDur: Double = isWarn ? 1.15 : 1.65
        let phaseT = elapsed.truncatingRemainder(dividingBy: cycle)
        let isSweeping = phaseT < sweepDur
        let prog = isSweeping ? (phaseT / sweepDur) : 0.0
        let env = isSweeping ? min(1.0, sin(.pi * prog) * 1.28) : 0.0
        let beamCenter = -4.0 + prog * (cols + 8.0)
        let beamSpread = 3.8

        let base = isWarn
            ? ZeroTheme.logoWarnDimRGB
            : (isTactical ? ZeroTheme.logoTactDimRGB : ZeroTheme.logoBaseRGB)
        let peak = isWarn
            ? ZeroTheme.logoWarnPeakRGB
            : (isTactical ? ZeroTheme.logoTactPeakRGB : ZeroTheme.logoPeakRGB)
        let baseColor = Color(red: base.r, green: base.g, blue: base.b)
        let glowTint: Color = (isWarn || isTactical) ? ZeroTheme.hazardYellow : ZeroTheme.amber

        var colColors = [Color](repeating: baseColor, count: Self.colsCount)
        var colBoosts = [Double](repeating: 0.0, count: Self.colsCount)

        if isSweeping {
            for c in 0..<Self.colsCount {
                let d = (Double(c) - beamCenter) / beamSpread
                let boost = env * exp(-(d * d))
                if boost >= 0.01 {
                    colBoosts[c] = boost
                    let r = min(1.0, base.r + (peak.r - base.r) * boost)
                    let g = min(1.0, base.g + (peak.g - base.g) * boost)
                    let b = min(1.0, base.b + (peak.b - base.b) * boost)
                    colColors[c] = Color(red: r, green: g, blue: b)
                }
            }
        }

        for dot in Self.activeDots {
            let cx = originX + (Double(dot.col) + 0.5) * cell
            let cy = originY + (Double(dot.row) + 0.5) * cell
            let boost = colBoosts[dot.col]

            let ambientGlow = isTactical ? 0.22 : 0.14
            if boost > 0.12 || isTactical {
                let glowD = dotDiameter * (1.15 + 0.78 * boost)
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)),
                    with: .color(glowTint.opacity(ambientGlow + 0.26 * boost))
                )
            }

            context.fill(
                Path(ellipseIn: CGRect(x: cx - halfDot, y: cy - halfDot, width: dotDiameter, height: dotDiameter)),
                with: .color(colColors[dot.col])
            )
        }
    }
}
