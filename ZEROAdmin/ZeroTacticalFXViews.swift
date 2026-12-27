import SwiftUI

// MARK: - 1. Khung Giáp Vát Góc 45° (Chamfered Armor Plate — Pure Vector SwiftUI)
/// Luôn dùng `.stroke(...)`, tuyệt đối không dùng `.strokeBorder(...)`.
struct ZeroChamferedShape: Shape {
    var tl: CGFloat = 10
    var tr: CGFloat = 10
    var br: CGFloat = 10
    var bl: CGFloat = 10

    init(cut: CGFloat = 10) {
        self.tl = cut
        self.tr = cut
        self.br = cut
        self.bl = cut
    }

    init(tl: CGFloat = 10, tr: CGFloat = 10, br: CGFloat = 10, bl: CGFloat = 10) {
        self.tl = tl
        self.tr = tr
        self.br = br
        self.bl = bl
    }

    func path(in rect: CGRect) -> Path {
        let minSide = min(rect.width, rect.height) * 0.45
        let cTL = min(tl, minSide)
        let cTR = min(tr, minSide)
        let cBR = min(br, minSide)
        let cBL = min(bl, minSide)

        var p = Path()
        p.move(to: CGPoint(x: rect.minX + cTL, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - cTR, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + cTR))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cBR))
        p.addLine(to: CGPoint(x: rect.maxX - cBR, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + cBL, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - cBL))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cTL))
        p.closeSubpath()
        return p
    }
}

/// Viền giáp vát góc CNC KHÔNG dùng Gaussian blur (0% lag GPU, sắc như thép!)
struct ZeroArmorRimOverlay: View {
    let primary: Color
    var secondary: Color? = nil
    var cut: CGFloat = 10
    var lineWidth: CGFloat = 1.4
    var showInnerBevel: Bool = true
    var showSidePillars: Bool = false
    var pillarColor: Color = ZeroTheme.red
    var showNotchBars: Bool = false

