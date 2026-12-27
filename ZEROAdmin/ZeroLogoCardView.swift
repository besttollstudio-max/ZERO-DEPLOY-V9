import SwiftUI

/// Card 1: Logo LED ma trận chấm tròn ZERO (35×7)
/// - CORE ONLINE: ánh sáng trắng bạc quét mượt trái -> phải.
/// - SHUTDOWN ARMED: ánh sáng vàng hổ phách cảnh báo quét nhanh.
/// - CORE LOCKDOWN: đèn LED chuyển đỏ báo động nháy tắt / nhịp thở mạnh (LOCKDOWN ACTIVE).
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
            let alarmPulse = 0.5 + 0.5 * sin(timeline.date.timeIntervalSinceReferenceDate * 5.2)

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
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundColor(subtitleColor(pulse: alarmPulse))
                }
                .padding(.vertical, 9)
            }
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(cardBorderColor(pulse: alarmPulse), lineWidth: powerPhase == .online ? 1 : 1.2)
            )
            .shadow(
                color: powerPhase == .lockdown
                    ? ZeroTheme.red.opacity(0.18 + 0.16 * alarmPulse)
                    : (powerPhase == .countdown ? ZeroTheme.amber.opacity(0.14) : .clear),
                radius: 10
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
        case .countdown: return "SHUTDOWN ARMED"
        case .lockdown:  return "LOCKDOWN ACTIVE"
        }
    }

    private var cardBackground: Color {
        switch powerPhase {
        case .online:
            return ZeroTheme.bgInner
        case .countdown:
            return Color(red: 24/255, green: 21/255, blue: 18/255)
        case .lockdown:
            return Color(red: 26/255, green: 14/255, blue: 18/255)
        }
    }

    private func subtitleColor(pulse: Double) -> Color {
        switch powerPhase {
        case .online:    return ZeroTheme.textMuted
        case .countdown: return ZeroTheme.amber.opacity(0.75 + 0.25 * pulse)
        case .lockdown:  return ZeroTheme.red.opacity(0.70 + 0.30 * pulse)
        }
    }

    private func dividerColor(pulse: Double) -> Color {
        switch powerPhase {
        case .online:    return ZeroTheme.hairline
        case .countdown: return ZeroTheme.borderAmber.opacity(0.45 + 0.25 * pulse)
        case .lockdown:  return ZeroTheme.borderRed.opacity(0.55 + 0.35 * pulse)
        }
    }

    private func cardBorderColor(pulse: Double) -> Color {
        switch powerPhase {
        case .online:    return ZeroTheme.borderCard
        case .countdown: return ZeroTheme.amber.opacity(0.45 + 0.35 * pulse)
        case .lockdown:  return ZeroTheme.red.opacity(0.42 + 0.48 * pulse)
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
            // Chế độ BẢO TRÌ: LED đỏ báo động nháy tắt / sáng bừng theo chu kỳ 1.25s + tâm sáng nhẹ
            let blinkCycle: Double = 1.25
            let p = elapsed.truncatingRemainder(dividingBy: blinkCycle) / blinkCycle
            // Nhịp nháy kiểu đèn báo động: bật gắt -> giữ sáng -> dịu tối -> nháy lại
            let intensity: Double
            if p < 0.14 {
                intensity = p / 0.14
            } else if p < 0.52 {
                intensity = 1.0
            } else if p < 0.72 {
                intensity = max(0.08, 1.0 - (p - 0.52) / 0.20 * 0.92)
            } else {
                intensity = 0.08
            }

            let off = ZeroTheme.logoRedOffRGB
            let peak = ZeroTheme.logoRedPeakRGB
            let centerCol = (cols - 1.0) * 0.5

            for dot in Self.activeDots {
                let cx = originX + (Double(dot.col) + 0.5) * cell
                let cy = originY + (Double(dot.row) + 0.5) * cell

                // Tạo độ bừng sáng đẹp hơn ở trung tâm logo
                let distNorm = abs(Double(dot.col) - centerCol) / (cols * 0.55)
                let radialBoost = max(0.65, 1.0 - distNorm * 0.35)
                let localLvl = min(1.0, intensity * radialBoost)

                let r = off.r + (peak.r - off.r) * localLvl
                let g = off.g + (peak.g - off.g) * localLvl
                let b = off.b + (peak.b - off.b) * localLvl

                if localLvl > 0.35 {
                    let glowD = dotDiameter * (1.0 + 0.85 * localLvl)
                    let glowRect = CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)
                    context.fill(
                        Path(ellipseIn: glowRect),
                        with: .color(ZeroTheme.red.opacity(0.28 * localLvl))
                    )
                }

                let rect = CGRect(x: cx - halfDot, y: cy - halfDot, width: dotDiameter, height: dotDiameter)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(Color(red: r, green: g, blue: b))
                )
            }
            return
        }

        // Chế độ ONLINE (trắng bạc 4.0s) hoặc COUNTDOWN (vàng cam quét nhanh 1.8s)
        let isWarn = (powerPhase == .countdown)
        let cycle: Double = isWarn ? 1.8 : 4.0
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

            if boost > 0.30 {
                let glowD = dotDiameter * (1.0 + 0.72 * boost)
                let glowRect = CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)
                context.fill(
                    Path(ellipseIn: glowRect),
                    with: .color(glowTint.opacity(0.24 * boost))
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
