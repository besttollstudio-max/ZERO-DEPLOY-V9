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
            let breathY = CGFloat(sin(t * 3.8) * 1.1)

            ZStack {
                // Smooth high-definition TeaMobi layered soldier (Base + Outfit + Hair + Distinct Weapon)
                ZStack {
                    Image("soldier_base")
                        .interpolation(.high)
                        .resizable()
                        .scaledToFit()

                    if outfit != .seal {
                        Image(outfit.assetName)
                            .interpolation(.high)
                            .resizable()
                            .scaledToFit()
                    }

                    if hairColor != .green {
                        Image(hairColor.assetName)
                            .interpolation(.high)
                            .resizable()
                            .scaledToFit()
                    }

                    Image(weapon.assetName)
                        .interpolation(.high)
                        .resizable()
                        .scaledToFit()
                }
                .offset(y: breathY)

                // Crisp weapon muzzle flash aligned to the gun barrel tip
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
                            .frame(width: 28, height: 5.5)
                            .shadow(color: weapon.beamColor, radius: 5, x: 0, y: 0)
                            .rotationEffect(.degrees(26))
                            .offset(x: 14, y: 20 + breathY)
                    }
                    .transition(.opacity)
                }
            }
        }
        .scaleEffect(popScale)
        .onChange(of: bounceTrigger) { _ in
            withAnimation(.spring(response: 0.22, dampingFraction: 0.50)) {
                popScale = 1.10
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.60)) {
                    popScale = 1.0
                }
            }
        }
    }
}