    var body: some View {
        let sec = secondary ?? primary
        let outer = ZeroChamferedShape(cut: cut)

        ZStack {
            // Viền phát sáng mềm không dùng blur (1 nét bán trong suốt rộng hơn 2.5pt)
            outer
                .stroke(
                    LinearGradient(
                        colors: [primary.opacity(0.24), sec.opacity(0.20)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: lineWidth + 2.4
                )

            // Đường viền giáp chính sắc nét
            outer
                .stroke(
                    LinearGradient(
                        colors: [primary, sec],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: lineWidth
                )

            // Rãnh CNC mảnh bên trong
            if showInnerBevel {
                ZeroChamferedShape(cut: max(4, cut - 3))
                    .stroke(primary.opacity(0.22), lineWidth: 0.65)
                    .padding(3.0)
            }

            // Trụ đỏ rực hai bên mép trong (đặc trưng khối [01] Killswitch & Status)
            if showSidePillars {
                HStack {
                    Rectangle()
                        .fill(pillarColor)
                        .frame(width: 2.2)
                        .padding(.vertical, cut + 6)
                    Spacer()
                    Rectangle()
                        .fill(pillarColor.opacity(0.65))
                        .frame(width: 1.4)
                        .padding(.vertical, cut + 8)
                }
                .padding(.horizontal, 1.2)
            }

            // Vạch nhấn kim loại tại đỉnh & đáy
            if showNotchBars {
                VStack {
                    Rectangle()
                        .fill(primary)
                        .frame(width: 48, height: 1.8)
                    Spacer()
                    Rectangle()
                        .fill(sec)
                        .frame(width: 40, height: 1.8)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Dải tiêu đề liền khối trên đỉnh từng khối giáp (có vạch sọc cảnh báo bên phải)
struct ZeroArmorHeaderBar: View {
    let icon: String
    let title: String
    let accent: Color
    var headerBg: Color? = nil
    var rightBadge: String? = nil
    var showHazardTicks: Bool = false
    var hazardFullWidth: Bool = false
    var hazardColor: Color? = nil
    var barHeight: CGFloat = 23

    var body: some View {
        let bgCol = headerBg ?? accent.opacity(0.18)
        let hzCol = hazardColor ?? accent

        ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [bgCol, bgCol.opacity(0.45)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            if hazardFullWidth {
                Canvas(opaque: false, rendersAsynchronously: false) { context, size in
                    var x = size.width * 0.50
                    let step: CGFloat = 11.5
                    let stripeW: CGFloat = 5.4
                    while x < size.width + 14 {
                        var s = Path()
                        s.move(to: CGPoint(x: x, y: size.height))
                        s.addLine(to: CGPoint(x: x + 9, y: 0))
                        s.addLine(to: CGPoint(x: x + 9 + stripeW, y: 0))
                        s.addLine(to: CGPoint(x: x + stripeW, y: size.height))
                        s.closeSubpath()
                        context.fill(s, with: .color(hzCol.opacity(0.82)))
                        x += step
                    }
                }
            } else if showHazardTicks {
                HStack {
                    Spacer()
                    Canvas(opaque: false, rendersAsynchronously: false) { context, size in
                        var x: CGFloat = 0
                        let step: CGFloat = 7.5
                        let stripeW: CGFloat = 3.2
                        while x < size.width + 8 {
                            var s = Path()
                            s.move(to: CGPoint(x: x, y: size.height))
                            s.addLine(to: CGPoint(x: x + 7, y: 0))
                            s.addLine(to: CGPoint(x: x + 7 + stripeW, y: 0))
                            s.addLine(to: CGPoint(x: x + stripeW, y: size.height))
                            s.closeSubpath()
                            context.fill(s, with: .color(hzCol.opacity(0.42)))
                            x += step
                        }
                    }
                    .frame(width: 44, height: barHeight)
                    .padding(.trailing, rightBadge == nil ? 8 : 52)
                }
            }

            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10.2, weight: .bold))
                    .foregroundColor(accent)

                Text(title)
                    .font(.system(size: 9.8, weight: .heavy, design: .monospaced))
                    .tracking(0.4)
                    .foregroundColor(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)

                Spacer(minLength: 4)

                if let badge = rightBadge {
                    Text(badge)
                        .font(.system(size: 8.2, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 1.5)
                        .background(accent.opacity(0.28))
                        .overlay(
                            Rectangle().stroke(accent.opacity(0.85), lineWidth: 0.8)
                        )
                }
            }
            .padding(.horizontal, 10)
        }
        .frame(height: barHeight)
        .overlay(
            Rectangle()
                .fill(accent.opacity(0.42))
                .frame(height: 0.8),
            alignment: .bottom
        )
    }
}

/// Dải băng công nghiệp toàn chiều rộng: sọc hazard vàng/đen 2 đầu + ▼▼▼ TEXT ▼▼▼ (0% CPU!)
struct ZeroHazardChevronBanner: View {
    let text: String
    var primary: Color = ZeroTheme.hazardYellow
    var height: CGFloat = 21
    var isSyncing: Bool = false

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color(red: 22/255, green: 19/255, blue: 12/255))

            // Sọc hazard tĩnh 2 đầu (vẽ 1 lần, 0% CPU)
            Canvas(opaque: false, rendersAsynchronously: false) { context, size in
                let flankW: CGFloat = 34
                let step: CGFloat = 10.0
                let stripeW: CGFloat = 4.8
                var x: CGFloat = -10
                while x < flankW {
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: size.height))
                    p.addLine(to: CGPoint(x: x + 9, y: 0))
                    p.addLine(to: CGPoint(x: x + 9 + stripeW, y: 0))
                    p.addLine(to: CGPoint(x: x + stripeW, y: size.height))
                    p.closeSubpath()
                    context.fill(p, with: .color(primary.opacity(0.75)))
                    x += step
                }
                var rx = size.width - flankW
                while rx < size.width + 10 {
                    var p = Path()
                    p.move(to: CGPoint(x: rx, y: size.height))
                    p.addLine(to: CGPoint(x: rx + 9, y: 0))
                    p.addLine(to: CGPoint(x: rx + 9 + stripeW, y: 0))
                    p.addLine(to: CGPoint(x: rx + stripeW, y: size.height))
                    p.closeSubpath()
                    context.fill(p, with: .color(primary.opacity(0.75)))
                    rx += step
                }
            }

            HStack(spacing: 4) {
                Text("▾▾▾")
                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                    .foregroundColor(primary)
                Text(text)
                    .font(.system(size: 8.8, weight: .heavy, design: .monospaced))
                    .tracking(0.5)
                    .foregroundColor(primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                Text("▾▾▾")
                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                    .foregroundColor(primary)

                if isSyncing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: primary))
                        .scaleEffect(0.55)
                        .frame(width: 12, height: 12)
                }
            }
            .padding(.horizontal, 38)
        }
        .frame(height: height)
        .overlay(
            Rectangle().fill(primary.opacity(0.55)).frame(height: 0.75),
            alignment: .top
        )
        .overlay(
            Rectangle().fill(primary.opacity(0.35)).frame(height: 0.75),
            alignment: .bottom
        )
        .clipped()
    }
}

