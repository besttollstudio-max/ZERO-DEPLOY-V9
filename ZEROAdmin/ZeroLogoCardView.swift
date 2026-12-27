import SwiftUI

/// Card 1: Buồng Logo LED ma trận chấm tròn ZERO (35×7) phiên bản Cinema Armor v1.4.0
/// - Khung giáp vát góc 45° (ZeroChamferedShape) phát sáng đôi.
/// - Chữ LED lớn, dày (0.80× ô), phủ 2 lớp halo neon rực rỡ + tâm ngắm `< ⊕ ... ⊕ >` định vị ngay trong lỗ chữ O.
/// - Bên phải: Radar lớn 80pt (TACTICAL), Vòng ngắm lượng tử + mạng nơ-ron (QUANTUM), Tâm ngắm đối xứng (CLASSIC).
/// - Thanh chọn nhanh 3 theme mỏng, sắc, gắn liền mép dưới khung.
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
        dots.reserveCapacity(145)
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
        let cut = theme.chamferSize

        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let elapsed = max(0.0, timeline.date.timeIntervalSinceReferenceDate - sweepEpoch)
            let alarmPulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 5.8)

            ZStack {
                cardBackground(phase: phase, theme: theme)

                if phase == .online && theme == .quantum {
                    ZeroQuantumConstellationView(
                        primary: ZeroTheme.quantumCyan,
                        secondary: ZeroTheme.quantumPurple
                    )
                    ZeroQuantumCircuitOverlay(
                        primaryColor: ZeroTheme.quantumCyan,
                        secondaryColor: ZeroTheme.quantumPurple,
                        opacity: 0.28
                    )
                }

                // Subtle scanlines overlay across logo armor plate
                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    var lines = Path()
                    var y: CGFloat = 2
                    while y < size.height {
                        lines.move(to: CGPoint(x: 0, y: y))
                        lines.addLine(to: CGPoint(x: size.width, y: y))
                        y += 4
                    }
                    context.stroke(lines, with: .color(Color.white.opacity(0.022)), lineWidth: 0.5)
                }
                .allowsHitTesting(false)

                VStack(spacing: 0) {
                    // Micro header bar inside armor bezel
                    HStack(spacing: 4) {
                        Text(phase == .online ? theme.topMicroHeader : "SEV-1 EMERGENCY DIRECTIVE · OVERRIDE ACTIVE")
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .tracking(0.5)
                            .foregroundColor(phase == .online ? palette.primaryAccent.opacity(0.86) : palette.primaryAccent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)
                        Spacer()
                        Text(store.appVersion)
                            .font(.system(size: 7.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(palette.secondaryAccent)
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 7)
                    .padding(.bottom, 2)

                    // Main LED ZERO + Right Radar/Reticle Stage (tight & cinematic!)
                    logoStage(elapsed: elapsed, phase: phase, theme: theme, palette: palette)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            ZeroHaptics.soft()
                            sweepEpoch = Date.timeIntervalSinceReferenceDate
                        }

                    // Bottom micro status line
                    HStack(spacing: 5) {
                        Text("ZERO")
                            .font(.system(size: 9.2, weight: .heavy, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                        Text("ADMIN")
                            .font(.system(size: 9.2, weight: .heavy, design: .monospaced))
                            .foregroundColor(adminWordColor(phase: phase, theme: theme))
                        Text("·")
                            .font(.system(size: 9.2, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                        Text(subtitleText(phase: phase, theme: theme))
                            .font(.system(size: 8.6, weight: .bold, design: .monospaced))
                            .tracking(0.4)
                            .foregroundColor(subtitleColor(phase: phase, theme: theme, pulse: alarmPulse))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        Spacer(minLength: 4)

                        Text(phase == .online ? (theme == .tactical ? "TAC-OPS // CORE" : "COMBAT READY") : "LOCKOUT MODE")
                            .font(.system(size: 7.2, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.primaryAccent.opacity(0.75))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 2)
                    .padding(.bottom, 5)

                    // Ultra-sleek integrated theme switcher rail
                    themeSwitcherRail(phase: phase, activeTheme: theme)
                        .padding(.horizontal, 10)
                        .padding(.bottom, 7)
                }
            }
            .clipShape(ZeroChamferedShape(cut: cut))
            .overlay(
                ZeroArmorRimOverlay(
                    primary: cardPrimaryRim(phase: phase, palette: palette, pulse: alarmPulse),
                    secondary: cardSecondaryRim(phase: phase, palette: palette),
                    cut: cut,
                    lineWidth: phase == .online ? (theme == .tactical ? 1.65 : 1.35) : 1.9,
                    showLeftPillar: false,
                    glowStrength: phase == .online ? 0.36 : 0.65,
                    showCornerTicks: true
                )
            )
            .shadow(
                color: cardShadowColor(phase: phase, palette: palette, pulse: alarmPulse),
                radius: phase == .online ? 10 : 14
            )
        }
    }

    @ViewBuilder
    private func logoStage(elapsed: TimeInterval, phase: ZeroPowerPhase, theme: ZeroHUDTheme, palette: ZeroHUDPalette) -> some View {
        if phase == .online && theme == .tactical {
            HStack(spacing: 8) {
                ZStack {
                    ZeroHUDCornerBrackets(
                        color: ZeroTheme.hazardYellow.opacity(0.65),
                        length: 7,
                        lineWidth: 1.1,
                        inset: 1
                    )
                    Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                        drawLEDLogo(in: &context, size: size, elapsed: elapsed, phase: phase, theme: theme, drawReticles: true)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 5)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 68)

                // Radar phosphor xoay lớn bên phải (76pt) — điểm nhấn phim hành động!
                ZeroBigRadarBayView(
                    accent: ZeroTheme.hazardYellow,
                    secondary: ZeroTheme.red,
                    size: 74,
                    speed: 78.0
                )
            }
        } else if phase == .online && theme == .quantum {
            HStack(spacing: 8) {
                ZStack {
                    ZeroHUDCornerBrackets(
                        color: ZeroTheme.quantumCyan.opacity(0.62),
                        secondaryColor: ZeroTheme.quantumPurple.opacity(0.62),
                        length: 7,
                        lineWidth: 1.1,
                        inset: 1
                    )
                    Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                        drawLEDLogo(in: &context, size: size, elapsed: elapsed, phase: phase, theme: theme, drawReticles: false)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 5)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 68)

                ZeroQuantumReticleView(
                    primary: ZeroTheme.quantumCyan,
                    secondary: ZeroTheme.quantumPurple,
                    size: 68
                )
            }
        } else {
            HStack(spacing: 4) {
                if phase == .online {
                    ZeroCrosshairMiniView(color: ZeroTheme.hazardYellow.opacity(0.88), size: 22)
                }
                ZStack {
                    if phase == .online {
                        ZeroHUDCornerBrackets(
                            color: ZeroTheme.green.opacity(0.62),
                            secondaryColor: ZeroTheme.hazardYellow.opacity(0.62),
                            length: 7,
                            lineWidth: 1.1,
                            inset: 1
                        )
                    }
                    Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                        drawLEDLogo(in: &context, size: size, elapsed: elapsed, phase: phase, theme: theme, drawReticles: phase == .online)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 66)
                if phase == .online {
                    ZeroCrosshairMiniView(color: ZeroTheme.hazardYellow.opacity(0.88), size: 22)
                }
            }
        }
    }

    private func themeSwitcherRail(phase: ZeroPowerPhase, activeTheme: ZeroHUDTheme) -> some View {
        HStack(spacing: 4) {
            ForEach(ZeroHUDTheme.allCases) { item in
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
                    if !isSelected { return Color.black.opacity(0.42) }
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
                    HStack(spacing: 3) {
                        if isSelected {
                            Circle()
                                .fill(pillAccent)
                                .frame(width: 4, height: 4)
                                .shadow(color: pillAccent, radius: 3)
                        }
                        Text(item.label)
                            .font(.system(size: 8.8, weight: isSelected ? .heavy : .semibold, design: .monospaced))
                            .tracking(0.6)
                            .foregroundColor(isSelected ? pillAccent : ZeroTheme.textMuted)
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4.5)
                    .background(pillBg)
                    .clipShape(ZeroChamferedShape(cut: 4))
                    .overlay(
                        ZeroChamferedShape(cut: 4)
                            .stroke(
                                isSelected ? pillAccent.opacity(0.95) : ZeroTheme.borderRow.opacity(0.75),
                                lineWidth: isSelected ? 1.15 : 0.7
                            )
                    )
                    .shadow(color: isSelected ? pillAccent.opacity(0.35) : .clear, radius: 4)
                }
                .buttonStyle(.plain)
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
        case .lockdown:  return ZeroTheme.neonRed.opacity(0.78 + 0.22 * pulse)
        case .countdown: return ZeroTheme.hazardYellow.opacity(0.78 + 0.22 * pulse)
        case .online:
            switch theme {
            case .classic:  return ZeroTheme.hazardYellow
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
                colors: [Color(red: 66/255, green: 12/255, blue: 18/255), Color(red: 14/255, green: 8/255, blue: 12/255)],
                center: .center, startRadius: 8, endRadius: 230
            )
        case .countdown:
            RadialGradient(
                colors: [Color(red: 56/255, green: 32/255, blue: 8/255), Color(red: 14/255, green: 12/255, blue: 14/255)],
                center: .center, startRadius: 8, endRadius: 230
            )
        case .online:
            switch theme {
            case .classic:
                RadialGradient(
                    colors: [Color(red: 18/255, green: 34/255, blue: 32/255), ZeroTheme.bgArmorDeep],
                    center: .center, startRadius: 8, endRadius: 230
                )
            case .tactical:
                RadialGradient(
                    colors: [Color(red: 46/255, green: 28/255, blue: 10/255), ZeroTheme.bgArmorDeep],
                    center: UnitPoint(x: 0.34, y: 0.45), startRadius: 6, endRadius: 240
                )
            case .quantum:
                RadialGradient(
                    colors: [Color(red: 14/255, green: 32/255, blue: 52/255), Color(red: 28/255, green: 12/255, blue: 44/255), ZeroTheme.bgArmorDeep],
                    center: UnitPoint(x: 0.45, y: 0.45), startRadius: 8, endRadius: 240
                )
            }
        }
    }

    private func cardPrimaryRim(phase: ZeroPowerPhase, palette: ZeroHUDPalette, pulse: Double) -> Color {
        if phase == .lockdown { return ZeroTheme.red.opacity(0.65 + 0.35 * pulse) }
        if phase == .countdown { return ZeroTheme.hazardYellow.opacity(0.65 + 0.35 * pulse) }
        return palette.cardBorder
    }

    private func cardSecondaryRim(phase: ZeroPowerPhase, palette: ZeroHUDPalette) -> Color {
        if phase == .lockdown { return ZeroTheme.hazardYellow }
        if phase == .countdown { return ZeroTheme.red }
        return palette.secondaryBracketColor.opacity(0.82)
    }

    private func cardShadowColor(phase: ZeroPowerPhase, palette: ZeroHUDPalette, pulse: Double) -> Color {
        if phase == .lockdown { return ZeroTheme.red.opacity(0.36 + 0.24 * pulse) }
        if phase == .countdown { return ZeroTheme.hazardYellow.opacity(0.28) }
        return palette.primaryAccent.opacity(0.22)
    }

    private func drawLEDLogo(
        in context: inout GraphicsContext,
        size: CGSize,
        elapsed: TimeInterval,
        phase: ZeroPowerPhase,
        theme: ZeroHUDTheme,
        drawReticles: Bool
    ) {
        let cols = Double(Self.colsCount)
        let rows = Double(Self.rowsCount)
        guard size.width > 8, size.height > 8 else { return }

        let w = Double(size.width)
        let h = Double(size.height)
        let cell = min(w / cols, h / rows)
        let totalW = cell * cols
        let totalH = cell * rows
        let originX = (w - totalW) * 0.5
        let originY = (h - totalH) * 0.5
        let dotDiameter = max(2.6, cell * 0.78)
        let halfDot = dotDiameter * 0.5

        // Helper: 2-layer LED bloom + crisp hot dot core
        func drawGlowingDot(cx: Double, cy: Double, core: Color, halo: Color, intensity: Double) {
            let outerD = dotDiameter * (1.85 + 0.65 * intensity)
            let midD = dotDiameter * (1.30 + 0.40 * intensity)
            context.fill(
                Path(ellipseIn: CGRect(x: cx - outerD * 0.5, y: cy - outerD * 0.5, width: outerD, height: outerD)),
                with: .color(halo.opacity(0.14 + 0.16 * intensity))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: cx - midD * 0.5, y: cy - midD * 0.5, width: midD, height: midD)),
                with: .color(halo.opacity(0.26 + 0.22 * intensity))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: cx - halfDot, y: cy - halfDot, width: dotDiameter, height: dotDiameter)),
                with: .color(core)
            )
        }

        // 1. BLACKOUT SEV-1
        if phase == .lockdown {
            let blinkCycle: Double = 1.15
            let p = elapsed.truncatingRemainder(dividingBy: blinkCycle) / blinkCycle
            let pulseLvl: Double = p < 0.16 ? (0.42 + (p / 0.16) * 0.58) : (p < 0.58 ? 1.0 : (p < 0.80 ? max(0.42, 1.0 - (p - 0.58) / 0.22 * 0.58) : 0.42))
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
                let col = Color(
                    red: min(1.0, dim.r + (peak.r - dim.r) * lvl),
                    green: min(1.0, dim.g + (peak.g - dim.g) * lvl + beamBoost * 0.22),
                    blue: min(1.0, dim.b + (peak.b - dim.b) * lvl + beamBoost * 0.22)
                )
                drawGlowingDot(cx: cx, cy: cy, core: col, halo: ZeroTheme.red, intensity: lvl)
            }
            return
        }

        // 2. QUANTUM (Cyan -> Purple Horizontal Gradient)
        if phase == .online && theme == .quantum {
            let cycle: Double = 3.0
            let sweepDur: Double = 1.6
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

                let coreCol = Color(
                    red: min(1.0, baseR * 0.88 + (1.0 - baseR * 0.88) * boost * 0.72),
                    green: min(1.0, baseG * 0.88 + (1.0 - baseG * 0.88) * boost * 0.72),
                    blue: min(1.0, baseB * 0.94 + (1.0 - baseB * 0.94) * boost * 0.60)
                )
                let haloCol = Color(red: baseR, green: baseG, blue: baseB)
                drawGlowingDot(cx: cx, cy: cy, core: coreCol, halo: haloCol, intensity: 0.45 + 0.55 * boost)
            }
            return
        }

        // 3. TACTICAL / CLASSIC / COUNTDOWN
        let isWarn = (phase == .countdown)
        let isTactical = (phase == .online && theme == .tactical)
        let cycle: Double = isWarn ? 1.65 : (isTactical ? 2.8 : 3.6)
        let sweepDur: Double = isWarn ? 1.15 : 1.65
        let phaseT = elapsed.truncatingRemainder(dividingBy: cycle)
        let isSweeping = phaseT < sweepDur
        let prog = isSweeping ? (phaseT / sweepDur) : 0.0
        let env = isSweeping ? min(1.0, sin(.pi * prog) * 1.25) : 0.0
        let beamCenter = -4.0 + prog * (cols + 8.0)

        let base = isWarn ? ZeroTheme.logoWarnDimRGB : (isTactical ? ZeroTheme.logoTactDimRGB : ZeroTheme.logoBaseRGB)
        let peak = isWarn ? ZeroTheme.logoWarnPeakRGB : (isTactical ? ZeroTheme.logoTactPeakRGB : ZeroTheme.logoPeakRGB)
        let haloTint: Color = (isWarn || isTactical) ? ZeroTheme.amber : ZeroTheme.hazardYellow

        for dot in Self.activeDots {
            let cx = originX + (Double(dot.col) + 0.5) * cell
            let cy = originY + (Double(dot.row) + 0.5) * cell
            let d = (Double(dot.col) - beamCenter) / 3.8
            let boost = isSweeping ? env * exp(-(d * d)) : 0.0

            let coreCol = Color(
                red: min(1.0, base.r + (peak.r - base.r) * boost),
                green: min(1.0, base.g + (peak.g - base.g) * boost),
                blue: min(1.0, base.b + (peak.b - base.b) * boost)
            )
            drawGlowingDot(cx: cx, cy: cy, core: coreCol, halo: haloTint, intensity: (isTactical ? 0.55 : 0.40) + 0.50 * boost)
        }

        // Subtle tactical reticles inside letter O (col 30, row 3.5) and left flank (col 2, row 3.5)
        if drawReticles {
            let oCenter = CGPoint(x: originX + 30.0 * cell, y: originY + 3.5 * cell)
            let oR = cell * 1.15
            context.stroke(
                Path(ellipseIn: CGRect(x: oCenter.x - oR, y: oCenter.y - oR, width: oR * 2, height: oR * 2)),
                with: .color(ZeroTheme.hazardYellow.opacity(0.85)),
                lineWidth: 0.9
            )
            var oLines = Path()
            oLines.move(to: CGPoint(x: oCenter.x - oR * 1.35, y: oCenter.y))
            oLines.addLine(to: CGPoint(x: oCenter.x + oR * 1.35, y: oCenter.y))
            oLines.move(to: CGPoint(x: oCenter.x, y: oCenter.y - oR * 1.35))
            oLines.addLine(to: CGPoint(x: oCenter.x, y: oCenter.y + oR * 1.35))
            context.stroke(oLines, with: .color(ZeroTheme.hazardYellow.opacity(0.75)), lineWidth: 0.75)

            let zLeft = CGPoint(x: originX + 0.5 * cell, y: originY + 3.5 * cell)
            let zR = cell * 0.85
            context.stroke(
                Path(ellipseIn: CGRect(x: zLeft.x - zR, y: zLeft.y - zR, width: zR * 2, height: zR * 2)),
                with: .color(ZeroTheme.hazardYellow.opacity(0.70)),
                lineWidth: 0.8
            )
        }
    }
}
