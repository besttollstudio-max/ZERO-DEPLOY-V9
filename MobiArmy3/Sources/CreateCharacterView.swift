import SwiftUI
import UIKit

struct CreateCharacterView: View {
    @ObservedObject var session: GameSession

    @State private var frames: [UIImage] = []
    @State private var animStep: Int = 0
    @State private var showNameResetToast: Bool = false

    // Exact authentic Mobi Army 3 preview cycle:
    // Aim straight -> Aim straight -> Aim up 45 -> Stand gun up -> Run 1 -> Run 2 -> Run 3 -> Run 2 -> Run 1 -> Stand gun up
    private let demoSequence: [Int] = [0, 0, 0, 1, 1, 2, 3, 4, 5, 4, 3, 4, 5, 2]
    private let animTimer = Timer.publish(every: 0.22, on: .main, in: .common).autoconnect()

    private var bgImage: UIImage? {
        SpriteLibrary.loadBundledImage(named: "bg_create")
    }

    var body: some View {
        GeometryReader { geo in
            let screenW = geo.size.width
            let screenH = geo.size.height
            let panelW = min(max(screenW * 0.44, 340), 430)
            let panelH = min(screenH * 0.88, 355)

            ZStack {
                // Full-bleed HD Night Futuristic City Background
                if let bg = bgImage {
                    Image(uiImage: bg)
                        .resizable()
                        .scaledToFill()
                        .frame(width: screenW, height: screenH)
                        .clipped()
                } else {
                    Color(red: 0.12, green: 0.12, blue: 0.23)
                }

                // Top-left authentic glossy golden Back button
                VStack {
                    HStack {
                        Button(action: {
                            triggerHaptic(.light)
                            session.hair = .leafGreen
                            session.outfit = .swat
                            session.weapon = .mg42
                            session.saveProfile()
                            reloadFrames()
                            showNameResetToast = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                                showNameResetToast = false
                            }
                        }) {
                            ArmyGoldIconButton(systemName: "arrow.left", size: 42)
                        }
                        .padding(.leading, max(geo.safeAreaInsets.leading + 8, 16))
                        .padding(.top, 12)

                        Spacer()
                    }
                    Spacer()
                }

                // Centered Sky-Blue Rounded Panel (100% matching Mobi Army 3 video layout)
                VStack(spacing: 0) {
                    // 1. Dark Navy Name Input Box inside panel
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(red: 0.12, green: 0.24, blue: 0.42))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color(red: 0.05, green: 0.15, blue: 0.30), lineWidth: 2)
                            )

                        if session.playerName.isEmpty {
                            Text("Tên nhân vật")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(Color.white.opacity(0.55))
                                .padding(.horizontal, 12)
                        }