/// Dải băng cảnh báo sọc chéo chạy mượt bằng CoreAnimation GPU (0% CPU!)
struct ZeroHazardStripeBar: View {
    var height: CGFloat = 7
    var speed: Double = 28.0
    var stripeColor: Color = ZeroTheme.hazardYellow
    var trackColor: Color = Color(red: 10/255, green: 12/255, blue: 16/255)
    var isAnimated: Bool = true

    @State private var shift: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let period: CGFloat = 20.0
            let drawW = geo.size.width + period * 3

            Canvas(opaque: true, rendersAsynchronously: false) { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(trackColor))
                let stripeW: CGFloat = 9.5
                let slant: CGFloat = size.height * 1.15
                var x: CGFloat = -period
                while x < size.width + period {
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
            .frame(width: drawW, height: height)
            .offset(x: -period + shift)
            .onAppear {
                guard isAnimated, speed > 0 else { return }
                let dur = max(0.35, 20.0 / speed)
                withAnimation(.linear(duration: dur).repeatForever(autoreverses: false)) {
                    shift = period
                }
            }
        }
        .frame(height: height)
        .clipped()
    }
}

/// Ngàm góc chữ L sắc nét
struct ZeroHUDCornerBrackets: View {
    let color: Color
    var secondaryColor: Color? = nil
    var length: CGFloat = 10
    var lineWidth: CGFloat = 1.4
    var inset: CGFloat = 4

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

// MARK: - 2. Radar Quân Sự Vàng Xoay Bằng GPU (0% CPU, 60/120fps)
struct ZeroBigRadarBayView: View {
    let accent: Color
    let secondary: Color
    var size: CGFloat = 78

    @State private var rotating: Bool = false

    var body: some View {
        ZStack {
            // Đĩa radar tĩnh vẽ đúng 1 lần (72 vạch chia độ + 4 vòng đồng tâm + tâm ngắm + 3 mục tiêu)
            Canvas(opaque: false, rendersAsynchronously: false) { context, cSize in
                let center = CGPoint(x: cSize.width * 0.5, y: cSize.height * 0.5)
                let outerR = min(cSize.width, cSize.height) * 0.47

                // Nền tối bên trong mặt radar
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [accent.opacity(0.18), Color.black.opacity(0.85)]),
                        center: center,
                        startRadius: 2,
                        endRadius: outerR
                    )
                )

                let rings: [(CGFloat, CGFloat, Double)] = [
                    (1.00, 1.30, 0.90),
                    (0.76, 0.75, 0.44),
                    (0.52, 0.75, 0.36),
                    (0.27, 0.75, 0.30)
                ]
                for (mult, lw, op) in rings {
                    let r = outerR * mult
                    context.stroke(
                        Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                        with: .color(accent.opacity(op)),
                        lineWidth: lw
                    )
                }

                // Trục ngang/dọc & chéo 45°
                var grid = Path()
                grid.move(to: CGPoint(x: center.x - outerR, y: center.y))
                grid.addLine(to: CGPoint(x: center.x + outerR, y: center.y))
                grid.move(to: CGPoint(x: center.x, y: center.y - outerR))
                grid.addLine(to: CGPoint(x: center.x, y: center.y + outerR))
                let d = outerR * 0.707
                grid.move(to: CGPoint(x: center.x - d, y: center.y - d))
                grid.addLine(to: CGPoint(x: center.x + d, y: center.y + d))
                grid.move(to: CGPoint(x: center.x + d, y: center.y - d))
                grid.addLine(to: CGPoint(x: center.x - d, y: center.y + d))
                context.stroke(grid, with: .color(accent.opacity(0.24)), lineWidth: 0.65)

                // 72 vạch chia độ quanh vành ngoài
                var ticks = Path()
                for deg in stride(from: 0, to: 360, by: 5) {
                    let rad = Double(deg) * .pi / 180.0
                    let major = (deg % 30 == 0)
                    let rIn = outerR * (major ? 0.84 : 0.91)
                    ticks.move(to: CGPoint(x: center.x + CGFloat(cos(rad)) * rIn, y: center.y + CGFloat(sin(rad)) * rIn))
                    ticks.addLine(to: CGPoint(x: center.x + CGFloat(cos(rad)) * outerR, y: center.y + CGFloat(sin(rad)) * outerR))
                }
                context.stroke(ticks, with: .color(accent.opacity(0.62)), lineWidth: 0.65)

