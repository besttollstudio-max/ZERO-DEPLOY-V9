import SwiftUI

// MARK: - 1. Khung Giáp Vát Góc 45° (Chamfered Armor Plate Shape — Thuần Vector SwiftUI)
/// Chú ý: Shape (không phải InsettableShape) — luôn dùng `.stroke(...)`, không dùng `.strokeBorder(...)`.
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
        let w = rect.width
        let h = rect.height
        let minSide = min(w, h) * 0.45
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

/// Dải tiêu đề liền khối nằm trên đỉnh khung giáp (có vát chéo 45° + vạch sọc cảnh báo bên phải)
struct ZeroArmorHeaderBar: View {
    let icon: String
    let title: String
    let accent: Color
    var rightBadge: String? = nil
    var showHazardTicks: Bool = false
    var hazardFullWidth: Bool = false
    var tintOpacity: Double = 0.22
    var barHeight: CGFloat = 23

    var body: some View {
        ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            accent.opacity(tintOpacity),
                            accent.opacity(tintOpacity * 0.35)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            if hazardFullWidth {
                GeometryReader { geo in
                    Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                        let startX = size.width * 0.48
                        var x = startX
                        let step: CGFloat = 11
                        let stripeW: CGFloat = 5.0
                        while x < size.width + 12 {
                            var s = Path()
                            s.move(to: CGPoint(x: x, y: size.height))
                            s.addLine(to: CGPoint(x: x + 9, y: 0))
                            s.addLine(to: CGPoint(x: x + 9 + stripeW, y: 0))
                            s.addLine(to: CGPoint(x: x + stripeW, y: size.height))
                            s.closeSubpath()
                            context.fill(s, with: .color(accent.opacity(0.45)))
                            x += step
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
            } else if showHazardTicks {
                HStack {
                    Spacer()
                    Canvas(opaque: false, rendersAsynchronously: true) { context, size in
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
                            context.fill(s, with: .color(accent.opacity(0.38)))
                            x += step
                        }
                    }
                    .frame(width: 44, height: barHeight)
                    .padding(.trailing, rightBadge == nil ? 8 : 54)
                }
            }

            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 9.8, weight: .heavy))
                    .foregroundColor(accent)
                    .shadow(color: accent.opacity(0.75), radius: 3)

                Text(title)
                    .font(.system(size: 9.4, weight: .heavy, design: .monospaced))
                    .tracking(0.45)
                    .foregroundColor(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)

                Spacer(minLength: 4)

                if let badge = rightBadge {
                    Text(badge)
                        .font(.system(size: 8.4, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(accent.opacity(0.28))
                        .clipShape(ZeroChamferedShape(cut: 3))
                        .overlay(
                            ZeroChamferedShape(cut: 3)
                                .stroke(accent.opacity(0.82), lineWidth: 0.8)
                        )
                }
            }
            .padding(.horizontal, 10)
        }
        .frame(height: barHeight)
        .overlay(
            Rectangle()
                .fill(accent.opacity(0.55))
                .frame(height: 0.9),
            alignment: .bottom
        )
    }
}

/// Viền giáp vát đôi phát sáng Neon (Double Bevel Chamfered Armor Rim — không dùng RoundedRectangle!)
struct ZeroArmorRimOverlay: View {
    let primary: Color
    var secondary: Color? = nil
    var cut: CGFloat = 10
    var lineWidth: CGFloat = 1.4
    var showLeftPillar: Bool = false
    var pillarColor: Color? = nil
    var glowStrength: Double = 0.42
    var showCornerTicks: Bool = true

