import SwiftUI

/// Card 1: Buồng Logo LED ZERO + Radar Vàng xoay (khớp chính xác bố cục mẫu Tactical)
/// Dùng `.background(...)` thay vì `ZStack` giãn nở -> chiều cao gọn chặt (~126pt), không thừa khoảng đen, 0% lag!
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

    @State private var sheenOffset: CGFloat = -1.2
    @State private var blackoutBlink: Bool = false

    var body: some View {
        let phase = store.powerPhase
        let isLockdown = (phase == .lockdown)
        let rimColor: Color = isLockdown ? ZeroTheme.red : ZeroTheme.hazardYellow
        let cut: CGFloat = 10

        VStack(spacing: 4) {
            // Dòng 1: OPERATIONS CONTROL CENTER · LEVEL-01 · SECURITY DIRECTIVE
            HStack {
                Text(isLockdown
                    ? "SEV-1 BLACKOUT PROTOCOL · ALL CLIENT TERMINALS SEALED"
                    : "OPERATIONS CONTROL CENTER · LEVEL-01 · SECURITY DIRECTIVE")
                    .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                    .tracking(0.45)
                    .foregroundColor(isLockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)

            // Dòng 2: Logo LED ZERO (trái, khung ngàm góc) + Radar Vàng xoay (phải, khung ngàm góc)
            HStack(spacing: 8) {
                // Trái: Khung ngàm góc + < ZERO >
                ZStack {
                    ZeroHUDCornerBrackets(
                        color: rimColor.opacity(0.85),
                        length: 8,
                        lineWidth: 1.25,
                        inset: 1
                    )

                    HStack(spacing: 3) {
                        Text("<")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(rimColor.opacity(0.9))

                        // LED ZERO vẽ tĩnh 1 lần + vệt sáng quét GPU (0% CPU!)
                        Canvas(opaque: false, rendersAsynchronously: false) { context, size in
                            drawStaticLEDLogo(in: &context, size: size, phase: phase)
                        }
                        .opacity(isLockdown ? (blackoutBlink ? 1.0 : 0.42) : 1.0)
                        .overlay(
                            GeometryReader { g in
                                LinearGradient(
                                    colors: [
                                        Color.clear,
                                        (isLockdown ? ZeroTheme.neonRed : Color.white).opacity(0.32),
                                        Color.clear
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                                .frame(width: g.size.width * 0.28)
                                .offset(x: sheenOffset * g.size.width)
                            }
                            .clipped()
                            .allowsHitTesting(false)
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        Text(">")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(rimColor.opacity(0.9))
                    }
                    .padding(.horizontal, 5)
                    .padding(.vertical, 6)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 68)
                .contentShape(Rectangle())
                .onTapGesture {
                    ZeroHaptics.soft()
                    sheenOffset = -0.35
                    withAnimation(.easeInOut(duration: 1.2)) {
                        sheenOffset = 1.25
                    }
                }

                // Phải: Khung ngàm góc + Radar xoay 76pt
                ZStack {
                    ZeroHUDCornerBrackets(
                        color: rimColor.opacity(0.50),
                        length: 7,
                        lineWidth: 1.0,
                        inset: 0
                    )
                    ZeroBigRadarBayView(
                        accent: isLockdown ? ZeroTheme.red : ZeroTheme.hazardYellow,
                        secondary: ZeroTheme.red,
                        size: 74
                    )
                }
                .frame(width: 82, height: 80)
            }
            .padding(.horizontal, 10)

            // Dòng 3: SEV-1 COMBAT READY     SYS: v1.4.0     TAC-OPS // CORE
            HStack {
                Text(isLockdown ? "BLACKOUT PROTOCOL" : (phase == .countdown ? "KILLSWITCH ARMED" : "SEV-1 COMBAT READY"))
                    .foregroundColor(isLockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow.opacity(0.92))
                Spacer()
                Text("SYS: \(store.appVersion)")
                    .foregroundColor(ZeroTheme.hazardYellow.opacity(0.95))
                Spacer()
                Text("TAC-OPS // CORE")
                    .foregroundColor(ZeroTheme.hazardYellow.opacity(0.92))
            }
            .font(.system(size: 7.9, weight: .bold, design: .monospaced))
            .tracking(0.35)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 12)
            .padding(.bottom, 7)
        }
        .background(
            RadialGradient(
                colors: isLockdown
                    ? [Color(red: 56/255, green: 12/255, blue: 16/255), ZeroTheme.bgArmorDeep]
                    : [Color(red: 36/255, green: 26/255, blue: 10/255), ZeroTheme.bgArmorDeep],
                center: UnitPoint(x: 0.36, y: 0.50),
                startRadius: 8,
                endRadius: 210
            )
        )
        .clipShape(ZeroChamferedShape(cut: cut))
        .overlay(
            ZeroArmorRimOverlay(
                primary: rimColor,
                secondary: isLockdown ? ZeroTheme.neonRed : ZeroTheme.goldBorder,
                cut: cut,
                lineWidth: 1.5,
                showInnerBevel: true,
                showSidePillars: false,
                showNotchBars: true
            )
        )
        .onAppear {
            withAnimation(.linear(duration: 3.4).repeatForever(autoreverses: false)) {
                sheenOffset = 1.35
            }
            withAnimation(.easeInOut(duration: 0.65).repeatForever(autoreverses: true)) {
                blackoutBlink = true
            }
        }
    }

    private func drawStaticLEDLogo(in context: inout GraphicsContext, size: CGSize, phase: ZeroPowerPhase) {
        let cols = Double(Self.colsCount)
        let rows = Double(Self.rowsCount)
        let w = Double(size.width)
        let h = Double(size.height)
        guard w > 8, h > 8 else { return }

        let cell = min(w / cols, h / rows)
        let totalW = cell * cols
        let totalH = cell * rows
        let originX = (w - totalW) * 0.5
        let originY = (h - totalH) * 0.5
        let dotD = max(2.6, cell * 0.78)
        let half = dotD * 0.5

        let coreCol: Color = (phase == .lockdown)
            ? ZeroTheme.red
            : Color(red: 255/255, green: 196/255, blue: 32/255)
        let haloCol: Color = (phase == .lockdown)
            ? ZeroTheme.neonRed
            : ZeroTheme.amber

        for dot in Self.activeDots {
            let cx = originX + (Double(dot.col) + 0.5) * cell
            let cy = originY + (Double(dot.row) + 0.5) * cell

            let glowD = dotD * 1.65
            context.fill(
                Path(ellipseIn: CGRect(x: cx - glowD * 0.5, y: cy - glowD * 0.5, width: glowD, height: glowD)),
                with: .color(haloCol.opacity(0.24))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: cx - half, y: cy - half, width: dotD, height: dotD)),
                with: .color(coreCol)
            )
        }

        // Tâm ngắm nhỏ định vị giống hệt ảnh mẫu (bên trái chữ Z và chính giữa chữ O)
        let reticleCol = (phase == .lockdown ? ZeroTheme.neonRed : ZeroTheme.hazardYellow).opacity(0.90)
        let oCenter = CGPoint(x: originX + 30.0 * cell, y: originY + 3.5 * cell)
        let oR = cell * 1.15
        context.stroke(
            Path(ellipseIn: CGRect(x: oCenter.x - oR, y: oCenter.y - oR, width: oR * 2, height: oR * 2)),
            with: .color(reticleCol),
            lineWidth: 0.95
        )
        var oCross = Path()
        oCross.move(to: CGPoint(x: oCenter.x - oR * 1.4, y: oCenter.y))
        oCross.addLine(to: CGPoint(x: oCenter.x + oR * 1.4, y: oCenter.y))
        oCross.move(to: CGPoint(x: oCenter.x, y: oCenter.y - oR * 1.4))
        oCross.addLine(to: CGPoint(x: oCenter.x, y: oCenter.y + oR * 1.4))
        context.stroke(oCross, with: .color(reticleCol), lineWidth: 0.8)

        let zCenter = CGPoint(x: originX + 0.2 * cell, y: originY + 3.5 * cell)
        let zR = cell * 0.85
        context.stroke(
            Path(ellipseIn: CGRect(x: zCenter.x - zR, y: zCenter.y - zR, width: zR * 2, height: zR * 2)),
            with: .color(reticleCol.opacity(0.8)),
            lineWidth: 0.85
        )
        var zCross = Path()
        zCross.move(to: CGPoint(x: zCenter.x - zR * 1.45, y: zCenter.y))
        zCross.addLine(to: CGPoint(x: zCenter.x + zR * 1.45, y: zCenter.y))
        zCross.move(to: CGPoint(x: zCenter.x, y: zCenter.y - zR * 1.45))
        zCross.addLine(to: CGPoint(x: zCenter.x, y: zCenter.y + zR * 1.45))
        context.stroke(zCross, with: .color(reticleCol.opacity(0.8)), lineWidth: 0.75)
    }
}