                // Các điểm tín hiệu radar (blips)
                let blips: [(Double, CGFloat, Color)] = [
                    (-42.0, 0.54, accent),
                    (36.0, 0.66, accent),
                    (145.0, 0.42, secondary)
                ]
                for (deg, dist, col) in blips {
                    let br = deg * .pi / 180.0
                    let bx = center.x + CGFloat(cos(br)) * outerR * dist
                    let by = center.y + CGFloat(sin(br)) * outerR * dist
                    context.stroke(
                        Path(ellipseIn: CGRect(x: bx - 3.6, y: by - 3.6, width: 7.2, height: 7.2)),
                        with: .color(col.opacity(0.55)),
                        lineWidth: 0.8
                    )
                    context.fill(
                        Path(ellipseIn: CGRect(x: bx - 1.5, y: by - 1.5, width: 3.0, height: 3.0)),
                        with: .color(col)
                    )
                }

                // Tâm radar
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - 2.0, y: center.y - 2.0, width: 4.0, height: 4.0)),
                    with: .color(accent)
                )
            }

            // Quạt quét phosphor xoay bằng CoreAnimation GPU (0% CPU!)
            ZStack {
                Circle()
                    .fill(
                        AngularGradient(
                            gradient: Gradient(stops: [
                                .init(color: accent.opacity(0.0), location: 0.0),
                                .init(color: accent.opacity(0.0), location: 0.74),
                                .init(color: accent.opacity(0.18), location: 0.89),
                                .init(color: accent.opacity(0.62), location: 0.995),
                                .init(color: accent.opacity(0.0), location: 1.0)
                            ]),
                            center: .center
                        )
                    )
                    .padding(size * 0.04)

                // Tia kim quét sáng rực ở mép quạt
                GeometryReader { g in
                    let c = CGPoint(x: g.size.width * 0.5, y: g.size.height * 0.5)
                    Path { p in
                        p.move(to: c)
                        p.addLine(to: CGPoint(x: g.size.width * 0.96, y: c.y))
                    }
                    .stroke(accent, lineWidth: 1.4)
                }
            }
            .rotationEffect(.degrees(rotating ? 360 : 0))
            .onAppear {
                withAnimation(.linear(duration: 4.2).repeatForever(autoreverses: false)) {
                    rotating = true
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

// MARK: - 3. Thanh LED Đứng 12 Đoạn Cho Thẻ Status (Thuần Tĩnh — 0% CPU)
struct ZeroVerticalLEDMeter: View {
    let litCount: Int
    let totalCount: Int
    let startColor: Color
    let endColor: Color
    var barHeight: CGFloat = 11

    var body: some View {
        HStack(spacing: 1.7) {
            ForEach(0..<totalCount, id: \.self) { idx in
                let isLit = idx < litCount
                let col = (idx >= totalCount * 2 / 3) ? endColor : startColor
                RoundedRectangle(cornerRadius: 0.8, style: .continuous)
                    .fill(isLit ? col : col.opacity(0.16))
                    .frame(maxWidth: .infinity)
                    .frame(height: barHeight)
            }
        }
        .frame(height: barHeight)
    }
}

// MARK: - 4. Sóng ECG Toàn Chiều Rộng Cuộn Bằng GPU CoreAnimation (0% CPU, 120Hz Smooth!)
struct ZeroFullWidthECGView: View {
    let phase: ZeroPowerPhase
    let waveColor: Color
    var height: CGFloat = 34

    @State private var scrollOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let w = max(60, geo.size.width)
            let h = geo.size.height
            let midY = h * 0.54

            ZStack {
                // Lưới oscilloscope tĩnh
                Canvas(opaque: false, rendersAsynchronously: false) { context, size in
                    var grid = Path()
                    for i in 1..<8 {
                        let gx = size.width * CGFloat(i) / 8.0
                        grid.move(to: CGPoint(x: gx, y: 0))
                        grid.addLine(to: CGPoint(x: gx, y: size.height))
                    }
                    grid.move(to: CGPoint(x: 0, y: size.height * 0.54))
                    grid.addLine(to: CGPoint(x: size.width, y: size.height * 0.54))
                    context.stroke(grid, with: .color(waveColor.opacity(0.20)), lineWidth: 0.65)
                }

                // Đường sóng vẽ sẵn 2 chu kỳ dài 2*w, dịch chuyển mượt hoàn toàn trên GPU
                ecgDoublePath(cycleWidth: w, height: h, midY: midY, flatline: phase == .lockdown)
                    .stroke(waveColor.opacity(0.28), style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 2, height: h, alignment: .leading)
                    .offset(x: scrollOffset)

                ecgDoublePath(cycleWidth: w, height: h, midY: midY, flatline: phase == .lockdown)
                    .stroke(waveColor, style: StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 2, height: h, alignment: .leading)
                    .offset(x: scrollOffset)

                ecgDoublePath(cycleWidth: w, height: h, midY: midY, flatline: phase == .lockdown)
                    .stroke(Color.white.opacity(0.55), style: StrokeStyle(lineWidth: 0.6, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 2, height: h, alignment: .leading)
                    .offset(x: scrollOffset)
            }
            .onAppear {
                scrollOffset = 0
                let dur: Double = phase == .countdown ? 1.8 : 3.2
                withAnimation(.linear(duration: dur).repeatForever(autoreverses: false)) {
                    scrollOffset = -w
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(Color.black.opacity(0.42))
        .clipped()
        .overlay(
            Rectangle().stroke(waveColor.opacity(0.28), lineWidth: 0.7)
        )
    }

    private func ecgDoublePath(cycleWidth w: CGFloat, height h: CGFloat, midY: CGFloat, flatline: Bool) -> Path {
        var path = Path()
        let pulsesPerCycle = 3
        let segW = w / CGFloat(pulsesPerCycle)
        let ampScale = h * 0.42

        path.move(to: CGPoint(x: 0, y: midY))
        for cycle in 0..<2 {
            let baseCycleX = CGFloat(cycle) * w
            for p in 0..<pulsesPerCycle {
                let x0 = baseCycleX + CGFloat(p) * segW
                if flatline {
                    path.addLine(to: CGPoint(x: x0 + segW * 0.44, y: midY))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.48, y: midY - ampScale * 0.16))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.52, y: midY))
                    path.addLine(to: CGPoint(x: x0 + segW, y: midY))
                } else {
                    path.addLine(to: CGPoint(x: x0 + segW * 0.18, y: midY))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.24, y: midY - ampScale * 0.16))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.30, y: midY))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.36, y: midY + ampScale * 0.28))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.44, y: midY - ampScale * 0.94))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.52, y: midY + ampScale * 0.56))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.60, y: midY - ampScale * 0.18))
                    path.addLine(to: CGPoint(x: x0 + segW * 0.68, y: midY))
                    path.addLine(to: CGPoint(x: x0 + segW, y: midY))
                }
            }
        }
        return path
    }
}