    var body: some View {
        let sec = secondary ?? primary
        let shape = ZeroChamferedShape(cut: cut)

        ZStack {
            // Quầng viền Neon ngoài (glow halo)
            shape
                .stroke(
                    LinearGradient(
                        colors: [primary.opacity(glowStrength), sec.opacity(glowStrength)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: lineWidth + 2.6
                )
                .blur(radius: 2.2)

            // Đường viền giáp chính sắc nét
            shape
                .stroke(
                    LinearGradient(
                        colors: [primary.opacity(0.95), sec.opacity(0.82)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: lineWidth
                )

            // Đường rãnh mảnh phía trong tạo độ dày CNC titanium
            ZeroChamferedShape(cut: max(5, cut - 3))
                .stroke(primary.opacity(0.26), lineWidth: 0.7)
                .padding(3.2)

            // Thanh trụ năng lượng đứng bên mép trái (giống phim quân sự)
            if showLeftPillar {
                HStack {
                    Rectangle()
                        .fill(pillarColor ?? sec)
                        .frame(width: 2.8)
                        .padding(.vertical, cut + 4)
                        .shadow(color: (pillarColor ?? sec).opacity(0.85), radius: 4)
                    Spacer()
                }
            }

            // Vạch khía kim loại tại đỉnh & đáy khung
            if showCornerTicks {
                VStack {
                    HStack(spacing: 3) {
                        Capsule().fill(primary.opacity(0.9)).frame(width: 28, height: 1.8)
                        Capsule().fill(sec.opacity(0.75)).frame(width: 8, height: 1.8)
                    }
                    .shadow(color: primary.opacity(0.85), radius: 3)
                    Spacer()
                    HStack(spacing: 3) {
                        Capsule().fill(sec.opacity(0.75)).frame(width: 10, height: 1.6)
                        Capsule().fill(primary.opacity(0.85)).frame(width: 34, height: 1.6)
                    }
                    .shadow(color: sec.opacity(0.75), radius: 3)
                }
                .padding(.vertical, -0.5)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 2. Dải Băng Cảnh Báo Sọc Chéo & Banner Phân Khu Công Nghiệp
struct ZeroHazardStripeBar: View {
    var height: CGFloat = 7
    var speed: Double = 28.0
    var stripeColor: Color = ZeroTheme.hazardYellow
    var trackColor: Color = Color(red: 10/255, green: 12/255, blue: 16/255)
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

/// Dải băng công nghiệp toàn chiều rộng: sọc chéo 2 đầu + mũi tên cảnh báo ▼▼▼ + nút đồng bộ gọn
struct ZeroHazardChevronBanner: View {
    let text: String
    let primary: Color
    let secondary: Color
    var height: CGFloat = 22
    var showSyncButton: Bool = false
    var isSyncing: Bool = false
    var onSync: (() -> Void)? = nil

    var body: some View {
        ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            ZeroTheme.bgArmorDeep,
                            primary.opacity(0.14),
                            ZeroTheme.bgArmorDeep
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // Sọc hazard chéo flanking 2 mép trái/phải
            Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                let flankW: CGFloat = 38
                let step: CGFloat = 9.5
                let stripeW: CGFloat = 4.6
                // Left flank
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
                // Right flank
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
                if !showSyncButton {
                    Spacer(minLength: 40)
                } else {
                    Spacer().frame(width: 40)
                }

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

                Spacer(minLength: 2)

                if showSyncButton, let syncAction = onSync {
                    Button(action: syncAction) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 9.5, weight: .heavy))
                            .foregroundColor(ZeroTheme.textWhite)
                            .rotationEffect(.degrees(isSyncing ? 360 : 0))
                            .animation(
                                isSyncing
                                    ? .linear(duration: 0.7).repeatForever(autoreverses: false)
                                    : .default,
                                value: isSyncing
                            )
                            .frame(width: 22, height: 18)
                            .background(ZeroTheme.bgArmorDeep.opacity(0.92))
                            .clipShape(ZeroChamferedShape(cut: 3))
                            .overlay(
                                ZeroChamferedShape(cut: 3)
                                    .stroke(primary.opacity(0.9), lineWidth: 0.9)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 4)
                } else {
                    Spacer().frame(width: 40)
                }
            }
        }
        .frame(height: height)
        .overlay(
            Rectangle().fill(primary.opacity(0.65)).frame(height: 0.8),
            alignment: .top
        )
        .overlay(
            Rectangle().fill(secondary.opacity(0.45)).frame(height: 0.8),
            alignment: .bottom
        )
        .clipped()
    }
}

/// Ngàm góc chữ L sắc nét (giữ tương thích cho các khối HUD con & Killswitch)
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

// MARK: - 3. Radar Lớn Phosphor Sweep (84pt) & Neural Constellation
struct ZeroBigRadarBayView: View {
    let accent: Color
    let secondary: Color
    var size: CGFloat = 78
    var speed: Double = 72.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let angle = (t * speed).truncatingRemainder(dividingBy: 360.0)
            let blipPulse = 0.55 + 0.45 * sin(t * 5.0)

            ZStack {
                // Soft background bloom
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                accent.opacity(0.24),
                                accent.opacity(0.05),
                                Color.black.opacity(0.72)
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: size * 0.50
                        )
                    )

                // Phosphor angular gradient sweep cone
                Circle()
                    .fill(
                        AngularGradient(
                            gradient: Gradient(stops: [
                                .init(color: accent.opacity(0.0), location: 0.0),
                                .init(color: accent.opacity(0.0), location: 0.72),
                                .init(color: accent.opacity(0.18), location: 0.88),
                                .init(color: accent.opacity(0.62), location: 0.99),
                                .init(color: accent.opacity(0.0), location: 1.0)
                            ]),
                            center: .center
                        )
                    )
                    .padding(size * 0.06)
                    .rotationEffect(.degrees(angle - 90.0))

                // Precision degree ring, crosshairs, grids & leading beam
                Canvas(opaque: false, rendersAsynchronously: true) { context, cSize in
                    let center = CGPoint(x: cSize.width * 0.5, y: cSize.height * 0.5)
                    let outerR = min(cSize.width, cSize.height) * 0.46

                    // Concentric circles
                    let rings: [(CGFloat, CGFloat, Double)] = [
                        (1.0, 1.35, 0.85),
                        (0.78, 0.75, 0.42),
                        (0.54, 0.75, 0.35),
                        (0.28, 0.75, 0.30)
                    ]
                    for (mult, lw, op) in rings {
                        let r = outerR * mult
                        context.stroke(
                            Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                            with: .color(accent.opacity(op)),
                            lineWidth: lw
                        )
                    }

                    // Crosshair + diagonals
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
                    context.stroke(grid, with: .color(accent.opacity(0.22)), lineWidth: 0.65)

                    // 72 fine degree ticks
                    var ticks = Path()
                    for deg in stride(from: 0, to: 360, by: 5) {
                        let rad = Double(deg) * .pi / 180.0
                        let major = (deg % 30 == 0)
                        let rIn = outerR * (major ? 0.84 : 0.91)
                        ticks.move(to: CGPoint(x: center.x + CGFloat(cos(rad)) * rIn, y: center.y + CGFloat(sin(rad)) * rIn))
                        ticks.addLine(to: CGPoint(x: center.x + CGFloat(cos(rad)) * outerR, y: center.y + CGFloat(sin(rad)) * outerR))
                    }
                    context.stroke(ticks, with: .color(accent.opacity(0.60)), lineWidth: 0.65)

                    // Leading phosphor needle
                    let rad = (angle - 90.0) * .pi / 180.0
                    var needle = Path()
                    needle.move(to: center)
                    needle.addLine(to: CGPoint(
                        x: center.x + CGFloat(cos(rad)) * outerR * 0.96,
                        y: center.y + CGFloat(sin(rad)) * outerR * 0.96
                    ))
                    context.stroke(needle, with: .color(ZeroTheme.textWhite.opacity(0.85)), lineWidth: 1.5)

                    // Two tactical blips
                    let blips: [(Double, CGFloat, Color)] = [
                        (angle - 118.0, 0.56, secondary),
                        (angle - 210.0, 0.72, accent)
                    ]
                    for (deg, dist, col) in blips {
                        let br = deg * .pi / 180.0
                        let bx = center.x + CGFloat(cos(br)) * outerR * dist
                        let by = center.y + CGFloat(sin(br)) * outerR * dist
                        context.fill(
                            Path(ellipseIn: CGRect(x: bx - 4.0, y: by - 4.0, width: 8.0, height: 8.0)),
                            with: .color(col.opacity(0.28 * blipPulse))
                        )
                        context.fill(
                            Path(ellipseIn: CGRect(x: bx - 1.9, y: by - 1.9, width: 3.8, height: 3.8)),
                            with: .color(col.opacity(0.95))
                        )
                    }

                    // Center core
                    context.fill(
                        Path(ellipseIn: CGRect(x: center.x - 2.3, y: center.y - 2.3, width: 4.6, height: 4.6)),
                        with: .color(accent)
                    )
                }
            }
        }
        .frame(width: size, height: size)
        .shadow(color: accent.opacity(0.32), radius: 7)
        .allowsHitTesting(false)
    }
}

/// Radar mini giữ tương thích
struct ZeroTacticalRadarView: View {
    let accent: Color
    var secondary: Color? = nil
    var size: CGFloat = 58
    var speed: Double = 68.0
    var showTicks: Bool = true

