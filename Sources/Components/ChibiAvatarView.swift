import SwiftUI

struct ChibiAvatarView: View {
    let planet: PlanetType
    let hair: HairStyleID
    var height: CGFloat = 112
    var facingRight: Bool = true
    var action: ChibiActionState = .idle
    var bobOffset: CGFloat = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            // Bóng đổ mềm dưới chân
            Ellipse()
                .fill(Color.black.opacity(action == .fly ? 0.16 : 0.34))
                .frame(width: height * 0.48, height: max(8, height * 0.10))
                .blur(radius: 1.5)
                .offset(y: action == .fly ? height * 0.16 : 2)

            // Hào quang khi bay hoặc vận chưởng
            if action == .fly || action == .blast {
                Capsule()
                    .fill(planet.auraColor.opacity(0.32))
                    .frame(width: height * 0.72, height: height * 0.96)
                    .blur(radius: 8)
                    .offset(y: -height * 0.08)
            }

            BundleImage(name: hair.fullBodyImageName, contentMode: .fit)
                .frame(height: height)
                .shadow(color: .black.opacity(0.28), radius: 2, y: 2)
                .scaleEffect(x: facingRight ? 1 : -1, y: action == .punch ? 0.96 : 1.0)
                .rotationEffect(.degrees(rotationAngle))
                .offset(x: lungeX, y: verticalOffset)
        }
    }

    private var rotationAngle: Double {
        let dir: Double = facingRight ? 1 : -1
        switch action {
        case .idle: return 0
        case .walk: return 4 * dir
        case .fly: return 11 * dir
        case .punch: return 8 * dir
        case .blast: return -4 * dir
        }
    }

    private var lungeX: CGFloat {
        let dir: CGFloat = facingRight ? 1 : -1
        switch action {
        case .punch: return 10 * dir
        case .blast: return -3 * dir
        default: return 0
        }
    }

    private var verticalOffset: CGFloat {
        switch action {
        case .fly: return -12 + bobOffset
        case .walk: return bobOffset
        default: return bobOffset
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
