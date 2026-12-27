import SwiftUI

/// Dải băng cảnh báo sọc chéo vàng-đen chuyển động mượt (Hazard Tape Banner)
struct ZeroHazardStripeBar: View {
    var height: CGFloat = 7
    var speed: Double = 28.0
    var stripeColor: Color = ZeroTheme.hazardYellow
    var trackColor: Color = Color(red: 12/255, green: 14/255, blue: 18/255)
    var isAnimated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let shift = isAnimated
                ? (timeline.date.timeIntervalSinceReferenceDate * speed).truncatingRemainder(dividingBy: 20.0)
                : 0.0

            Canvas(opaque: true, rendersAsynchronously: true) { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(trackColor))

                let period: CGFloat = 20.0
                let stripeW: CGFloat = 9.5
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

/// Ngàm góc chữ L sắc nét phong cách HUD quân sự
struct ZeroHUDCornerBrackets: View {
    let color: Color
    var length: CGFloat = 10
    var lineWidth: CGFloat = 1.6
    var inset: CGFloat = 5

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let i = inset
            let l = length

            Path { p in
                p.move(to: CGPoint(x: i, y: i + l))
                p.addLine(to: CGPoint(x: i, y: i))
                p.addLine(to: CGPoint(x: i + l, y: i))

                p.move(to: CGPoint(x: w - i - l, y: i))
                p.addLine(to: CGPoint(x: w - i, y: i))
                p.addLine(to: CGPoint(x: w - i, y: i + l))

                p.move(to: CGPoint(x: i, y: h - i - l))
                p.addLine(to: CGPoint(x: i, y: h - i))
                p.addLine(to: CGPoint(x: i + l, y: h - i))

                p.move(to: CGPoint(x: w - i - l, y: h - i))
                p.addLine(to: CGPoint(x: w - i, y: h - i))
                p.addLine(to: CGPoint(x: w - i, y: h - i - l))
            }
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .square))
        }
        .allowsHitTesting(false)
    }
}

/// Lớp nền kính HUD điện ảnh: vân chéo cường lực + vòng sóng năng lượng đồng tâm + tia scanline quét dọc
struct ZeroCinemaHUDGlassLayer: View {
    let accent: Color
    let secondaryAccent: Color
    let waveOriginX: CGFloat // 0.18 bên trái (phóng xạ) hoặc 0.86 bên phải (còi báo động)
    let isFastPulse: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let scanProg = (t * (isFastPulse ? 0.55 : 0.34)).truncatingRemainder(dividingBy: 1.0)
            let waveSpeed = isFastPulse ? 0.85 : 0.45

