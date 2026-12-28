import SwiftUI

struct ArmySpriteView: View {
    let pack: SpritePack
    let frameIndex: Int
    let facingRight: Bool
    let size: CGFloat
    let hueDegrees: Double
    let saturation: Double
    let brightness: Double

    var body: some View {
        Image(pack.frameImageName(frameIndex))
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .hueRotation(.degrees(hueDegrees))
            .saturation(saturation)
            .brightness(brightness)
            .scaleEffect(x: facingRight ? 1.0 : -1.0, y: 1.0)
    }
}

struct Gold3DButton: View {
    let title: String
    var height: CGFloat = 38
    var fontSize: CGFloat = 15
    var isPrimary: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: isPrimary
                                ? [Color(hex: 0xFFC247), Color(hex: 0xEE7F1B)]
                                : [Color(hex: 0xFFE97F), Color(hex: 0xF3B63A)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(ZeroTheme.goldBorder, lineWidth: 2.2)

                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.45), Color.clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .padding(3)

                Text(title)
                    .font(.system(size: fontSize, weight: .heavy, design: .rounded))
                    .foregroundColor(ZeroTheme.goldText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 10)
            }
            .frame(height: height)
            .shadow(color: Color.black.opacity(0.28), radius: 2, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct GoldIconBadgeButton: View {
    let systemName: String
    var label: String? = nil
    var size: CGFloat = 42
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFFE678), Color(hex: 0xEFA426)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(ZeroTheme.goldBorder, lineWidth: 2)

                if let label = label {
                    Text(label)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(ZeroTheme.goldText)
                } else {
                    Image(systemName: systemName)
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(ZeroTheme.goldText)
                }
            }
            .frame(width: label == nil ? size : max(54, size), height: size * 0.82)
            .shadow(color: Color.black.opacity(0.32), radius: 3, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct SnowOverlayView: View {
    @State private var flakes: [SnowFlake] = (0..<28).map { i in
        SnowFlake(
            id: i,
            x: CGFloat.random(in: 0...1),
            y: CGFloat.random(in: 0...1),
            size: CGFloat.random(in: 2.5...6.5),
            speedY: CGFloat.random(in: 0.002...0.006),
            driftX: CGFloat.random(in: -0.0012...0.0012),
            opacity: Double.random(in: 0.35...0.85)
        )
    }

    private let timer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                for f in flakes {
                    let pt = CGPoint(x: f.x * size.width, y: f.y * size.height)
                    let rect = CGRect(x: pt.x, y: pt.y, width: f.size, height: f.size)
                    ctx.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(f.opacity)))
                }
            }
            .allowsHitTesting(false)
            .onReceive(timer) { _ in
                for i in flakes.indices {
                    flakes[i].y += flakes[i].speedY
                    flakes[i].x += flakes[i].driftX
                    if flakes[i].y > 1.02 {
                        flakes[i].y = -0.02
                        flakes[i].x = CGFloat.random(in: 0...1)
                    }
                    if flakes[i].x < 0 { flakes[i].x = 1 }
                    if flakes[i].x > 1 { flakes[i].x = 0 }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .allowsHitTesting(false)
    }
}