                        TextField("", text: $session.playerName)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .accentColor(Color(red: 0.99, green: 0.76, blue: 0.18))
                            .disableAutocorrection(true)
                            .padding(.horizontal, 12)
                    }
                    .frame(height: 36)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                    // 2. Middle 2-Column Area: Left = Số đạn + Animated Retro Chibi, Right = 3 Gold Cycle Buttons
                    HStack(alignment: .center, spacing: 14) {
                        // Left Column: Bullet Count + Live Sprite Preview
                        VStack(spacing: 2) {
                            Text("Số đạn: \(session.weapon.bulletCount)")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundColor(Color(red: 0.04, green: 0.12, blue: 0.22))

                            ZStack {
                                if !frames.isEmpty {
                                    let frameIndex = demoSequence[animStep % demoSequence.count]
                                    let safeIdx = min(frameIndex, frames.count - 1)
                                    Image(uiImage: frames[safeIdx])
                                        .resizable()
                                        .interpolation(.high)
                                        .scaledToFit()
                                        .frame(width: 118, height: 118)
                                }
                            }
                            .frame(width: 126, height: 118)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                triggerHaptic(.light)
                                animStep = (animStep + 1) % demoSequence.count
                            }
                        }
                        .frame(maxWidth: .infinity)

                        // Right Column: 3 Stacked Glossy Golden-Orange Buttons
                        VStack(spacing: 8) {
                            ArmyGoldButton(title: session.hair.title, height: 34) {
                                triggerHaptic(.light)
                                session.cycleHair()
                                reloadFrames()
                            }
                            ArmyGoldButton(title: session.outfit.title, height: 34) {
                                triggerHaptic(.light)
                                session.cycleOutfit()
                                reloadFrames()
                            }
                            ArmyGoldButton(title: session.weapon.title, height: 34) {
                                triggerHaptic(.light)
                                session.cycleWeapon()
                            }
                        }
                        .frame(width: panelW * 0.45)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    // 3. 2x3 Authentic Stat Grid with REAL extracted RPG icons
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            StatCellView(iconIndex: 0, value: session.totalHP)
                            StatCellView(iconIndex: 1, value: session.totalArmor)
                            StatCellView(iconIndex: 2, value: session.totalDamage)
                        }
                        HStack(spacing: 6) {
                            StatCellView(iconIndex: 3, value: session.totalLuck)
                            StatCellView(iconIndex: 4, value: session.totalTeam)
                            StatCellView(iconIndex: 5, value: session.totalSpeed)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    Spacer(minLength: 6)

                    // 4. Centered "Bắt đầu" Button inside panel
                    ArmyGoldButton(title: "Bắt đầu", height: 38, fontSize: 16) {
                        triggerHaptic(.medium)
                        session.saveProfile()
                        withAnimation(.easeInOut(duration: 0.25)) {
                            session.isInLobby = true
                        }
                    }
                    .frame(width: 146)
                    .padding(.bottom, 12)
                }
                .frame(width: panelW, height: panelH)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.14, green: 0.67, blue: 0.96),
                                    Color(red: 0.08, green: 0.59, blue: 0.92)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color(red: 0.04, green: 0.30, blue: 0.56), lineWidth: 3)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 13.5, style: .continuous)
                                .stroke(Color.white.opacity(0.35), lineWidth: 1.2)
                                .padding(2)
                        )
                        .shadow(color: Color.black.opacity(0.45), radius: 12, x: 0, y: 6)
                )

                if showNameResetToast {
                    VStack {
                        Text("Đã đặt lại mặc định: Tóc lá cây • SWAT • MG42")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.black.opacity(0.75)))
                            .padding(.top, 14)
                        Spacer()
                    }
                    .transition(.opacity)
                }
            }
            .ignoresSafeArea()
        }
        .onAppear {
            reloadFrames()
        }
        .onReceive(animTimer) { _ in
            animStep = (animStep + 1) % demoSequence.count
        }
    }

    private func reloadFrames() {
        frames = SpriteLibrary.shared.characterFrames(hair: session.hair, outfit: session.outfit)
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }
}

struct StatCellView: View {
    let iconIndex: Int
    let value: Int

    var body: some View {
        HStack(spacing: 6) {
            if let img = SpriteLibrary.shared.icon(at: iconIndex) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
            }
            Text("\(value)")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundColor(Color(red: 0.05, green: 0.12, blue: 0.22))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ArmyGoldButton: View {
    let title: String
    var height: CGFloat = 36
    var fontSize: CGFloat = 14
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.00, green: 0.80, blue: 0.19),
                                Color(red: 0.96, green: 0.62, blue: 0.05)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        VStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Color.white.opacity(0.32))
                                .frame(height: height * 0.36)
                                .padding(.horizontal, 4)
                                .padding(.top, 2.5)
                            Spacer()
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(Color(red: 0.38, green: 0.19, blue: 0.02), lineWidth: 2.4)
                    )
                    .shadow(color: Color.black.opacity(0.28), radius: 2, x: 0, y: 2)

                Text(title)
                    .font(.system(size: fontSize, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(red: 0.27, green: 0.12, blue: 0.01))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
            }
            .frame(height: height)
        }
        .buttonStyle(ScalePressButtonStyle())
    }
}

struct ArmyGoldIconButton: View {
    let systemName: String
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.00, green: 0.80, blue: 0.19),
                            Color(red: 0.96, green: 0.62, blue: 0.05)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(Color(red: 0.38, green: 0.19, blue: 0.02), lineWidth: 2.5)
                )
                .shadow(color: Color.black.opacity(0.35), radius: 3, x: 0, y: 2)

            Image(systemName: systemName)
                .font(.system(size: size * 0.48, weight: .black))
                .foregroundColor(Color(red: 0.27, green: 0.12, blue: 0.01))
        }
        .frame(width: size, height: size)
    }
}

struct ScalePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}
