import SwiftUI

/// Dải băng cảnh báo sọc chéo vàng-đen chuyển động mượt (Hazard Tape Banner)
struct ZeroHazardStripeBar: View {
    var height: CGFloat = 7
    var speed: Double = 28.0
    var stripeColor: Color = ZeroTheme.hazardYellow
    var trackColor: Color = Color(red: 12/255, green: 14/255, blue: 18/255)
    var isAnimated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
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
    var secondaryColor: Color? = nil
    var length: CGFloat = 10
    var lineWidth: CGFloat = 1.6
    var inset: CGFloat = 5

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let i = inset
            let l = length
            let topCol = color
            let botCol = secondaryColor ?? color

            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: i, y: i + l))
                    p.addLine(to: CGPoint(x: i, y: i))
                    p.addLine(to: CGPoint(x: i + l, y: i))

                    p.move(to: CGPoint(x: w - i - l, y: i))
                    p.addLine(to: CGPoint(x: w - i, y: i))
                    p.addLine(to: CGPoint(x: w - i, y: i + l))
                }
                .stroke(topCol, style: StrokeStyle(lineWidth: lineWidth, lineCap: .square))

                Path { p in
                    p.move(to: CGPoint(x: i, y: h - i - l))
                    p.addLine(to: CGPoint(x: i, y: h - i))
                    p.addLine(to: CGPoint(x: i + l, y: h - i))

                    p.move(to: CGPoint(x: w - i - l, y: h - i))
                    p.addLine(to: CGPoint(x: w - i, y: h - i))
                    p.addLine(to: CGPoint(x: w - i, y: h - i - l))
                }
                .stroke(botCol, style: StrokeStyle(lineWidth: lineWidth, lineCap: .square))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Họa tiết đường mạch PCB điện tử cho giao diện QUANTUM
struct ZeroQuantumCircuitOverlay: View {
    let primaryColor: Color
    let secondaryColor: Color
    var opacity: Double = 0.24

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            let w = size.width
            let h = size.height
            guard w > 30, h > 20 else { return }

            var leftTrace = Path()
            leftTrace.move(to: CGPoint(x: 0, y: h * 0.26))
            leftTrace.addLine(to: CGPoint(x: w * 0.11, y: h * 0.26))
            leftTrace.addLine(to: CGPoint(x: w * 0.16, y: h * 0.42))
            leftTrace.addLine(to: CGPoint(x: w * 0.22, y: h * 0.42))

            leftTrace.move(to: CGPoint(x: 0, y: h * 0.72))
            leftTrace.addLine(to: CGPoint(x: w * 0.08, y: h * 0.72))
            leftTrace.addLine(to: CGPoint(x: w * 0.13, y: h * 0.58))

            context.stroke(leftTrace, with: .color(primaryColor.opacity(opacity)), lineWidth: 1.0)

            var rightTrace = Path()
            rightTrace.move(to: CGPoint(x: w, y: h * 0.28))
            rightTrace.addLine(to: CGPoint(x: w * 0.88, y: h * 0.28))
            rightTrace.addLine(to: CGPoint(x: w * 0.83, y: h * 0.44))
            rightTrace.addLine(to: CGPoint(x: w * 0.77, y: h * 0.44))

            rightTrace.move(to: CGPoint(x: w, y: h * 0.74))
            rightTrace.addLine(to: CGPoint(x: w * 0.90, y: h * 0.74))
            rightTrace.addLine(to: CGPoint(x: w * 0.85, y: h * 0.60))

            context.stroke(rightTrace, with: .color(secondaryColor.opacity(opacity)), lineWidth: 1.0)