// MARK: - 5. Đồ Thị Kép Toàn Chiều Rộng [02] (Tĩnh Sắc Nét + Tia Quét GPU — 0% CPU!)
struct ZeroPanoramicTelemetryChartView: View {
    let primaryColor: Color
    let secondaryColor: Color
    let readoutBadge: String
    var height: CGFloat = 52

    @State private var scanProgress: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topTrailing) {
                Canvas(opaque: false, rendersAsynchronously: false) { context, size in
                    let w = size.width
                    let h = size.height
                    guard w > 30, h > 16 else { return }

                    // Lưới tọa độ sắc
                    var grid = Path()
                    for i in 1..<10 {
                        let gx = w * CGFloat(i) / 10.0
                        grid.move(to: CGPoint(x: gx, y: 0))
                        grid.addLine(to: CGPoint(x: gx, y: h))
                    }
                    for j in 1..<4 {
                        let gy = h * CGFloat(j) / 4.0
                        grid.move(to: CGPoint(x: 0, y: gy))
                        grid.addLine(to: CGPoint(x: w, y: gy))
                    }
                    context.stroke(grid, with: .color(primaryColor.opacity(0.16)), lineWidth: 0.6)

                    // 2 đường sóng thực tế giống hệt ảnh mẫu (đỏ san hô + vàng hổ phách)
                    let redPts: [Double] = [
                        0.18, 0.34, 0.26, 0.18, 0.24, 0.36, 0.22, 0.68, 0.26, 0.18,
                        0.28, 0.42, 0.62, 0.42, 0.24, 0.36, 0.22, 0.46, 0.86, 0.38,
                        0.58, 0.48, 0.28, 0.56, 0.38
                    ]
                    let goldPts: [Double] = [
                        0.14, 0.22, 0.32, 0.24, 0.18, 0.28, 0.34, 0.52, 0.20, 0.26,
                        0.36, 0.48, 0.54, 0.36, 0.20, 0.26, 0.32, 0.38, 0.72, 0.30,
                        0.46, 0.52, 0.34, 0.44, 0.26
                    ]

                    func smoothCurve(_ vals: [Double], closeArea: Bool) -> Path {
                        var p = Path()
                        let count = vals.count
                        let step = w / CGFloat(count - 1)
                        let pts: [CGPoint] = vals.enumerated().map { idx, v in
                            CGPoint(x: CGFloat(idx) * step, y: h * (0.94 - CGFloat(v) * 0.84))
                        }
                        guard let first = pts.first else { return p }
                        if closeArea {
                            p.move(to: CGPoint(x: 0, y: h))
                            p.addLine(to: first)
                        } else {
                            p.move(to: first)
                        }
                        for i in 1..<pts.count {
                            let prev = pts[i - 1]
                            let curr = pts[i]
                            let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                            p.addQuadCurve(to: mid, control: prev)
                        }
                        if let last = pts.last {
                            p.addLine(to: last)
                        }
                        if closeArea {
                            p.addLine(to: CGPoint(x: w, y: h))
                            p.closeSubpath()
                        }
                        return p
                    }

                    let area = smoothCurve(redPts, closeArea: true)
                    context.fill(
                        area,
                        with: .linearGradient(
                            Gradient(colors: [secondaryColor.opacity(0.32), primaryColor.opacity(0.06), Color.clear]),
                            startPoint: CGPoint(x: 0, y: 0),
                            endPoint: CGPoint(x: 0, y: h)
                        )
                    )

                    let goldLine = smoothCurve(goldPts, closeArea: false)
                    context.stroke(goldLine, with: .color(primaryColor.opacity(0.30)), style: StrokeStyle(lineWidth: 3.6, lineCap: .round, lineJoin: .round))
                    context.stroke(goldLine, with: .color(primaryColor), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))

                    let redLine = smoothCurve(redPts, closeArea: false)
                    context.stroke(redLine, with: .color(secondaryColor.opacity(0.35)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
                    context.stroke(redLine, with: .color(secondaryColor), style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
                }

                // Tia quét dọc mảnh chạy mượt bằng GPU
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.clear, primaryColor.opacity(0.42), Color.clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 24, height: geo.size.height)
                    .offset(x: -geo.size.width + scanProgress * (geo.size.width + 24))
                    .allowsHitTesting(false)

                Text(readoutBadge)
                    .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                    .foregroundColor(primaryColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(Color.black.opacity(0.60))
                    .padding(4)
            }
            .onAppear {
                withAnimation(.linear(duration: 4.5).repeatForever(autoreverses: false)) {
                    scanProgress = 1.0
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(Color.black.opacity(0.36))
        .clipped()
        .overlay(
            Rectangle().stroke(primaryColor.opacity(0.28), lineWidth: 0.75)
        )
    }
}

// MARK: - 6. Biểu Tượng Vector Quân Sự Sắc Nét (Không Hộp Bo Tròn)
struct ZeroRadiationEmblemView: View {
    let phase: ZeroPowerPhase
    var size: CGFloat = 50
    var onlineTheme: ZeroHUDTheme = .tactical

    @State private var spinning: Bool = false

    var body: some View {
        let mainColor: Color = (phase == .countdown) ? ZeroTheme.amber : ZeroTheme.red

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [mainColor.opacity(0.30), Color.black.opacity(0.82)],
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.52
                    )
                )
                .frame(width: size, height: size)

            Circle()
                .stroke(mainColor, lineWidth: 1.9)
                .frame(width: size * 0.88, height: size * 0.88)

            Canvas(opaque: false, rendersAsynchronously: false) { context, cSize in
                let center = CGPoint(x: cSize.width * 0.5, y: cSize.height * 0.5)
                let outerR = min(cSize.width, cSize.height) * 0.43
                let innerR = min(cSize.width, cSize.height) * 0.17

                for i in 0..<3 {
                    let startDeg = Double(i) * 120.0 - 90.0 - 28.0
                    let endDeg = startDeg + 56.0
                    var blade = Path()
                    blade.addArc(center: center, radius: outerR, startAngle: .degrees(startDeg), endAngle: .degrees(endDeg), clockwise: false)
                    blade.addArc(center: center, radius: innerR, startAngle: .degrees(endDeg), endAngle: .degrees(startDeg), clockwise: true)
                    blade.closeSubpath()
                    context.fill(blade, with: .color(mainColor))
                }

                let coreR = min(cSize.width, cSize.height) * 0.11
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)),
                    with: .color(mainColor)
                )
            }
            .frame(width: size * 0.78, height: size * 0.78)
            .rotationEffect(.degrees(spinning ? 360 : 0))
            .onAppear {
                let dur: Double = phase == .lockdown ? 3.5 : (phase == .countdown ? 6.0 : 12.0)
                withAnimation(.linear(duration: dur).repeatForever(autoreverses: false)) {
                    spinning = true
                }
            }
        }
        .frame(width: size, height: size)
    }
}

