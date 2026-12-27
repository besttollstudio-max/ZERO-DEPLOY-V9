import SwiftUI

struct ArmyGoldButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 12
    var fontSize: CGFloat = 15

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.system(size: fontSize, weight: .heavy, design: .rounded))
            .foregroundColor(Color(hex: 0x421B05))
            .shadow(color: Color(hex: 0xFFE37A).opacity(0.38), radius: 0, x: 0, y: 0.8)
            .background(
                ZStack {
                    // Warm juicy golden-amber body matching HD Mobi Army 3
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: pressed
                                    ? [Color(hex: 0xE5960A), Color(hex: 0xCA7E05)]
                                    : [Color(hex: 0xFFC834), Color(hex: 0xFFAE14), Color(hex: 0xF59A0B)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    // Subtle warm golden inner bevel rim (no harsh white gloss bar)
                    RoundedRectangle(cornerRadius: max(4, cornerRadius - 2), style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color(hex: 0xFFE47A).opacity(pressed ? 0.25 : 0.72),
                                    Color(hex: 0xFFAE14).opacity(0.0),
                                    Color(hex: 0xC46C04).opacity(0.55)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 2.2
                        )
                        .padding(1.6)

                    // Crisp dark brown outline
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color(hex: 0x4A1F05), lineWidth: 2.2)
                }
            )
            .shadow(color: Color(hex: 0x05284A).opacity(0.32), radius: pressed ? 1 : 2.5, x: 0, y: pressed ? 1 : 2)
            .scaleEffect(pressed ? 0.965 : 1.0)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

struct ArmyBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                BackArrowShape()
                    .fill(Color(hex: 0x5C2608))
                    .frame(width: 24, height: 16)
                    .shadow(color: Color(hex: 0xFFE27A).opacity(0.42), radius: 0, x: 0, y: 1)
            }
            .frame(width: 52, height: 35)
        }
        .buttonStyle(ArmyGoldButtonStyle(cornerRadius: 9))
    }
}

struct BackArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: 0, y: h * 0.50))
        p.addLine(to: CGPoint(x: w * 0.44, y: 0))
        p.addLine(to: CGPoint(x: w * 0.44, y: h * 0.28))
        p.addLine(to: CGPoint(x: w, y: h * 0.28))
        p.addLine(to: CGPoint(x: w, y: h * 0.72))
        p.addLine(to: CGPoint(x: w * 0.44, y: h * 0.72))
        p.addLine(to: CGPoint(x: w * 0.44, y: h))
        p.closeSubpath()
        return p
    }
}