            let nodes: [(CGPoint, Color)] = [
                (CGPoint(x: w * 0.22, y: h * 0.42), primaryColor),
                (CGPoint(x: w * 0.13, y: h * 0.58), primaryColor),
                (CGPoint(x: w * 0.77, y: h * 0.44), secondaryColor),
                (CGPoint(x: w * 0.85, y: h * 0.60), secondaryColor)
            ]
            for (pt, col) in nodes {
                let r = CGRect(x: pt.x - 2.2, y: pt.y - 2.2, width: 4.4, height: 4.4)
                context.fill(Path(ellipseIn: r), with: .color(col.opacity(opacity * 1.6)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Vòng quét Radar chiến thuật xoay mượt 60fps (TACTICAL Logo & Status Mini)
struct ZeroTacticalRadarView: View {
    let accent: Color
    var secondary: Color? = nil
    var size: CGFloat = 58
    var speed: Double = 68.0
    var showTicks: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let angle = (timeline.date.timeIntervalSinceReferenceDate * speed).truncatingRemainder(dividingBy: 360.0)
            let secCol = secondary ?? accent

            Canvas(opaque: false, rendersAsynchronously: true) { context, cSize in
                let center = CGPoint(x: cSize.width * 0.5, y: cSize.height * 0.5)
                let maxR = min(cSize.width, cSize.height) * 0.46

                // Concentric rings
                for mult in [CGFloat(1.0), CGFloat(0.68), CGFloat(0.36)] {
                    let r = maxR * mult
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    context.stroke(
                        Path(ellipseIn: rect),
                        with: .color(accent.opacity(mult == 1.0 ? 0.65 : 0.28)),
                        lineWidth: mult == 1.0 ? 1.2 : 0.8
                    )
                }

                // Crosshair axes
                var axes = Path()
                axes.move(to: CGPoint(x: center.x - maxR, y: center.y))
                axes.addLine(to: CGPoint(x: center.x + maxR, y: center.y))
                axes.move(to: CGPoint(x: center.x, y: center.y - maxR))
                axes.addLine(to: CGPoint(x: center.x, y: center.y + maxR))
                context.stroke(axes, with: .color(accent.opacity(0.22)), lineWidth: 0.7)

                // Outer degree ticks
                if showTicks {
                    var ticks = Path()
                    for deg in stride(from: 0, to: 360, by: 15) {
                        let rad = Double(deg) * .pi / 180.0
                        let isMajor = deg % 45 == 0
                        let rIn = maxR * (isMajor ? 0.86 : 0.92)
                        let p1 = CGPoint(x: center.x + CGFloat(cos(rad)) * rIn, y: center.y + CGFloat(sin(rad)) * rIn)
                        let p2 = CGPoint(x: center.x + CGFloat(cos(rad)) * maxR, y: center.y + CGFloat(sin(rad)) * maxR)
                        ticks.move(to: p1)
                        ticks.addLine(to: p2)
                    }
                    context.stroke(ticks, with: .color(accent.opacity(0.45)), lineWidth: 0.8)
                }

                // Rotating sweep wedge
                let startDeg = angle - 52.0
                var wedge = Path()
                wedge.move(to: center)
                wedge.addArc(
                    center: center,
                    radius: maxR * 0.96,
                    startAngle: .degrees(startDeg),
                    endAngle: .degrees(angle),
                    clockwise: false
                )
                wedge.closeSubpath()
                context.fill(wedge, with: .color(accent.opacity(0.22)))

                // Leading sweep needle
                let needleRad = angle * .pi / 180.0
                var needle = Path()
                needle.move(to: center)
                needle.addLine(to: CGPoint(
                    x: center.x + CGFloat(cos(needleRad)) * maxR * 0.98,
                    y: center.y + CGFloat(sin(needleRad)) * maxR * 0.98
                ))
                context.stroke(needle, with: .color(accent.opacity(0.95)), lineWidth: 1.4)

                // Blip dot
                let blipRad = (angle - 22.0) * .pi / 180.0
                let bx = center.x + CGFloat(cos(blipRad)) * maxR * 0.56
                let by = center.y + CGFloat(sin(blipRad)) * maxR * 0.56
                context.fill(
                    Path(ellipseIn: CGRect(x: bx - 2.2, y: by - 2.2, width: 4.4, height: 4.4)),
                    with: .color(secCol.opacity(0.9))
                )

                // Center dot
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - 1.8, y: center.y - 1.8, width: 3.6, height: 3.6)),
                    with: .color(accent)
                )
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// Vòng ngắm lượng tử xoay 2 chiều cho giao diện QUANTUM & Identity Vault
struct ZeroQuantumReticleView: View {
    let primary: Color
    let secondary: Color
    var size: CGFloat = 54

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let outerAngle = (t * 42.0).truncatingRemainder(dividingBy: 360.0)
            let innerAngle = (-t * 64.0).truncatingRemainder(dividingBy: 360.0)

            ZStack {
                Circle()
                    .stroke(
                        primary.opacity(0.68),
                        style: StrokeStyle(lineWidth: 1.4, dash: [8, 4])
                    )
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(outerAngle))

                Circle()
                    .stroke(
                        secondary.opacity(0.75),
                        style: StrokeStyle(lineWidth: 1.5, dash: [12, 8])
                    )
                    .frame(width: size * 0.72, height: size * 0.72)
                    .rotationEffect(.degrees(innerAngle))

                Circle()
                    .stroke(primary.opacity(0.35), lineWidth: 0.9)
                    .frame(width: size * 0.42, height: size * 0.42)

                Circle()
                    .fill(primary)
                    .frame(width: 4, height: 4)
                    .shadow(color: primary.opacity(0.9), radius: 4)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// Tâm ngắm nhỏ 2 bên logo Classic
struct ZeroCrosshairMiniView: View {
    let color: Color
    var size: CGFloat = 18

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, cSize in
            let cx = cSize.width * 0.5
            let cy = cSize.height * 0.5
            let r = min(cx, cy) * 0.62
            context.stroke(
                Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                with: .color(color.opacity(0.7)),
                lineWidth: 1.0
            )
            var lines = Path()
            lines.move(to: CGPoint(x: cx - r * 1.45, y: cy))
            lines.addLine(to: CGPoint(x: cx + r * 1.45, y: cy))
            lines.move(to: CGPoint(x: cx, y: cy - r * 1.45))
            lines.addLine(to: CGPoint(x: cx, y: cy + r * 1.45))
            context.stroke(lines, with: .color(color.opacity(0.55)), lineWidth: 0.9)
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// Vạch chỉ số cho 5 ô Status: thanh mảnh (CLASSIC), vạch LED chia đoạn (TACTICAL), gradient thanh đôi (QUANTUM)
struct ZeroStatusMeterBar: View {
    let theme: ZeroHUDTheme
    let fillFraction: Double
    let primaryColor: Color
    let secondaryColor: Color

    var body: some View {
        let clamped = min(1.0, max(0.08, fillFraction))

        if theme == .tactical {
            // Vạch LED chia 8 đoạn kiểu quân sự
            HStack(spacing: 1.8) {
                ForEach(0..<8, id: \.self) { idx in
                    let activeCount = Int(round(clamped * 8.0))
                    let isLit = idx < activeCount
                    RoundedRectangle(cornerRadius: 1, style: .continuous)
                        .fill(isLit ? primaryColor : ZeroTheme.borderRow.opacity(0.55))
                        .frame(height: 4.5)
                        .shadow(color: isLit ? primaryColor.opacity(0.5) : .clear, radius: 2)
                }
            }
            .frame(height: 5)
        } else if theme == .quantum {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(ZeroTheme.borderRow.opacity(0.45))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [primaryColor, secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(6, geo.size.width * CGFloat(clamped)))
                        .shadow(color: primaryColor.opacity(0.65), radius: 3)
                }
            }
            .frame(height: 3.2)
        } else {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(ZeroTheme.borderRow.opacity(0.55))
                    Capsule()
                        .fill(primaryColor)
                        .frame(width: max(6, geo.size.width * CGFloat(clamped)))
                        .shadow(color: primaryColor.opacity(0.55), radius: 2.5)
                }
            }
            .frame(height: 3.0)
        }
    }
}

/// Đồ thị đường vector mini chạy mượt 60fps cho khối [02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY
struct ZeroMiniTelemetryChartView: View {
    let theme: ZeroHUDTheme
    let primaryColor: Color
    let secondaryColor: Color
    var isAlert: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let scroll = t * (isAlert ? 1.45 : 0.72)

            Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                let w = size.width
                let h = size.height
                guard w > 12, h > 10 else { return }