struct ZeroIsometricCubesIcon: View {
    let color: Color
    var size: CGFloat = 32

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: false) { context, cSize in
            let w = cSize.width
            let h = cSize.height
            let r = min(w, h) * 0.21

            func drawCube(cx: CGFloat, cy: CGFloat) {
                let top = Path { p in
                    p.move(to: CGPoint(x: cx, y: cy - r))
                    p.addLine(to: CGPoint(x: cx + r * 0.92, y: cy - r * 0.46))
                    p.addLine(to: CGPoint(x: cx, y: cy + r * 0.08))
                    p.addLine(to: CGPoint(x: cx - r * 0.92, y: cy - r * 0.46))
                    p.closeSubpath()
                }
                let left = Path { p in
                    p.move(to: CGPoint(x: cx - r * 0.92, y: cy - r * 0.46))
                    p.addLine(to: CGPoint(x: cx, y: cy + r * 0.08))
                    p.addLine(to: CGPoint(x: cx, y: cy + r * 1.04))
                    p.addLine(to: CGPoint(x: cx - r * 0.92, y: cy + r * 0.50))
                    p.closeSubpath()
                }
                let right = Path { p in
                    p.move(to: CGPoint(x: cx + r * 0.92, y: cy - r * 0.46))
                    p.addLine(to: CGPoint(x: cx, y: cy + r * 0.08))
                    p.addLine(to: CGPoint(x: cx, y: cy + r * 1.04))
                    p.addLine(to: CGPoint(x: cx + r * 0.92, y: cy + r * 0.50))
                    p.closeSubpath()
                }
                context.fill(top, with: .color(color))
                context.fill(left, with: .color(color.opacity(0.70)))
                context.fill(right, with: .color(color.opacity(0.45)))
                context.stroke(top, with: .color(Color.black.opacity(0.55)), lineWidth: 0.7)
                context.stroke(left, with: .color(Color.black.opacity(0.55)), lineWidth: 0.7)
                context.stroke(right, with: .color(Color.black.opacity(0.55)), lineWidth: 0.7)
            }

            drawCube(cx: w * 0.50, cy: h * 0.28)
            drawCube(cx: w * 0.30, cy: h * 0.63)
            drawCube(cx: w * 0.70, cy: h * 0.63)
        }
        .frame(width: size, height: size)
    }
}