    var body: some View {
        ZeroBigRadarBayView(
            accent: accent,
            secondary: secondary ?? accent,
            size: size,
            speed: speed
        )
    }
}

/// Mạng nơ-ron kết nối cho giao diện QUANTUM (góc trái Logo Bay)
struct ZeroQuantumConstellationView: View {
    let primary: Color
    let secondary: Color

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            let w = size.width
            let h = size.height
            let pts: [CGPoint] = [
                CGPoint(x: w * 0.06, y: h * 0.22),
                CGPoint(x: w * 0.14, y: h * 0.42),
                CGPoint(x: w * 0.05, y: h * 0.68),
                CGPoint(x: w * 0.20, y: h * 0.18),
                CGPoint(x: w * 0.22, y: h * 0.62),
                CGPoint(x: w * 0.14, y: h * 0.85)
            ]
            let edges = [(0,1),(0,3),(1,2),(1,3),(1,4),(2,5),(4,5),(3,4)]
            var mesh = Path()
            for (a, b) in edges {
                mesh.move(to: pts[a])
                mesh.addLine(to: pts[b])
            }
            context.stroke(mesh, with: .color(primary.opacity(0.22)), lineWidth: 0.7)
            for (i, pt) in pts.enumerated() {
                let col = i % 2 == 0 ? primary : secondary
                context.fill(
                    Path(ellipseIn: CGRect(x: pt.x - 1.9, y: pt.y - 1.9, width: 3.8, height: 3.8)),
                    with: .color(col.opacity(0.65))
                )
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
                context.fill(Path(ellipseIn: r), with: .color(col.opacity(opacity * 1.8)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Vòng ngắm lượng tử xoay 2 chiều
struct ZeroQuantumReticleView: View {
    let primary: Color
    let secondary: Color
    var size: CGFloat = 68

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let outerAngle = (t * 42.0).truncatingRemainder(dividingBy: 360.0)
            let innerAngle = (-t * 68.0).truncatingRemainder(dividingBy: 360.0)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [primary.opacity(0.22), secondary.opacity(0.08), Color.clear],
                            center: .center,
                            startRadius: 2,
                            endRadius: size * 0.55
                        )
                    )
                    .frame(width: size, height: size)

                Circle()
                    .stroke(primary.opacity(0.85), style: StrokeStyle(lineWidth: 1.6, dash: [8, 4]))
                    .frame(width: size * 0.94, height: size * 0.94)
                    .rotationEffect(.degrees(outerAngle))

                Circle()
                    .stroke(secondary.opacity(0.88), style: StrokeStyle(lineWidth: 1.5, dash: [14, 7]))
                    .frame(width: size * 0.68, height: size * 0.68)
                    .rotationEffect(.degrees(innerAngle))

                Circle()
                    .stroke(primary.opacity(0.45), lineWidth: 0.9)
                    .frame(width: size * 0.40, height: size * 0.40)

                Circle()
                    .fill(ZeroTheme.textWhite)
                    .frame(width: 4, height: 4)
                    .shadow(color: primary, radius: 5)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: primary.opacity(0.35), radius: 6)
        .allowsHitTesting(false)
    }
}

/// Tâm ngắm nhỏ 2 bên logo Classic
struct ZeroCrosshairMiniView: View {
    let color: Color
    var size: CGFloat = 22

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, cSize in
            let cx = cSize.width * 0.5
            let cy = cSize.height * 0.5
            let r = min(cx, cy) * 0.62
            context.stroke(
                Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                with: .color(color.opacity(0.85)),
                lineWidth: 1.15
            )
            context.stroke(
                Path(ellipseIn: CGRect(x: cx - r * 0.42, y: cy - r * 0.42, width: r * 0.84, height: r * 0.84)),
                with: .color(color.opacity(0.55)),
                lineWidth: 0.8
            )
            var lines = Path()
            lines.move(to: CGPoint(x: cx - r * 1.48, y: cy))
            lines.addLine(to: CGPoint(x: cx + r * 1.48, y: cy))
            lines.move(to: CGPoint(x: cx, y: cy - r * 1.48))
            lines.addLine(to: CGPoint(x: cx, y: cy + r * 1.48))
            context.stroke(lines, with: .color(color.opacity(0.70)), lineWidth: 0.9)
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

// MARK: - 4. Thanh LED Đứng Rực Sáng & Sóng Quang Phổ Cho Status Deck
struct ZeroVerticalLEDMeter: View {
    let litCount: Int
    let totalCount: Int
    let startColor: Color
    let endColor: Color
    var barHeight: CGFloat = 11
    var isStandbyPulse: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: isStandbyPulse ? 1.0 / 12.0 : 1.0)) { timeline in
            let pulse = isStandbyPulse
                ? (0.45 + 0.55 * sin(timeline.date.timeIntervalSinceReferenceDate * 3.2))
                : 1.0

            HStack(spacing: 2.0) {
                ForEach(0..<totalCount, id: \.self) { idx in
                    let isLit = idx < litCount
                    let useEnd = idx >= totalCount / 2
                    let col = useEnd ? endColor : startColor

                    RoundedRectangle(cornerRadius: 1.0, style: .continuous)
                        .fill(isLit ? col.opacity(isStandbyPulse ? pulse : 1.0) : col.opacity(0.14))
                        .frame(maxWidth: .infinity)
                        .frame(height: barHeight)
                        .shadow(color: isLit ? col.opacity(0.55 * (isStandbyPulse ? pulse : 1.0)) : .clear, radius: 2.5)
                }
            }
            .frame(height: barHeight)
        }
    }
}