                // Subtle grid
                var grid = Path()
                for i in 1..<5 {
                    let gx = w * CGFloat(i) / 5.0
                    grid.move(to: CGPoint(x: gx, y: 0))
                    grid.addLine(to: CGPoint(x: gx, y: h))
                }
                for j in 1..<3 {
                    let gy = h * CGFloat(j) / 3.0
                    grid.move(to: CGPoint(x: 0, y: gy))
                    grid.addLine(to: CGPoint(x: w, y: gy))
                }
                context.stroke(grid, with: .color(primaryColor.opacity(0.14)), lineWidth: 0.7)

                let samples = 36
                var mainLine = Path()
                var areaPath = Path()
                var secondLine = Path()

                var lastPt = CGPoint.zero

                for i in 0...samples {
                    let nx = Double(i) / Double(samples)
                    let px = CGFloat(nx) * w
                    let v1 = 0.50
                        + 0.22 * sin(nx * 9.0 + scroll * 1.4)
                        + 0.14 * cos(nx * 17.0 - scroll * 2.1)
                        + 0.08 * sin(nx * 4.5 + scroll * 0.7)
                    let py = h * (0.86 - CGFloat(min(0.95, max(0.08, v1))) * 0.72)

                    let v2 = 0.44
                        + 0.19 * cos(nx * 7.5 + scroll * 1.1)
                        + 0.12 * sin(nx * 14.0 + scroll * 1.8)
                    let py2 = h * (0.88 - CGFloat(min(0.92, max(0.08, v2))) * 0.68)

                    let pt = CGPoint(x: px, y: py)
                    if i == 0 {
                        mainLine.move(to: pt)
                        areaPath.move(to: CGPoint(x: px, y: h))
                        areaPath.addLine(to: pt)
                        secondLine.move(to: CGPoint(x: px, y: py2))
                    } else {
                        mainLine.addLine(to: pt)
                        areaPath.addLine(to: pt)
                        secondLine.addLine(to: CGPoint(x: px, y: py2))
                    }
                    lastPt = pt
                }
                areaPath.addLine(to: CGPoint(x: w, y: h))
                areaPath.closeSubpath()

