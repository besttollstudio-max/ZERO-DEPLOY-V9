import SwiftUI

/// Card 1: Logo LED ma trận chấm tròn ZERO (35×7)
/// - CORE ONLINE: ánh sáng trắng bạc quét mượt trái -> phải.
/// - KILLSWITCH ARMED: ánh sáng vàng cam cảnh báo quét nhanh.
/// - SEV-1 BLACKOUT: đèn LED chuyển đỏ rực nháy báo động + quét tia đỏ neon (BLACKOUT PROTOCOL).
struct ZeroLogoCardView: View {
    let powerPhase: ZeroPowerPhase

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
        TimelineView(.animation(minimumInterval: 1.0 / 45.0)) { timeline in
            let elapsed = max(0.0, timeline.date.timeIntervalSinceReferenceDate - sweepEpoch)
            let alarmPulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 5.6)

            VStack(spacing: 0) {
                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    drawLEDLogo(in: &context, size: size, elapsed: elapsed)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(CGFloat(Self.colsCount) / CGFloat(Self.rowsCount), contentMode: .fit)
                .padding(.horizontal, 22)
                .padding(.top, 14)
                .padding(.bottom, 12)

                Rectangle()
                    .fill(dividerColor(pulse: alarmPulse))
                    .frame(height: 1)
                    .padding(.horizontal, 14)

                HStack(spacing: 6) {
                    Text("ZERO")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                    Text("ADMIN")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(adminWordColor)
                    Text("·")
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                    Text(subtitleText)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundColor(subtitleColor(pulse: alarmPulse))
                }
                .padding(.vertical, 9)
            }
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(cardBorderColor(pulse: alarmPulse), lineWidth: powerPhase == .online ? 1 : 1.35)
            )
            .shadow(
                color: powerPhase == .lockdown
                    ? ZeroTheme.red.opacity(0.28 + 0.24 * alarmPulse)
                    : (powerPhase == .countdown ? ZeroTheme.amber.opacity(0.22) : .clear),
                radius: 12
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .onTapGesture {
                ZeroHaptics.soft()
                sweepEpoch = Date.timeIntervalSinceReferenceDate
            }
        }
    }

    private var adminWordColor: Color {
        switch powerPhase {
        case .online:    return ZeroTheme.cyan
        case .countdown: return ZeroTheme.amber
        case .lockdown:  return ZeroTheme.red
        }
    }

    private var subtitleText: String {
        switch powerPhase {
        case .online:    return "CONTROL CORE"
        case .countdown: return "KILLSWITCH ARMED"
        case .lockdown:  return "BLACKOUT PROTOCOL"
        }
    }

    private var cardBackground: some View {
        Group {
            switch powerPhase {
            case .online:
                ZeroTheme.bgInner
            case .countdown:
                RadialGradient(
                    gradient: Gradient(colors: [
                        Color(red: 44/255, green: 30/255, blue: 14/255),
                        Color(red: 18/255, green: 16/255, blue: 18/255)
                    ]),
                    center: .center,
                    startRadius: 10,
                    endRadius: 210
                )
            case .lockdown:
                RadialGradient(
                    gradient: Gradient(colors: [
                        Color(red: 52/255, green: 14/255, blue: 20/255),
                        Color(red: 20/255, green: 12/255, blue: 16/255)
                    ]),
                    center: .center,
                    startRadius: 10,
                    endRadius: 210
                )
            }
        }
    }

    private func subtitleColor(pulse: Double) -> Color {
        switch powerPhase {
        case .online:    return ZeroTheme.textMuted
        case .countdown: return ZeroTheme.amber.opacity(0.75 + 0.25 * pulse)
        case .lockdown:  return ZeroTheme.neonRed.opacity(0.75 + 0.25 * pulse)
        }
    }

    private func dividerColor(pulse: Double) -> Color {
        switch powerPhase {
        case .online:    return ZeroTheme.hairline
        case .countdown: return ZeroTheme.borderAmber.opacity(0.55 + 0.30 * pulse)
        case .lockdown:  return ZeroTheme.borderRed.opacity(0.60 + 0.35 * pulse)
        }
    }

    private func cardBorderColor(pulse: Double) -> Color {
        switch powerPhase {
        case .online:    return ZeroTheme.borderCard
        case .countdown: return ZeroTheme.amber.opacity(0.55 + 0.40 * pulse)
        case .lockdown:  return ZeroTheme.red.opacity(0.58 + 0.42 * pulse)
        }
    }

    private func drawLEDLogo(in context: inout GraphicsContext, size: CGSize, elapsed: TimeInterval) {
        let cols = Double(Self.colsCount)
        let rows = Double(Self.rowsCount)
        guard size.width > 8, size.height > 8 else { return }

        let cell = min(size.width / cols, size.height / rows)
        let totalW = cell * cols
        let totalH = cell * rows
        let originX = (size.width - totalW) * 0.5
        let originY = (size.height - totalH) * 0.5
        let dotDiameter = max(2.2, cell * 0.67)
        let halfDot = dotDiameter * 0.5

        if powerPhase == .lockdown {
            // Chế độ BLACKOUT SEV-1: đèn đỏ rực nháy báo động kết hợp vệt sáng hồng-đỏ quét ngang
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
                let glowRect = CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)
                context.fill(
                    Path(ellipseIn: glowRect),
                    with: .color(ZeroTheme.red.opacity(0.32 * lvl))
                )

                let rect = CGRect(x: cx - halfDot, y: cy - halfDot, width: dotDiameter, height: dotDiameter)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(Color(red: r, green: g, blue: b))
                )
            }
            return
        }

        let isWarn = (powerPhase == .countdown)
        let cycle: Double = isWarn ? 1.65 : 4.0
        let sweepDur: Double = isWarn ? 1.15 : 1.7
        let phase = elapsed.truncatingRemainder(dividingBy: cycle)
        let isSweeping = phase < sweepDur
        let prog = isSweeping ? (phase / sweepDur) : 0.0
        let env = isSweeping ? min(1.0, sin(.pi * prog) * 1.28) : 0.0
        let beamCenter = -4.0 + prog * (cols + 8.0)
        let beamSpread = 3.8

        let base = isWarn ? ZeroTheme.logoWarnDimRGB : ZeroTheme.logoBaseRGB
        let peak = isWarn ? ZeroTheme.logoWarnPeakRGB : ZeroTheme.logoPeakRGB
        let baseColor = Color(red: base.r, green: base.g, blue: base.b)
        let glowTint: Color = isWarn ? ZeroTheme.amber : Color.white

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

            if boost > 0.25 {
                let glowD = dotDiameter * (1.0 + 0.80 * boost)
                let glowRect = CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)
                context.fill(
                    Path(ellipseIn: glowRect),
                    with: .color(glowTint.opacity(0.26 * boost))
                )
            }

            let rect = CGRect(x: cx - halfDot, y: cy - halfDot, width: dotDiameter, height: dotDiameter)
            context.fill(
                Path(ellipseIn: rect),
                with: .color(colColors[dot.col])
            )
        }
    }
}