/// Cột quang phổ động cho Quantum Status & Telemetry
struct ZeroSpectrumBarsView: View {
    let primary: Color
    let secondary: Color
    var barCount: Int = 12
    var height: CGFloat = 15

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 1.6) {
                ForEach(0..<barCount, id: \.self) { idx in
                    let wave = 0.35 + 0.65 * abs(sin(t * 2.4 + Double(idx) * 0.72))
                    RoundedRectangle(cornerRadius: 0.8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [primary, secondary],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: max(2.5, height * CGFloat(wave)))
                }
            }
            .frame(height: height, alignment: .bottom)
        }
    }
}

/// Wrapper thanh chỉ số Status giữ tương thích
struct ZeroStatusMeterBar: View {
    let theme: ZeroHUDTheme
    let fillFraction: Double
    let primaryColor: Color
    let secondaryColor: Color

    var body: some View {
        let clamped = min(1.0, max(0.08, fillFraction))
        if theme == .tactical {
            ZeroVerticalLEDMeter(
                litCount: max(2, Int(round(clamped * 10.0))),
                totalCount: 10,
                startColor: primaryColor,
                endColor: secondaryColor,
                barHeight: 11,
                isStandbyPulse: fillFraction < 0.30
            )
        } else if theme == .quantum {
            ZeroSpectrumBarsView(
                primary: primaryColor,
                secondary: secondaryColor,
                barCount: 11,
                height: 11
            )
        } else {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(primaryColor.opacity(0.18))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [primaryColor, secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * CGFloat(clamped)))
                        .shadow(color: primaryColor.opacity(0.70), radius: 3)
                }
            }
            .frame(height: 3.6)
        }
    }
}