                context.fill(areaPath, with: .color(primaryColor.opacity(0.14)))

                // Second curve for Tactical / Quantum richness
                if theme == .tactical || theme == .quantum {
                    context.stroke(
                        secondLine,
                        with: .color(secondaryColor.opacity(0.68)),
                        style: StrokeStyle(lineWidth: 1.3, lineCap: .round, lineJoin: .round)
                    )
                }

                // Glow & main line
                context.stroke(
                    mainLine,
                    with: .color(primaryColor.opacity(0.35)),
                    style: StrokeStyle(lineWidth: 4.0, lineCap: .round, lineJoin: .round)
                )
                context.stroke(
                    mainLine,
                    with: .color(primaryColor),
                    style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
                )

                // Live tip dot
                context.fill(
                    Path(ellipseIn: CGRect(x: lastPt.x - 2.6, y: lastPt.y - 2.6, width: 5.2, height: 5.2)),
                    with: .color(ZeroTheme.textWhite)
                )
            }
        }
        .background(Color.black.opacity(0.34))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(primaryColor.opacity(0.32), lineWidth: 0.9)
        )
    }
}

/// Hình lục giác vector cho Avatar trong Identity Vault
struct ZeroHexagonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5
        var path = Path()
        for i in 0..<6 {
            let deg = Double(i) * 60.0 - 30.0
            let rad = deg * .pi / 180.0
            let pt = CGPoint(
                x: cx + CGFloat(cos(rad)) * r,
                y: cy + CGFloat(sin(rad)) * r
            )
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}

/// Avatar khung lục giác (Mini cho dòng thu gọn, Large + vòng ngắm radar cho Hồ sơ đối tượng)
struct ZeroHexAvatarView: View {
    let initials: String
    let accent: Color
    var secondaryAccent: Color? = nil
    var size: CGFloat = 36
    var showRadarRing: Bool = false