struct ZeroGearLockIcon: View {
    let color: Color
    var size: CGFloat = 34

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: size * 0.80, weight: .bold))
                .foregroundColor(color)
                .offset(x: -3, y: -3)

            ZStack {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(ZeroTheme.bgArmorDeep)
                    .frame(width: size * 0.44, height: size * 0.44)
                Image(systemName: "lock.fill")
                    .font(.system(size: size * 0.34, weight: .heavy))
                    .foregroundColor(color)
            }
            .offset(x: 2, y: 1)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 7. Hình Lục Giác & Phụ Kiện Cho Identity Vault / Killswitch
struct ZeroHexagonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5
        var path = Path()
        for i in 0..<6 {
            let deg = Double(i) * 60.0 - 30.0
            let rad = deg * .pi / 180.0
            let pt = CGPoint(x: cx + CGFloat(cos(rad)) * r, y: cy + CGFloat(sin(rad)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

struct ZeroHexAvatarView: View {
    let initials: String
    let accent: Color
    var secondaryAccent: Color? = nil
    var size: CGFloat = 36
    var showRadarRing: Bool = false

    @State private var ringSpin: Bool = false

    var body: some View {
        ZStack {
            if showRadarRing {
                Circle()
                    .stroke(accent.opacity(0.68), style: StrokeStyle(lineWidth: 1.3, dash: [7, 4]))
                    .frame(width: size + 14, height: size + 14)
                    .rotationEffect(.degrees(ringSpin ? 360 : 0))
                    .onAppear {
                        withAnimation(.linear(duration: 9.0).repeatForever(autoreverses: false)) {
                            ringSpin = true
                        }
                    }
            }

            ZeroHexagonShape()
                .fill(
                    RadialGradient(
                        colors: [accent.opacity(0.28), ZeroTheme.bgAvatar],
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.65
                    )
                )
                .frame(width: size, height: size)

            ZeroHexagonShape()
                .stroke(accent, lineWidth: showRadarRing ? 1.8 : 1.3)
                .frame(width: size, height: size)

            Text(initials)
                .font(.system(size: size * 0.34, weight: .heavy, design: .monospaced))
                .foregroundColor(ZeroTheme.textWhite)
        }
        .frame(width: showRadarRing ? size + 16 : size, height: showRadarRing ? size + 16 : size)
    }
}

/// Nền kính tĩnh siêu nhẹ (KHÔNG TimelineView, KHÔNG lag)
struct ZeroTacticalGlassBackdrop: View {
    let accent: Color
    let secondaryAccent: Color
    var showCircuit: Bool = false
    var radialOrigin: UnitPoint = UnitPoint(x: 0.2, y: 0.3)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [ZeroTheme.bgInner, ZeroTheme.bgArmorDeep],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [accent.opacity(0.20), secondaryAccent.opacity(0.06), Color.clear],
                center: radialOrigin,
                startRadius: 4,
                endRadius: 210
            )
        }
        .allowsHitTesting(false)
    }
}