// MARK: - 5. Sóng ECG Toàn Chiều Rộng ([01]) & Đồ Thị Kép Toàn Chiều Rộng ([02])
struct ZeroFullWidthECGView: View {
    let phase: ZeroPowerPhase
    let waveColor: Color
    var secondaryColor: Color? = nil
    var height: CGFloat = 34
    var isQuantumSine: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let secCol = secondaryColor ?? waveColor

            Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                let w = size.width
                let h = size.height
                guard w > 20, h > 10 else { return }
                let midY = h * 0.54

                // Crisp oscilloscope grid
                var grid = Path()
                for i in 1..<7 {
                    let gx = w * CGFloat(i) / 7.0
                    grid.move(to: CGPoint(x: gx, y: 0))
                    grid.addLine(to: CGPoint(x: gx, y: h))
                }
                grid.move(to: CGPoint(x: 0, y: midY))
                grid.addLine(to: CGPoint(x: w, y: midY))
                context.stroke(grid, with: .color(waveColor.opacity(0.20)), lineWidth: 0.65)

                let speed = phase == .countdown ? 1.25 : (phase == .online ? 0.62 : 0.45)
                let scroll = (t * speed).truncatingRemainder(dividingBy: 1.0)
                let samples = 96
                var wave = Path()
                var lastY = midY

                for i in 0...samples {
                    let nx = Double(i) / Double(samples)
                    let px = CGFloat(nx) * w

                    let amp: Double
                    if phase == .lockdown {
                        let u = (nx + scroll).truncatingRemainder(dividingBy: 1.0)
                        amp = (u > 0.45 && u < 0.50) ? sin((u - 0.45) / 0.05 * .pi) * 0.16 : 0.0
                    } else if isQuantumSine && phase == .online {
                        amp = 0.62 * sin((nx * 3.0 + scroll) * .pi * 2.0)
                    } else {
                        // 3 realistic cardiac QRS pulses across full width
                        let u = ((nx * 2.8) + scroll * 2.0).truncatingRemainder(dividingBy: 1.0)
                        if u > 0.12 && u < 0.22 {
                            amp = 0.22 * sin((u - 0.12) / 0.10 * .pi)
                        } else if u >= 0.30 && u < 0.36 {
                            amp = -0.32 * sin((u - 0.30) / 0.06 * .pi)
                        } else if u >= 0.36 && u < 0.44 {
                            amp = 0.96 * sin((u - 0.36) / 0.08 * .pi)
                        } else if u >= 0.44 && u < 0.51 {
                            amp = -0.58 * sin((u - 0.44) / 0.07 * .pi)
                        } else if u >= 0.58 && u < 0.72 {
                            amp = 0.30 * sin((u - 0.58) / 0.14 * .pi)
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
                    lastY = py
                }

                // Multi-layer neon phosphor bloom
                context.stroke(wave, with: .color(waveColor.opacity(0.28)), style: StrokeStyle(lineWidth: 7.0, lineCap: .round, lineJoin: .round))
                context.stroke(wave, with: .color(waveColor.opacity(0.60)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round, lineJoin: .round))
                context.stroke(wave, with: .color(secCol), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
                context.stroke(wave, with: .color(Color.white.opacity(0.72)), style: StrokeStyle(lineWidth: 0.75, lineCap: .round, lineJoin: .round))

                // Glowing phosphor lead dot on right tip
                context.fill(
                    Path(ellipseIn: CGRect(x: w - 5.5, y: lastY - 4.0, width: 8.0, height: 8.0)),
                    with: .color(waveColor.opacity(0.45))
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: w - 3.2, y: lastY - 1.9, width: 3.8, height: 3.8)),
                    with: .color(ZeroTheme.textWhite)
                )
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(Color.black.opacity(0.38))
        .overlay(
            Rectangle()
                .stroke(waveColor.opacity(0.28), lineWidth: 0.7)
        )
    }
}

/// Đồ thị sóng đôi toàn chiều rộng cho khối [02] GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY
struct ZeroPanoramicTelemetryChartView: View {
    let theme: ZeroHUDTheme
    let primaryColor: Color
    let secondaryColor: Color
    let readoutBadge: String
    var height: CGFloat = 52
    var isAlert: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let scroll = t * (isAlert ? 1.1 : 0.48)

