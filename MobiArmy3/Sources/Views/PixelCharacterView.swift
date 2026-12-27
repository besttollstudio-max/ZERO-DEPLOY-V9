import SwiftUI

struct PixelCharacterView: View {
    let hairColor: HairColorOption
    let outfit: OutfitOption
    let weapon: WeaponOption
    let bounceTrigger: Int
    let isFiringPreview: Bool

    @State private var popScale: CGFloat = 1.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let breathY = CGFloat(sin(t * 4.0) * 1.4)

            ZStack {
                // Crisp HD layered chibi soldier (interpolation .none keeps pixel outlines razor sharp)
                ZStack {
                    Image("soldier_base")
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()

                    if outfit != .seal {
                        Image(outfit.assetName)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                    }

                    if hairColor != .green {
                        Image(hairColor.assetName)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                    }

                    if weapon != .lazer {
                        Image(weapon.assetName)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                    }
                }
                .offset(y: breathY)

                // Muzzle energy flash when cycling weapon or tapping soldier
                if isFiringPreview {
                    HStack(spacing: 0) {
                        Spacer()
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white, weapon.beamColor, weapon.beamColor.opacity(0.0)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: 34, height: 6)
                            .shadow(color: weapon.beamColor, radius: 5, x: 0, y: 0)
                            .rotationEffect(.degrees(22))
                            .offset(x: 16, y: 18 + breathY)
                    }
                    .transition(.opacity)
                }
            }
        }
        .scaleEffect(popScale)
        .onChange(of: bounceTrigger) { _ in
            withAnimation(.spring(response: 0.22, dampingFraction: 0.48)) {
                popScale = 1.12
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.58)) {
                    popScale = 1.0
                }
            }
        }
    }
}