    var body: some View {
        ZStack {
            if showRadarRing {
                ZeroQuantumReticleView(
                    primary: accent,
                    secondary: secondaryAccent ?? accent,
                    size: size + 16
                )
            }

            ZeroHexagonShape()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            accent.opacity(0.28),
                            ZeroTheme.bgAvatar
                        ]),
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.65
                    )
                )
                .frame(width: size, height: size)

            ZeroHexagonShape()
                .stroke(accent.opacity(0.92), lineWidth: showRadarRing ? 1.8 : 1.3)
                .frame(width: size, height: size)

            Text(initials)
                .font(.system(size: size * 0.34, weight: .heavy, design: .monospaced))
                .foregroundColor(ZeroTheme.textWhite)
                .shadow(color: accent.opacity(0.65), radius: 3)
        }
        .frame(width: showRadarRing ? size + 18 : size, height: showRadarRing ? size + 18 : size)
    }
}

/// Nền kính chuyển sắc tâm phủ vân sọc chéo mảnh + tia scanline gọn nhẹ cho thẻ HUD & Hồ sơ đối tượng
struct ZeroTacticalGlassBackdrop: View {
    let accent: Color
    let secondaryAccent: Color
    var showCircuit: Bool = false
    var radialOrigin: UnitPoint = UnitPoint(x: 0.2, y: 0.3)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let scanProg = (timeline.date.timeIntervalSinceReferenceDate * 0.26).truncatingRemainder(dividingBy: 1.0)

            ZStack {
                RadialGradient(
                    gradient: Gradient(colors: [
                        accent.opacity(0.20),
                        secondaryAccent.opacity(0.07),
                        ZeroTheme.bgInner.opacity(0.96)
                    ]),
                    center: radialOrigin,
                    startRadius: 6,
                    endRadius: 240
                )

                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    let w = size.width
                    let h = size.height

                    // Vân sọc chéo mảnh
                    var diag = Path()
                    let step: CGFloat = 10.0
                    var x: CGFloat = -h
                    while x < w + h {
                        diag.move(to: CGPoint(x: x, y: h))
                        diag.addLine(to: CGPoint(x: x + h * 0.72, y: 0))
                        x += step
                    }
                    context.stroke(diag, with: .color(accent.opacity(0.055)), lineWidth: 0.9)

                    // Tia scanline quét dọc
                    let sy = CGFloat(scanProg) * h
                    var line = Path()
                    line.move(to: CGPoint(x: 6, y: sy))
                    line.addLine(to: CGPoint(x: w - 6, y: sy))
                    context.stroke(line, with: .color(secondaryAccent.opacity(0.20)), lineWidth: 0.9)
                }