            ZStack(alignment: .topTrailing) {
                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    let w = size.width
                    let h = size.height
                    guard w > 30, h > 16 else { return }

                    // Crisp cockpit grid
                    var grid = Path()
                    for i in 1..<8 {
                        let gx = w * CGFloat(i) / 8.0
                        grid.move(to: CGPoint(x: gx, y: 0))
                        grid.addLine(to: CGPoint(x: gx, y: h))
                    }
                    for j in 1..<3 {
                        let gy = h * CGFloat(j) / 3.0
                        grid.move(to: CGPoint(x: 0, y: gy))
                        grid.addLine(to: CGPoint(x: w, y: gy))
                    }
                    context.stroke(grid, with: .color(primaryColor.opacity(0.16)), lineWidth: 0.65)

                    let samples = 72
                    var line1 = Path()
                    var area1 = Path()
                    var line2 = Path()
                    var peakPt = CGPoint.zero
                    var minY: CGFloat = h

                    for i in 0...samples {
                        let nx = Double(i) / Double(samples)
                        let px = CGFloat(nx) * w

                        let v1 = 0.50
                            + 0.24 * sin(nx * 13.0 + scroll * 1.4)
                            + 0.16 * cos(nx * 25.0 - scroll * 1.9)
                            + 0.08 * sin(nx * 5.2 + scroll * 0.7)
                        let py1 = h * (0.90 - CGFloat(min(0.95, max(0.08, v1))) * 0.78)

                        let v2 = 0.42
                            + 0.20 * cos(nx * 11.0 + scroll * 1.0)
                            + 0.14 * sin(nx * 21.0 + scroll * 1.5)
                        let py2 = h * (0.92 - CGFloat(min(0.92, max(0.08, v2))) * 0.74)

                        let pt1 = CGPoint(x: px, y: py1)
                        if i == 0 {
                            line1.move(to: pt1)
                            area1.move(to: CGPoint(x: px, y: h))
                            area1.addLine(to: pt1)
                            line2.move(to: CGPoint(x: px, y: py2))
                        } else {
                            line1.addLine(to: pt1)
                            area1.addLine(to: pt1)
                            line2.addLine(to: CGPoint(x: px, y: py2))
                        }
                        if py1 < minY {
                            minY = py1
                            peakPt = pt1
                        }
                    }
                    area1.addLine(to: CGPoint(x: w, y: h))
                    area1.closeSubpath()

                    // Translucent vertical gradient fill under primary curve
                    context.fill(
                        area1,
                        with: .linearGradient(
                            Gradient(colors: [primaryColor.opacity(0.32), secondaryColor.opacity(0.04)]),
                            startPoint: CGPoint(x: 0, y: 0),
                            endPoint: CGPoint(x: 0, y: h)
                        )
                    )

                    // Secondary glowing curve
                    context.stroke(line2, with: .color(secondaryColor.opacity(0.32)), style: StrokeStyle(lineWidth: 4.0, lineCap: .round, lineJoin: .round))
                    context.stroke(line2, with: .color(secondaryColor.opacity(0.92)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))

                    // Primary glowing curve
                    context.stroke(line1, with: .color(primaryColor.opacity(0.38)), style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round))
                    context.stroke(line1, with: .color(primaryColor), style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round))
                    context.stroke(line1, with: .color(Color.white.opacity(0.65)), style: StrokeStyle(lineWidth: 0.65, lineCap: .round, lineJoin: .round))

                    // Glowing vertical crosshair on highest crest
                    var cursor = Path()
                    cursor.move(to: CGPoint(x: peakPt.x, y: 0))
                    cursor.addLine(to: CGPoint(x: peakPt.x, y: h))
                    context.stroke(cursor, with: .color(primaryColor.opacity(0.35)), style: StrokeStyle(lineWidth: 0.8, dash: [2, 2]))

                    context.fill(
                        Path(ellipseIn: CGRect(x: peakPt.x - 4.5, y: peakPt.y - 4.5, width: 9.0, height: 9.0)),
                        with: .color(primaryColor.opacity(0.42))
                    )
                    context.fill(
                        Path(ellipseIn: CGRect(x: peakPt.x - 2.2, y: peakPt.y - 2.2, width: 4.4, height: 4.4)),
                        with: .color(ZeroTheme.textWhite)
                    )
                }

                // Subtle top-right readout chip
                Text(readoutBadge)
                    .font(.system(size: 8.2, weight: .heavy, design: .monospaced))
                    .foregroundColor(primaryColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.black.opacity(0.68))
                    .overlay(
                        Rectangle().stroke(primaryColor.opacity(0.55), lineWidth: 0.7)
                    )
                    .padding(4)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(Color.black.opacity(0.42))
        .overlay(
            Rectangle().stroke(primaryColor.opacity(0.35), lineWidth: 0.8)
        )
    }
}

/// Wrapper đồ thị mini giữ tương thích
struct ZeroMiniTelemetryChartView: View {
    let theme: ZeroHUDTheme
    let primaryColor: Color
    let secondaryColor: Color
    var isAlert: Bool = false

    var body: some View {
        ZeroPanoramicTelemetryChartView(
            theme: theme,
            primaryColor: primaryColor,
            secondaryColor: secondaryColor,
            readoutBadge: isAlert ? "ALERT" : "LIVE",
            height: 44,
            isAlert: isAlert
        )
    }
}

// MARK: - 6. Biểu Tượng Vector Hầm Hố Thuần SwiftUI (Không Hộp Bo Tròn Nhạt Nhẽo)
/// 3 khối lập phương isometric xếp chồng (mục [04] QUẢN LÝ DỊCH VỤ)
struct ZeroIsometricCubesIcon: View {
    let color: Color
    var size: CGFloat = 34

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, cSize in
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
                context.fill(top, with: .color(color.opacity(1.0)))
                context.fill(left, with: .color(color.opacity(0.68)))
                context.fill(right, with: .color(color.opacity(0.42)))
                context.stroke(top, with: .color(Color.black.opacity(0.5)), lineWidth: 0.7)
                context.stroke(left, with: .color(Color.black.opacity(0.5)), lineWidth: 0.7)
                context.stroke(right, with: .color(Color.black.opacity(0.5)), lineWidth: 0.7)
            }

            drawCube(cx: w * 0.50, cy: h * 0.28)
            drawCube(cx: w * 0.30, cy: h * 0.63)
            drawCube(cx: w * 0.70, cy: h * 0.63)
        }
        .frame(width: size, height: size)
        .shadow(color: color.opacity(0.55), radius: 5)
    }
}

