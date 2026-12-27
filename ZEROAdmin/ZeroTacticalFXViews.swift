import SwiftUI

/// Dải băng cảnh báo sọc chéo vàng-đen chuyển động mượt (Hazard Tape Banner)
struct ZeroHazardStripeBar: View {
    var height: CGFloat = 7
    var speed: Double = 28.0
    var stripeColor: Color = ZeroTheme.hazardYellow
    var trackColor: Color = Color(red: 14/255, green: 16/255, blue: 20/255)
    var isAnimated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let shift = isAnimated
                ? (timeline.date.timeIntervalSinceReferenceDate * speed).truncatingRemainder(dividingBy: 20.0)
                : 0.0

            Canvas(opaque: true, rendersAsynchronously: true) { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(trackColor))

                let period: CGFloat = 20.0
                let stripeW: CGFloat = 9.0
                let slant: CGFloat = size.height * 1.15
                var x = -period * 2 + CGFloat(shift)

                while x < size.width + period * 2 {
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: size.height))
                    p.addLine(to: CGPoint(x: x + slant, y: 0))
                    p.addLine(to: CGPoint(x: x + slant + stripeW, y: 0))
                    p.addLine(to: CGPoint(x: x + stripeW, y: size.height))
                    p.closeSubpath()
                    context.fill(p, with: .color(stripeColor))
                    x += period
                }
            }
        }
        .frame(height: height)
        .clipped()
    }
}

/// Ngàm góc chữ L phong cách HUD quân sự
struct ZeroHUDCornerBrackets: View {
    let color: Color
    var length: CGFloat = 11
    var lineWidth: CGFloat = 1.5
    var inset: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let i = inset
            let l = length

            Path { p in
                // Top-left
                p.move(to: CGPoint(x: i, y: i + l))
                p.addLine(to: CGPoint(x: i, y: i))
                p.addLine(to: CGPoint(x: i + l, y: i))

                // Top-right
                p.move(to: CGPoint(x: w - i - l, y: i))
                p.addLine(to: CGPoint(x: w - i, y: i))
                p.addLine(to: CGPoint(x: w - i, y: i + l))

                // Bottom-left
                p.move(to: CGPoint(x: i, y: h - i - l))
                p.addLine(to: CGPoint(x: i, y: h - i))
                p.addLine(to: CGPoint(x: i + l, y: h - i))

                // Bottom-right
                p.move(to: CGPoint(x: w - i - l, y: h - i))
                p.addLine(to: CGPoint(x: w - i, y: h - i))
                p.addLine(to: CGPoint(x: w - i, y: h - i - l))
            }
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .square))
        }
        .allowsHitTesting(false)
    }
}

/// Vạch sọc cảnh báo mờ chạy dọc 2 mép trong của hộp HUD
struct ZeroEdgeHazardTicks: View {
    let color: Color
    var width: CGFloat = 6

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            let step: CGFloat = 7
            var y: CGFloat = -size.width
            while y < size.height + size.width {
                var p = Path()
                p.move(to: CGPoint(x: 0, y: y + 3.2))
                p.addLine(to: CGPoint(x: size.width, y: y - 2.2))
                p.addLine(to: CGPoint(x: size.width, y: y + 0.8))
                p.addLine(to: CGPoint(x: 0, y: y + 6.2))
                p.closeSubpath()
                context.fill(p, with: .color(color))
                y += step
            }
        }
        .frame(width: width)
        .clipped()
        .allowsHitTesting(false)
    }
}

/// Biểu tượng phóng xạ vector chuẩn xoay chậm + vòng reticle HUD
struct ZeroRadiationEmblemView: View {
    let phase: ZeroPowerPhase
    var size: CGFloat = 46

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let angle: Double = {
                switch phase {
                case .online:    return t * 18.0
                case .countdown: return t * 52.0
                case .lockdown:  return t * 90.0
                }
            }()
            let pulse = 0.5 + 0.5 * sin(t * (phase == .lockdown ? 7.0 : (phase == .countdown ? 4.5 : 2.2)))

            let mainColor: Color = {
                switch phase {
                case .online:    return ZeroTheme.hazardYellow
                case .countdown: return ZeroTheme.amber
                case .lockdown:  return ZeroTheme.red
                }
            }()
            let ringColor: Color = {
                switch phase {
                case .online:    return ZeroTheme.green
                case .countdown: return ZeroTheme.amber
                case .lockdown:  return ZeroTheme.red
                }
            }()

            ZStack {
                // Vòng reticle ngoài nét đứt
                Circle()
                    .stroke(
                        ringColor.opacity(0.35 + 0.35 * pulse),
                        style: StrokeStyle(lineWidth: 1.1, dash: [4, 3])
                    )
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(-angle * 0.5))

                // Vòng nền tròn tối
                Circle()
                    .fill(Color.black.opacity(0.55))
                    .frame(width: size * 0.78, height: size * 0.78)
                    .overlay(
                        Circle()
                            .strokeBorder(mainColor.opacity(0.85), lineWidth: 1.6)
                    )

