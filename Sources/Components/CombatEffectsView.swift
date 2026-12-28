import SwiftUI

struct WindSlashFX: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let facingRight: Bool
    let isKick: Bool
    let tint: Color
    let createdAt: TimeInterval
    let duration: TimeInterval = 0.24
}

struct DustPuffFX: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let facingRight: Bool
    let createdAt: TimeInterval
    let duration: TimeInterval = 0.34
}

struct KiBlastFX: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var direction: CGFloat
    var color: Color
}

/// Vệt chém cắt gió 2D anime mượt mà khi tung đòn Đấm / Đá thường
struct WindSlashOverlayView: View {
    let fx: WindSlashFX
    let now: TimeInterval
    let sizeScale: CGFloat

    var body: some View {
        let progress = min(1.0, max(0.0, (now - fx.createdAt) / fx.duration))
        let fade = 1.0 - pow(progress, 1.8)
        let stretch = 0.65 + progress * 0.58
        let dir: CGFloat = fx.facingRight ? 1 : -1

        Canvas { context, size in
            let w = size.width
            let h = size.height

            // 3 vòng cung cắt gió đồng tâm sắc nét (ngoài xanh nhạt, trong lõi trắng sáng)
            let arcs: [(inset: CGFloat, lineW: CGFloat, color: Color, opacity: Double)] = [
                (4,  10 * (1.0 - progress * 0.4), fx.tint, 0.42 * fade),
                (9,  6.5 * (1.0 - progress * 0.3), Color(red: 0.72, green: 0.96, blue: 1.0), 0.78 * fade),
                (14, 3.2 * (1.0 - progress * 0.2), Color.white, 0.96 * fade)
            ]

            for arc in arcs {
                var p = Path()
                let startY = fx.isKick ? h * 0.88 : h * 0.14
                let endY = fx.isKick ? h * 0.12 : h * 0.88
                p.move(to: CGPoint(x: w * 0.16, y: startY))
                p.addQuadCurve(
                    to: CGPoint(x: w * 0.22, y: endY),
                    control: CGPoint(x: w - arc.inset, y: h * 0.50)
                )
                context.stroke(
                    p,
                    with: .color(arc.color.opacity(arc.opacity)),
                    style: StrokeStyle(lineWidth: arc.lineW, lineCap: .round)
                )
            }

            // Vệt gió xé ngang tốc độ cao
            for i in 0..<3 {
                let yFrac = 0.28 + CGFloat(i) * 0.22
                var streak = Path()
                streak.move(to: CGPoint(x: w * (0.10 + progress * 0.18), y: h * yFrac))
                streak.addLine(to: CGPoint(x: w * (0.68 + progress * 0.24), y: h * (yFrac + (fx.isKick ? -0.08 : 0.04))))
                context.stroke(
                    streak,
                    with: .color(Color.white.opacity(0.75 * fade)),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
                )
            }
        }
        .frame(width: 96 * sizeScale, height: 84 * sizeScale)
        .scaleEffect(x: dir * stretch, y: 0.92 + progress * 0.16)
        .offset(x: dir * (22 + progress * 24) * sizeScale, y: -sizeScale * 26)
        .allowsHitTesting(false)
    }
}

/// Khói bụi nhỏ bật ra sau gót chân khi chạy & dậm chân tung đấm
struct DustPuffOverlayView: View {
    let fx: DustPuffFX
    let now: TimeInterval

    var body: some View {
        let progress = min(1.0, max(0.0, (now - fx.createdAt) / fx.duration))
        let fade = 1.0 - progress
        let dir: CGFloat = fx.facingRight ? -1 : 1

        ZStack {
            Circle()
                .fill(Color(red: 0.96, green: 0.93, blue: 0.86).opacity(0.65 * fade))
                .frame(width: 10 + progress * 12, height: 8 + progress * 8)
                .offset(x: dir * progress * 18, y: -progress * 7)
            Circle()
                .fill(Color.white.opacity(0.50 * fade))
                .frame(width: 7 + progress * 8, height: 6 + progress * 6)
                .offset(x: dir * (6 + progress * 12), y: -2 - progress * 10)
        }
        .blur(radius: 0.8)
        .allowsHitTesting(false)
    }
}