                if showCircuit {
                    ZeroQuantumCircuitOverlay(
                        primaryColor: accent,
                        secondaryColor: secondaryAccent,
                        opacity: 0.22
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Lớp nền kính HUD điện ảnh: vân chéo cường lực + vòng sóng năng lượng đồng tâm + tia scanline quét dọc
struct ZeroCinemaHUDGlassLayer: View {
    let accent: Color
    let secondaryAccent: Color
    let waveOriginX: CGFloat
    let isFastPulse: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 45.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let scanProg = (t * (isFastPulse ? 0.55 : 0.34)).truncatingRemainder(dividingBy: 1.0)
            let waveSpeed = isFastPulse ? 0.85 : 0.45

            ZStack {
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

                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    let w = size.width
                    let h = size.height

                    var diagPath = Path()
                    let step: CGFloat = 9.0
                    var x: CGFloat = -h
                    while x < w + h {
                        diagPath.move(to: CGPoint(x: x, y: h))
                        diagPath.addLine(to: CGPoint(x: x + h * 0.72, y: 0))
                        x += step
                    }
                    context.stroke(diagPath, with: .color(accent.opacity(0.065)), lineWidth: 1.0)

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
    var cornerRadius: CGFloat = 13
    var bracketWidth: CGFloat = 1.6
    var showPlasmaBars: Bool = true

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(accent.opacity(0.80 + 0.20 * pulse), lineWidth: 1.5)

            RoundedRectangle(cornerRadius: max(6, cornerRadius - 3.5), style: .continuous)
                .strokeBorder(barAccent.opacity(0.28 + 0.16 * pulse), lineWidth: 0.8)
                .padding(3.5)

            ZeroHUDCornerBrackets(
                color: barAccent.opacity(0.92),
                secondaryColor: accent.opacity(0.92),
                length: 9,
                lineWidth: bracketWidth,
                inset: 5
            )

            if showPlasmaBars {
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
        }
        .allowsHitTesting(false)
    }
}

/// Còi đèn báo động 3D-vector + vòng sóng năng lượng
struct ZeroSirenBeaconView: View {
    let accent: Color
    let isAlertMode: Bool
    var size: CGFloat = 46

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 45.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let strobe = 0.5 + 0.5 * sin(t * (isAlertMode ? 7.5 : 4.2))
            let waveShift = (t * (isAlertMode ? 1.3 : 0.8)).truncatingRemainder(dividingBy: 1.0)

            ZStack {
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

                        let baseRect = CGRect(x: cx - domeW * 0.62, y: domeRect.maxY, width: domeW * 1.24, height: 4.5)
                        context.fill(
                            Path(roundedRect: baseRect, cornerRadius: 1.5),
                            with: .color(Color(red: 72/255, green: 80/255, blue: 96/255))
                        )

                        let coreR: CGFloat = 3.2 + CGFloat(strobe) * 1.6
                        let coreRect = CGRect(x: cx - coreR, y: domeRect.midY - coreR * 0.7, width: coreR * 2, height: coreR * 2)
                        context.fill(Path(ellipseIn: coreRect), with: .color(Color.white.opacity(0.80 + 0.20 * strobe)))
                    } else {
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
    var onlineTheme: ZeroHUDTheme = .classic

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let angle: Double = {
                switch phase {
                case .online:    return t * 24.0
                case .countdown: return t * 62.0
                case .lockdown:  return t * 105.0
                }
            }()
            let pulse = 0.5 + 0.5 * sin(t * (phase == .lockdown ? 7.0 : (phase == .countdown ? 4.5 : 2.6)))

            let mainColor: Color = {
                switch phase {
                case .online:
                    switch onlineTheme {
                    case .classic:  return ZeroTheme.hazardYellow
                    case .tactical: return ZeroTheme.red
                    case .quantum:  return ZeroTheme.quantumCyan
                    }
                case .countdown: return ZeroTheme.amber
                case .lockdown:  return ZeroTheme.red
                }
            }()
            let ringColor: Color = {
                switch phase {
                case .online:
                    switch onlineTheme {
                    case .classic:  return ZeroTheme.green
                    case .tactical: return ZeroTheme.hazardYellow
                    case .quantum:  return ZeroTheme.quantumPurple
                    }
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

/// Lưới sóng nhịp tim ECG phát sáng rực rỡ theo pha & theme
struct ZeroECGWaveformView: View {
    let phase: ZeroPowerPhase
    var width: CGFloat = 60
    var height: CGFloat = 40
    var onlineTheme: ZeroHUDTheme = .classic

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let waveColor: Color = {
                switch phase {
                case .online:
                    switch onlineTheme {
                    case .classic:  return ZeroTheme.green
                    case .tactical: return ZeroTheme.red
                    case .quantum:  return ZeroTheme.quantumCyan
                    }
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
                    } else if phase == .online && onlineTheme == .quantum {
                        // Sóng lượng tử mượt pha trộn nhịp xung
                        amp = 0.42 * sin((nx * 2.0 + scroll) * .pi * 2.0) + 0.16 * sin((nx * 5.0 - scroll) * .pi * 2.0)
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
        .frame(width: width, height: height)
        .background(Color.black.opacity(0.40))
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(
                    (phase == .online
                        ? (onlineTheme == .tactical ? ZeroTheme.red : (onlineTheme == .quantum ? ZeroTheme.quantumCyan : ZeroTheme.green))
                        : (phase == .countdown ? ZeroTheme.amber : ZeroTheme.red)
                    ).opacity(0.45),
                    lineWidth: 0.9
                )
        )
    }
}