/// Biểu tượng bánh răng + ổ khóa bảo mật (mục [05])
struct ZeroGearLockIcon: View {
    let color: Color
    var size: CGFloat = 34

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: size * 0.80, weight: .bold))
                .foregroundColor(color)
                .shadow(color: color.opacity(0.65), radius: 5)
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

/// Biểu tượng loa phát thanh + sóng xung kích (mục [06])
struct ZeroBroadcastSpeakerIcon: View {
    let color: Color
    var size: CGFloat = 34

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let pulse = 0.55 + 0.45 * sin(timeline.date.timeIntervalSinceReferenceDate * 4.5)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: size * 0.74, weight: .bold))
                .foregroundColor(color)
                .shadow(color: color.opacity(0.55 + 0.3 * pulse), radius: 6)
        }
        .frame(width: size, height: size)
    }
}

/// Biểu tượng khiên bảo mật lõi (mục [07])
struct ZeroShieldCoreIcon: View {
    let color: Color
    var size: CGFloat = 34

    var body: some View {
        Image(systemName: "shield.lefthalf.filled")
            .font(.system(size: size * 0.78, weight: .bold))
            .foregroundColor(color)
            .shadow(color: color.opacity(0.62), radius: 5)
            .frame(width: size, height: size)
    }
}

// MARK: - 7. Hình Lục Giác & Nền Kính HUD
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
                            accent.opacity(0.32),
                            ZeroTheme.bgAvatar
                        ]),
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.65
                    )
                )
                .frame(width: size, height: size)

            ZeroHexagonShape()
                .stroke(accent.opacity(0.95), lineWidth: showRadarRing ? 1.9 : 1.35)
                .frame(width: size, height: size)

            Text(initials)
                .font(.system(size: size * 0.34, weight: .heavy, design: .monospaced))
                .foregroundColor(ZeroTheme.textWhite)
                .shadow(color: accent.opacity(0.70), radius: 3)
        }
        .frame(width: showRadarRing ? size + 18 : size, height: showRadarRing ? size + 18 : size)
    }
}

struct ZeroTacticalGlassBackdrop: View {
    let accent: Color
    let secondaryAccent: Color
    var showCircuit: Bool = false
    var radialOrigin: UnitPoint = UnitPoint(x: 0.2, y: 0.3)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let scanProg = (timeline.date.timeIntervalSinceReferenceDate * 0.24).truncatingRemainder(dividingBy: 1.0)

            ZStack {
                LinearGradient(
                    colors: [ZeroTheme.bgInner, ZeroTheme.bgArmorDeep],
                    startPoint: .top,
                    endPoint: .bottom
                )

                RadialGradient(
                    gradient: Gradient(colors: [
                        accent.opacity(0.24),
                        secondaryAccent.opacity(0.08),
                        Color.clear
                    ]),
                    center: radialOrigin,
                    startRadius: 4,
                    endRadius: 210
                )

                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    let w = size.width
                    let h = size.height

                    // Vân kính sọc chéo mảnh
                    var diag = Path()
                    let step: CGFloat = 10.0
                    var x: CGFloat = -h
                    while x < w + h {
                        diag.move(to: CGPoint(x: x, y: h))
                        diag.addLine(to: CGPoint(x: x + h * 0.72, y: 0))
                        x += step
                    }
                    context.stroke(diag, with: .color(accent.opacity(0.055)), lineWidth: 0.85)

                    // Tia scanline quét dọc tinh tế
                    let sy = CGFloat(scanProg) * h
                    var line = Path()
                    line.move(to: CGPoint(x: 4, y: sy))
                    line.addLine(to: CGPoint(x: w - 4, y: sy))
                    context.stroke(line, with: .color(secondaryAccent.opacity(0.18)), lineWidth: 0.85)
                }