                // 3 cánh quạt phóng xạ vector sắc nét
                Canvas { context, cSize in
                    let center = CGPoint(x: cSize.width * 0.5, y: cSize.height * 0.5)
                    let outerR = min(cSize.width, cSize.height) * 0.40
                    let innerR = min(cSize.width, cSize.height) * 0.16

                    for i in 0..<3 {
                        let startDeg = Double(i) * 120.0 - 90.0 - 26.0
                        let endDeg = startDeg + 52.0
                        var blade = Path()
                        blade.addArc(
                            center: center,
                            radius: outerR,
                            startAngle: .degrees(startDeg),
                            endAngle: .degrees(endDeg),
                            clockwise: false
                        )
                        blade.addArc(
                            center: center,
                            radius: innerR,
                            startAngle: .degrees(endDeg),
                            endAngle: .degrees(startDeg),
                            clockwise: true
                        )
                        blade.closeSubpath()
                        context.fill(blade, with: .color(mainColor))
                    }

                    let coreR = min(cSize.width, cSize.height) * 0.095
                    let coreRect = CGRect(
                        x: center.x - coreR,
                        y: center.y - coreR,
                        width: coreR * 2,
                        height: coreR * 2
                    )
                    context.fill(Path(ellipseIn: coreRect), with: .color(mainColor))
                }
                .frame(width: size * 0.74, height: size * 0.74)
                .rotationEffect(.degrees(angle))
            }
            .shadow(color: ringColor.opacity(0.45 * pulse), radius: 7)
        }
        .frame(width: size, height: size)
    }
}

/// Lưới sóng nhịp tim ECG chuyển động liên tục theo pha (Xanh sống / Vàng dồn dập / Đỏ phẳng cảnh báo)
struct ZeroECGWaveformView: View {
    let phase: ZeroPowerPhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let waveColor: Color = {
                switch phase {
                case .online:    return ZeroTheme.green
                case .countdown: return ZeroTheme.amber
                case .lockdown:  return ZeroTheme.red
                }
            }()

            Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                let w = size.width
                let h = size.height
                let midY = h * 0.52

                // Lưới telemetry siêu mảnh
                var grid = Path()
                let cols = 4
                let rows = 3
                for i in 1..<cols {
                    let gx = w * CGFloat(i) / CGFloat(cols)
                    grid.move(to: CGPoint(x: gx, y: 0))
                    grid.addLine(to: CGPoint(x: gx, y: h))
                }
                for j in 1..<rows {
                    let gy = h * CGFloat(j) / CGFloat(rows)
                    grid.move(to: CGPoint(x: 0, y: gy))
                    grid.addLine(to: CGPoint(x: w, y: gy))
                }
                context.stroke(grid, with: .color(waveColor.opacity(0.14)), lineWidth: 0.7)

                // Vẽ đường ECG quét ngang
                let speed = phase == .countdown ? 1.55 : (phase == .online ? 0.95 : 0.7)
                let scroll = (t * speed).truncatingRemainder(dividingBy: 1.0)
                let samples = 48
                var wave = Path()

                for i in 0...samples {
                    let nx = Double(i) / Double(samples)
                    let px = CGFloat(nx) * w
                    let u = (nx + scroll).truncatingRemainder(dividingBy: 1.0)

                    let amp: Double
                    if phase == .lockdown {
                        // Tín hiệu ngắt: đường phẳng kèm xung đỏ nhỏ cảnh báo
                        let blip = (u > 0.45 && u < 0.50) ? sin((u - 0.45) / 0.05 * .pi) * 0.18 : 0.0
                        amp = blip
                    } else {
                        // Xung tim ECG chuẩn P-QRS-T
                        if u > 0.22 && u < 0.30 {
                            amp = 0.16 * sin((u - 0.22) / 0.08 * .pi)
                        } else if u >= 0.36 && u < 0.41 {
                            amp = -0.24 * sin((u - 0.36) / 0.05 * .pi)
                        } else if u >= 0.41 && u < 0.49 {
                            amp = 0.92 * sin((u - 0.41) / 0.08 * .pi)
                        } else if u >= 0.49 && u < 0.56 {
                            amp = -0.45 * sin((u - 0.49) / 0.07 * .pi)
                        } else if u >= 0.64 && u < 0.76 {
                            amp = 0.25 * sin((u - 0.64) / 0.12 * .pi)
                        } else {
                            amp = 0.0
                        }
                    }

                    let py = midY - CGFloat(amp) * (h * 0.42)
                    if i == 0 {
                        wave.move(to: CGPoint(x: px, y: py))
                    } else {
                        wave.addLine(to: CGPoint(x: px, y: py))
                    }
                }

                // Lớp phát sáng mềm + lõi nét sắc
                context.stroke(
                    wave,
                    with: .color(waveColor.opacity(0.32)),
                    style: StrokeStyle(lineWidth: 4.0, lineCap: .round, lineJoin: .round)
                )
                context.stroke(
                    wave,
                    with: .color(waveColor),
                    style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .frame(width: 58, height: 38)
        .background(Color.black.opacity(0.28))
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(
                    (phase == .online ? ZeroTheme.green : (phase == .countdown ? ZeroTheme.amber : ZeroTheme.red)).opacity(0.28),
                    lineWidth: 0.8
                )
        )
    }
}