            ZStack {
                // 1. Nền chuyển sắc chiều sâu từ tâm phát sáng
                RadialGradient(
                    gradient: Gradient(colors: [
                        accent.opacity(0.28),
                        accent.opacity(0.11),
                        Color(red: 12/255, green: 14/255, blue: 20/255).opacity(0.95)
                    ]),
                    center: UnitPoint(x: waveOriginX, y: 0.5),
                    startRadius: 6,
                    endRadius: 210
                )

                // 2. Canvas vẽ vân chéo cường lực + vòng sóng đồng tâm lan tỏa + tia scan ngang
                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    let w = size.width
                    let h = size.height

                    // Vân kính sọc chéo mảnh (tactical armor glass texture)
                    var diagPath = Path()
                    let step: CGFloat = 9.0
                    var x: CGFloat = -h
                    while x < w + h {
                        diagPath.move(to: CGPoint(x: x, y: h))
                        diagPath.addLine(to: CGPoint(x: x + h * 0.72, y: 0))
                        x += step
                    }
                    context.stroke(diagPath, with: .color(accent.opacity(0.065)), lineWidth: 1.0)

                    // 3 vòng sóng năng lượng đồng tâm tỏa ra từ tâm nguồn
                    let center = CGPoint(x: w * waveOriginX, y: h * 0.5)
                    let maxR = max(w, h) * 0.62
                    for idx in 0..<3 {
                        let phase = (t * waveSpeed + Double(idx) / 3.0).truncatingRemainder(dividingBy: 1.0)
                        let radius = 18.0 + CGFloat(phase) * maxR
                        let alpha = (1.0 - phase) * (1.0 - phase) * 0.36
                        let rect = CGRect(
                            x: center.x - radius,
                            y: center.y - radius,
                            width: radius * 2,
                            height: radius * 2
                        )
                        context.stroke(
                            Path(ellipseIn: rect),
                            with: .color(accent.opacity(alpha)),
                            lineWidth: idx == 0 ? 1.5 : 1.0
                        )
                    }

                    // Vạch sọc cảnh báo gọn gàng ở đúng giữa 2 mép trái/phải (không chạm góc L)
                    let tickH = h * 0.44
                    let tickTop = (h - tickH) * 0.5
                    let tickStep: CGFloat = 6.5
                    for side in [CGFloat(5.5), w - 10.5] {
                        var ty = tickTop
                        while ty < tickTop + tickH {
                            var tp = Path()
                            tp.move(to: CGPoint(x: side, y: ty + 3.0))
                            tp.addLine(to: CGPoint(x: side + 4.8, y: ty - 1.5))
                            tp.addLine(to: CGPoint(x: side + 4.8, y: ty + 0.9))
                            tp.addLine(to: CGPoint(x: side, y: ty + 5.4))
                            tp.closeSubpath()
                            context.fill(tp, with: .color(secondaryAccent.opacity(0.50)))
                            ty += tickStep
                        }
                    }

                    // Tia quét scanline phát sáng chạy mượt từ trên xuống dưới
                    let sy = CGFloat(scanProg) * h
                    let bandRect = CGRect(x: 0, y: sy - 5, width: w, height: 10)
                    context.fill(Path(bandRect), with: .color(accent.opacity(0.06)))
                    var scanLine = Path()
                    scanLine.move(to: CGPoint(x: 8, y: sy))
                    scanLine.addLine(to: CGPoint(x: w - 8, y: sy))
                    context.stroke(scanLine, with: .color(secondaryAccent.opacity(0.26)), lineWidth: 0.9)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Khung viền đôi phát sáng Neon chuẩn phim Sci-Fi (Double Bezel + Plasma Bars + L-Brackets)
struct ZeroDoubleNeonBezelOverlay: View {
    let accent: Color
    let barAccent: Color
    let pulse: Double

    var body: some View {
        ZStack {
            // Viền ngoài Neon đậm
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(accent.opacity(0.80 + 0.20 * pulse), lineWidth: 1.5)

            // Viền trong mảnh tạo chiều sâu 2 lớp (Double Bezel)
            RoundedRectangle(cornerRadius: 9.5, style: .continuous)
                .strokeBorder(accent.opacity(0.28 + 0.16 * pulse), lineWidth: 0.8)
                .padding(3.5)

            // Ngàm góc chữ L sắc nét
            ZeroHUDCornerBrackets(color: barAccent.opacity(0.92), length: 9, lineWidth: 1.6, inset: 5)

            // Thanh năng lượng Plasma ở đỉnh và đáy khung
            VStack {
                Capsule()
                    .fill(barAccent)
                    .frame(width: 104, height: 2.6)
                    .shadow(color: barAccent.opacity(0.95), radius: 5)
                Spacer()
                Capsule()
                    .fill(accent)
                    .frame(width: 78, height: 2.2)
                    .shadow(color: accent.opacity(0.85), radius: 4)
            }
            .padding(.vertical, 0.5)
        }
        .allowsHitTesting(false)
    }
}

/// Còi đèn báo động 3D-vector + vòng sóng năng lượng (dùng trong nút hành động khẩn cấp / khởi động lại)
struct ZeroSirenBeaconView: View {
    let accent: Color
    let isAlertMode: Bool
    var size: CGFloat = 46

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let strobe = 0.5 + 0.5 * sin(t * (isAlertMode ? 7.5 : 4.2))
            let waveShift = (t * (isAlertMode ? 1.3 : 0.8)).truncatingRemainder(dividingBy: 1.0)

            ZStack {
                // Quầng sáng bùng quanh còi đèn
                Circle()
                    .fill(
                        RadialGradient(
                            gradient: Gradient(colors: [
                                accent.opacity(0.55 * strobe + 0.18),
                                accent.opacity(0.14),
                                Color.clear
                            ]),
                            center: .center,
                            startRadius: 2,
                            endRadius: size * 0.56
                        )
                    )

                // Vòng sóng âm / sóng radar hai bên còi đèn
                Canvas(opaque: false, rendersAsynchronously: true) { context, cSize in
                    let cx = cSize.width * 0.5
                    let cy = cSize.height * 0.5

                    for idx in 0..<2 {
                        let p = (waveShift + Double(idx) * 0.5).truncatingRemainder(dividingBy: 1.0)
                        let r = cSize.width * (0.24 + CGFloat(p) * 0.24)
                        let alpha = (1.0 - p) * 0.85

                        var leftArc = Path()
                        leftArc.addArc(
                            center: CGPoint(x: cx, y: cy),
                            radius: r,
                            startAngle: .degrees(142),
                            endAngle: .degrees(218),
                            clockwise: false
                        )
                        context.stroke(leftArc, with: .color(accent.opacity(alpha)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

                        var rightArc = Path()
                        rightArc.addArc(
                            center: CGPoint(x: cx, y: cy),
                            radius: r,
                            startAngle: .degrees(-38),
                            endAngle: .degrees(38),
                            clockwise: false
                        )
                        context.stroke(rightArc, with: .color(accent.opacity(alpha)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    }

                    if isAlertMode {
                        // Vẽ chao đèn còi báo động cảnh sát / hạt nhân
                        let domeW = cSize.width * 0.34
                        let domeH = cSize.height * 0.34
                        let domeRect = CGRect(
                            x: cx - domeW * 0.5,
                            y: cy - domeH * 0.45,
                            width: domeW,
                            height: domeH
                        )
                        var dome = Path()
                        dome.move(to: CGPoint(x: domeRect.minX, y: domeRect.maxY))
                        dome.addLine(to: CGPoint(x: domeRect.minX + 1.5, y: domeRect.midY))
                        dome.addArc(
                            center: CGPoint(x: cx, y: domeRect.midY),
                            radius: domeW * 0.5 - 1.5,
                            startAngle: .degrees(180),
                            endAngle: .degrees(0),
                            clockwise: false
                        )
                        dome.addLine(to: CGPoint(x: domeRect.maxX, y: domeRect.maxY))
                        dome.closeSubpath()

                        context.fill(dome, with: .color(accent.opacity(0.85 + 0.15 * strobe)))
                        context.stroke(dome, with: .color(Color.white.opacity(0.65 * strobe)), lineWidth: 1.0)

                        // Đế kim loại còi đèn
                        let baseRect = CGRect(x: cx - domeW * 0.62, y: domeRect.maxY, width: domeW * 1.24, height: 4.5)
                        context.fill(
                            Path(roundedRect: baseRect, cornerRadius: 1.5),
                            with: .color(Color(red: 72/255, green: 80/255, blue: 96/255))
                        )

                        // Lõi dây tóc trắng rực bên trong chao đèn
                        let coreR: CGFloat = 3.2 + CGFloat(strobe) * 1.6
                        let coreRect = CGRect(x: cx - coreR, y: domeRect.midY - coreR * 0.7, width: coreR * 2, height: coreR * 2)
                        context.fill(Path(ellipseIn: coreRect), with: .color(Color.white.opacity(0.80 + 0.20 * strobe)))
                    } else {
                        // Lõi kích nguồn Arc Reactor khi ở chế độ MỞ LẠI SERVER
                        let outerR = cSize.width * 0.24
                        let outerRect = CGRect(x: cx - outerR, y: cy - outerR, width: outerR * 2, height: outerR * 2)
                        context.stroke(Path(ellipseIn: outerRect), with: .color(accent), lineWidth: 2.0)

                        let coreR: CGFloat = 4.5 + CGFloat(strobe) * 2.2
                        let coreRect = CGRect(x: cx - coreR, y: cy - coreR, width: coreR * 2, height: coreR * 2)
                        context.fill(Path(ellipseIn: coreRect), with: .color(Color.white.opacity(0.9)))
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// Cung năng lượng phát sáng hai bên mép trong của nút hành động
struct ZeroEnergyArcFlank: View {
    let accent: Color
    let pulse: Double

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            let cy = size.height * 0.5
            let r1 = size.height * 0.58
            var arc = Path()
            arc.addArc(
                center: CGPoint(x: r1 + 6, y: cy),
                radius: r1,
                startAngle: .degrees(148),
                endAngle: .degrees(212),
                clockwise: false
            )
            context.stroke(
                arc,
                with: .color(accent.opacity(0.55 + 0.40 * pulse)),
                style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
            )
        }
        .frame(width: 24)
        .allowsHitTesting(false)
    }
}

/// Biểu tượng phóng xạ vector chuẩn xoay mượt + vòng ngắm HUD 2 lớp phát sáng
struct ZeroRadiationEmblemView: View {
    let phase: ZeroPowerPhase
    var size: CGFloat = 48

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let angle: Double = {
                switch phase {
                case .online:    return t * 22.0
                case .countdown: return t * 58.0
                case .lockdown:  return t * 100.0
                }
            }()
            let pulse = 0.5 + 0.5 * sin(t * (phase == .lockdown ? 7.0 : (phase == .countdown ? 4.5 : 2.6)))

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
                Circle()
                    .fill(
                        RadialGradient(
                            gradient: Gradient(colors: [
                                ringColor.opacity(0.32 + 0.18 * pulse),
                                Color.clear
                            ]),
                            center: .center,
                            startRadius: 4,
                            endRadius: size * 0.62
                        )
                    )
                    .frame(width: size * 1.18, height: size * 1.18)

                Circle()
                    .stroke(
                        ringColor.opacity(0.45 + 0.45 * pulse),
                        style: StrokeStyle(lineWidth: 1.3, dash: [5, 3])
                    )
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(-angle * 0.55))

                Circle()
                    .fill(Color.black.opacity(0.72))
                    .frame(width: size * 0.78, height: size * 0.78)
                    .overlay(
                        Circle()
                            .strokeBorder(mainColor.opacity(0.95), lineWidth: 1.7)
                    )

                Canvas { context, cSize in
                    let center = CGPoint(x: cSize.width * 0.5, y: cSize.height * 0.5)
                    let outerR = min(cSize.width, cSize.height) * 0.41
                    let innerR = min(cSize.width, cSize.height) * 0.16

                    for i in 0..<3 {
                        let startDeg = Double(i) * 120.0 - 90.0 - 27.0
                        let endDeg = startDeg + 54.0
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

                    let coreR = min(cSize.width, cSize.height) * 0.10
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
            .shadow(color: ringColor.opacity(0.55 * pulse + 0.2), radius: 8)
        }
        .frame(width: size, height: size)
    }
}

/// Lưới sóng nhịp tim ECG phát sáng rực rỡ theo pha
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
                let midY = h * 0.54

                var grid = Path()
                for i in 1..<4 {
                    let gx = w * CGFloat(i) / 4.0
                    grid.move(to: CGPoint(x: gx, y: 0))
                    grid.addLine(to: CGPoint(x: gx, y: h))
                }
                for j in 1..<3 {
                    let gy = h * CGFloat(j) / 3.0
                    grid.move(to: CGPoint(x: 0, y: gy))
                    grid.addLine(to: CGPoint(x: w, y: gy))
                }
                context.stroke(grid, with: .color(waveColor.opacity(0.18)), lineWidth: 0.7)

                let speed = phase == .countdown ? 1.6 : (phase == .online ? 1.0 : 0.75)
                let scroll = (t * speed).truncatingRemainder(dividingBy: 1.0)
                let samples = 48
                var wave = Path()

                for i in 0...samples {
                    let nx = Double(i) / Double(samples)
                    let px = CGFloat(nx) * w
                    let u = (nx + scroll).truncatingRemainder(dividingBy: 1.0)

                    let amp: Double
                    if phase == .lockdown {
                        let blip = (u > 0.44 && u < 0.50) ? sin((u - 0.44) / 0.06 * .pi) * 0.20 : 0.0
                        amp = blip
                    } else {
                        if u > 0.22 && u < 0.30 {
                            amp = 0.18 * sin((u - 0.22) / 0.08 * .pi)
                        } else if u >= 0.36 && u < 0.41 {
                            amp = -0.26 * sin((u - 0.36) / 0.05 * .pi)
                        } else if u >= 0.41 && u < 0.49 {
                            amp = 0.94 * sin((u - 0.41) / 0.08 * .pi)
                        } else if u >= 0.49 && u < 0.56 {
                            amp = -0.48 * sin((u - 0.49) / 0.07 * .pi)
                        } else if u >= 0.64 && u < 0.76 {
                            amp = 0.28 * sin((u - 0.64) / 0.12 * .pi)
                        } else {
                            amp = 0.0
                        }
                    }

                    let py = midY - CGFloat(amp) * (h * 0.44)
                    if i == 0 {
                        wave.move(to: CGPoint(x: px, y: py))
                    } else {
                        wave.addLine(to: CGPoint(x: px, y: py))
                    }
                }

                context.stroke(
                    wave,
                    with: .color(waveColor.opacity(0.45)),
                    style: StrokeStyle(lineWidth: 5.0, lineCap: .round, lineJoin: .round)
                )
                context.stroke(
                    wave,
                    with: .color(Color.white.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)
                )
                context.stroke(
                    wave,
                    with: .color(waveColor),
                    style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .frame(width: 60, height: 40)
        .background(Color.black.opacity(0.40))
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(
                    (phase == .online ? ZeroTheme.green : (phase == .countdown ? ZeroTheme.amber : ZeroTheme.red)).opacity(0.42),
                    lineWidth: 0.9
                )
        )
    }
}