/// Lớp nền kính tĩnh + sóng nhẹ cho màn hình Killswitch (tối ưu 0% lag)
struct ZeroCinemaHUDGlassLayer: View {
    let accent: Color
    let secondaryAccent: Color
    let waveOriginX: CGFloat
    let isFastPulse: Bool

    var body: some View {
        ZStack {
            RadialGradient(
                gradient: Gradient(colors: [
                    accent.opacity(0.28),
                    accent.opacity(0.10),
                    Color(red: 11/255, green: 11/255, blue: 14/255)
                ]),
                center: UnitPoint(x: waveOriginX, y: 0.5),
                startRadius: 6,
                endRadius: 210
            )

            Canvas(opaque: false, rendersAsynchronously: false) { context, size in
                let w = size.width
                let h = size.height
                var diagPath = Path()
                let step: CGFloat = 10.0
                var x: CGFloat = -h
                while x < w + h {
                    diagPath.move(to: CGPoint(x: x, y: h))
                    diagPath.addLine(to: CGPoint(x: x + h * 0.72, y: 0))
                    x += step
                }
                context.stroke(diagPath, with: .color(accent.opacity(0.055)), lineWidth: 0.9)

                let center = CGPoint(x: w * waveOriginX, y: h * 0.5)
                let maxR = max(w, h) * 0.54
                for idx in 1...3 {
                    let radius = maxR * CGFloat(idx) / 3.0
                    context.stroke(
                        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                        with: .color(accent.opacity(0.20 / Double(idx))),
                        lineWidth: 1.0
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

struct ZeroDoubleNeonBezelOverlay: View {
    let accent: Color
    let barAccent: Color
    let pulse: Double
    var cornerRadius: CGFloat = 13
    var bracketWidth: CGFloat = 1.6
    var showPlasmaBars: Bool = true

    var body: some View {
        let cut = max(8, cornerRadius - 2)
        ZStack {
            ZeroChamferedShape(cut: cut)
                .stroke(accent.opacity(0.85 + 0.15 * pulse), lineWidth: 1.5)

            ZeroChamferedShape(cut: max(5, cut - 3))
                .stroke(barAccent.opacity(0.28), lineWidth: 0.8)
                .padding(3.2)

            if showPlasmaBars {
                VStack {
                    Capsule().fill(barAccent).frame(width: 90, height: 2.2)
                    Spacer()
                    Capsule().fill(accent).frame(width: 68, height: 2.0)
                }
                .padding(.vertical, 0.5)
            }
        }
        .allowsHitTesting(false)
    }
}

struct ZeroSirenBeaconView: View {
    let accent: Color
    let isAlertMode: Bool
    var size: CGFloat = 46

    @State private var pulseOn: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [accent.opacity(pulseOn ? 0.55 : 0.20), Color.clear],
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.55
                    )
                )

            Image(systemName: isAlertMode ? "light.beacon.max.fill" : "bolt.circle.fill")
                .font(.system(size: size * 0.52, weight: .bold))
                .foregroundColor(accent)
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeInOut(duration: isAlertMode ? 0.65 : 1.2).repeatForever(autoreverses: true)) {
                pulseOn = true
            }
        }
        .allowsHitTesting(false)
    }
}

struct ZeroEnergyArcFlank: View {
    let accent: Color
    let pulse: Double

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: false) { context, size in
            let cy = size.height * 0.5
            let r1 = size.height * 0.58
            var arc = Path()
            arc.addArc(center: CGPoint(x: r1 + 6, y: cy), radius: r1, startAngle: .degrees(148), endAngle: .degrees(212), clockwise: false)
            context.stroke(arc, with: .color(accent.opacity(0.75)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
        }
        .frame(width: 24)
        .allowsHitTesting(false)
    }
}

struct ZeroECGWaveformView: View {
    let phase: ZeroPowerPhase
    var width: CGFloat = 60
    var height: CGFloat = 40
    var onlineTheme: ZeroHUDTheme = .tactical

    var body: some View {
        let waveColor: Color = {
            switch phase {
            case .online:    return ZeroTheme.green
            case .countdown: return ZeroTheme.amber
            case .lockdown:  return ZeroTheme.red
            }
        }()
        ZeroFullWidthECGView(phase: phase, waveColor: waveColor, height: height)
            .frame(width: width)
    }
}
