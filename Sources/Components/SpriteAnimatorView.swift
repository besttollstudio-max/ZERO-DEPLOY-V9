import SwiftUI

/// Trình phát hoạt ảnh 6 khung thật chuẩn NRO:
/// 0=Idle (đứng buông tay tự nhiên), 1=Run1, 2=Run2, 3=Punch, 4=Kick, 5=Fly
struct AnimatedChibiSpriteView: View {
    let planet: PlanetType
    let hair: HairStyleID
    let height: CGFloat
    let facingRight: Bool
    let state: ChibiAnimState
    let animTime: TimeInterval
    let altitude: CGFloat // Độ cao so với mặt sàn (0 = đứng bám sàn, >0 = đang bay/nhảy)

    private var frameIndex: Int {
        switch state {
        case .idle:
            return 0
        case .run:
            // Chuyển nhịp 10.5 fps mượt mà giữa 2 khung sải chân
            return Int(animTime * 10.5) % 2 == 0 ? 1 : 2
        case .punch:
            return 3
        case .kick:
            return 4
        case .fly:
            return 5
        }
    }

    private var dynamicBobY: CGFloat {
        switch state {
        case .idle:
            return 0
        case .run:
            // Nhịp nhún bước chân khi sải chạy
            return -abs(CGFloat(sin(animTime * 10.5 * .pi))) * 4.5
        case .fly:
            return CGFloat(sin(animTime * 5.2)) * 3.5
        case .punch, .kick:
            return -1.5
        }
    }

    private var breatheScaleY: CGFloat {
        guard state == .idle else { return 1.0 }
        return 1.0 + CGFloat(sin(animTime * 3.2)) * 0.016
    }

    private var breatheScaleX: CGFloat {
        guard state == .idle else { return 1.0 }
        return 1.0 - CGFloat(sin(animTime * 3.2)) * 0.010
    }

    var body: some View {
        let shadowScale = max(0.45, 1.0 - altitude / 140.0)
        let shadowOpacity = max(0.14, 0.42 - Double(altitude) / 260.0)

        ZStack(alignment: .bottom) {
            // Bóng tiếp đất 2 lớp bám chặt mặt sàn gỗ (tạo cảm giác đứng thật)
            ZStack {
                Ellipse()
                    .fill(Color.black.opacity(shadowOpacity * 0.55))
                    .frame(width: height * 0.62 * shadowScale, height: max(7, height * 0.13 * shadowScale))
                    .blur(radius: 2.5)
                Ellipse()
                    .fill(Color.black.opacity(shadowOpacity))
                    .frame(width: height * 0.44 * shadowScale, height: max(5, height * 0.08 * shadowScale))
                    .blur(radius: 0.8)
            }
            .offset(y: 3)

            // Hào quang Khinh công khi bay trên không
            if state == .fly {
                ZStack {
                    Capsule()
                        .fill(planet.auraColor.opacity(0.28))
                        .frame(width: height * 0.78, height: height * 0.96)
                        .blur(radius: 9)
                    Ellipse()
                        .stroke(planet.auraColor.opacity(0.85), lineWidth: 2.2)
                        .frame(width: height * 0.58, height: max(8, height * 0.14))
                        .offset(y: height * 0.42)
                        .blur(radius: 1.0)
                }
                .offset(y: -altitude + dynamicBobY - height * 0.04)
            }

            // Ảnh khung hình thật từ Sprite Sheet 6 khung
            if let img = GameArt.spriteFrame(sheetName: hair.animSheetName, frameIndex: frameIndex) {
                Image(uiImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(height: height)
                    .scaleEffect(
                        x: (facingRight ? 1 : -1) * breatheScaleX,
                        y: breatheScaleY,
                        anchor: .bottom
                    )
                    .offset(y: -altitude + dynamicBobY)
            }
        }
    }
}

struct ChibiHeadPortraitView: View {
    let hair: HairStyleID
    var size: CGFloat = 50
    var isSelected: Bool = false

    private let goldBorder = Color(red: 0.92, green: 0.72, blue: 0.28)

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.30, green: 0.23, blue: 0.16),
                            Color(red: 0.13, green: 0.11, blue: 0.10)
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.55
                    )
                )

            BundleImage(name: hair.headImageName, contentMode: .fill)
                .frame(width: size * 0.94, height: size * 0.94)
                .clipShape(Circle())

            Circle()
                .stroke(
                    isSelected
                        ? LinearGradient(colors: [Color(red: 1.0, green: 0.95, blue: 0.55), Color(red: 1.0, green: 0.72, blue: 0.12)], startPoint: .top, endPoint: .bottom)
                        : LinearGradient(colors: [goldBorder.opacity(0.85), Color(red: 0.56, green: 0.40, blue: 0.14)], startPoint: .top, endPoint: .bottom),
                    lineWidth: isSelected ? 2.8 : 1.6
                )
        }
        .frame(width: size, height: size)
        .shadow(color: isSelected ? Color.yellow.opacity(0.70) : .black.opacity(0.35), radius: isSelected ? 6 : 2)
    }
}