                if showCircuit {
                    ZeroQuantumCircuitOverlay(
                        primaryColor: accent,
                        secondaryColor: secondaryAccent,
                        opacity: 0.24
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Lớp nền kính HUD điện ảnh giữ nguyên cho Killswitch v1.3.1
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
                        accent.opacity(0.30),
                        accent.opacity(0.12),
                        Color(red: 10/255, green: 12/255, blue: 17/255).opacity(0.96)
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

/// Khung viền đôi phát sáng Neon dùng chung (giữ tương thích cho Killswitch & Preview 503)
struct ZeroDoubleNeonBezelOverlay: View {
    let accent: Color
    let barAccent: Color
    let pulse: Double
    var cornerRadius: CGFloat = 13
    var bracketWidth: CGFloat = 1.6
    var showPlasmaBars: Bool = true

    var body: some View {
        ZStack {
            ZeroChamferedShape(cut: max(8, cornerRadius - 2))
                .stroke(accent.opacity(0.84 + 0.16 * pulse), lineWidth: 1.5)

            ZeroChamferedShape(cut: max(6, cornerRadius - 5))
                .stroke(barAccent.opacity(0.28 + 0.16 * pulse), lineWidth: 0.8)
                .padding(3.5)

            if showPlasmaBars {
                VStack {
                    Capsule()
                        .fill(barAccent)
                        .frame(width: 96, height: 2.4)
                        .shadow(color: barAccent.opacity(0.95), radius: 5)
                    Spacer()
                    Capsule()
                        .fill(accent)
                        .frame(width: 72, height: 2.0)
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
                        leftArc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(142), endAngle: .degrees(218), clockwise: false)
                        context.stroke(leftArc, with: .color(accent.opacity(alpha)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

                        var rightArc = Path()
                        rightArc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(-38), endAngle: .degrees(38), clockwise: false)
                        context.stroke(rightArc, with: .color(accent.opacity(alpha)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    }

                    if isAlertMode {
                        let domeW = cSize.width * 0.34
                        let domeH = cSize.height * 0.34
                        let domeRect = CGRect(x: cx - domeW * 0.5, y: cy - domeH * 0.45, width: domeW, height: domeH)
                        var dome = Path()
                        dome.move(to: CGPoint(x: domeRect.minX, y: domeRect.maxY))
                        dome.addLine(to: CGPoint(x: domeRect.minX + 1.5, y: domeRect.midY))
                        dome.addArc(center: CGPoint(x: cx, y: domeRect.midY), radius: domeW * 0.5 - 1.5, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                        dome.addLine(to: CGPoint(x: domeRect.maxX, y: domeRect.maxY))
                        dome.closeSubpath()

                        context.fill(dome, with: .color(accent.opacity(0.85 + 0.15 * strobe)))
                        context.stroke(dome, with: .color(Color.white.opacity(0.65 * strobe)), lineWidth: 1.0)

                        let baseRect = CGRect(x: cx - domeW * 0.62, y: domeRect.maxY, width: domeW * 1.24, height: 4.5)
                        context.fill(Path(roundedRect: baseRect, cornerRadius: 1.5), with: .color(Color(red: 72/255, green: 80/255, blue: 96/255)))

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
            arc.addArc(center: CGPoint(x: r1 + 6, y: cy), radius: r1, startAngle: .degrees(148), endAngle: .degrees(212), clockwise: false)
            context.stroke(arc, with: .color(accent.opacity(0.55 + 0.40 * pulse)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
        }
        .frame(width: 24)
        .allowsHitTesting(false)
    }
}

/// Biểu tượng phóng xạ rực sáng chuẩn Hollywood (Tactical / Classic / Quantum)
struct ZeroRadiationEmblemView: View {
    let phase: ZeroPowerPhase
    var size: CGFloat = 54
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
            let pulse = 0.5 + 0.5 * sin(t * (phase == .lockdown ? 7.0 : (phase == .countdown ? 4.5 : 2.8)))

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
                    case .tactical: return ZeroTheme.emberOrange
                    case .quantum:  return ZeroTheme.quantumPurple
                    }
                case .countdown: return ZeroTheme.hazardYellow
                case .lockdown:  return ZeroTheme.neonRed
                }
            }()

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            gradient: Gradient(colors: [
                                mainColor.opacity(0.38 + 0.22 * pulse),
                                ringColor.opacity(0.14),
                                Color.clear
                            ]),
                            center: .center,
                            startRadius: 2,
                            endRadius: size * 0.62
                        )
                    )
                    .frame(width: size * 1.18, height: size * 1.18)

                // Outer dashed rotating ring
                Circle()
                    .stroke(ringColor.opacity(0.70 + 0.30 * pulse), style: StrokeStyle(lineWidth: 1.3, dash: [6, 3]))
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(-angle * 0.55))

                // Thick inner neon ring
                Circle()
                    .fill(Color.black.opacity(0.78))
                    .frame(width: size * 0.80, height: size * 0.80)
                    .overlay(
                        Circle()
                            .stroke(mainColor, lineWidth: 2.0)
                    )

                // Glowing trefoil blades
                Canvas { context, cSize in
                    let center = CGPoint(x: cSize.width * 0.5, y: cSize.height * 0.5)
                    let outerR = min(cSize.width, cSize.height) * 0.42
                    let innerR = min(cSize.width, cSize.height) * 0.16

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
                .frame(width: size * 0.76, height: size * 0.76)
                .rotationEffect(.degrees(angle))
            }
            .shadow(color: mainColor.opacity(0.62), radius: 9)
        }
        .frame(width: size, height: size)
    }
}

/// Lưới sóng nhịp tim ECG giữ tương thích
struct ZeroECGWaveformView: View {
    let phase: ZeroPowerPhase
    var width: CGFloat = 60
    var height: CGFloat = 40
    var onlineTheme: ZeroHUDTheme = .classic

    var body: some View {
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
        ZeroFullWidthECGView(
            phase: phase,
            waveColor: waveColor,
            secondaryColor: onlineTheme == .quantum ? ZeroTheme.quantumPurple : waveColor,
            height: height,
            isQuantumSine: onlineTheme == .quantum
        )
        .frame(width: width)
    }
}
