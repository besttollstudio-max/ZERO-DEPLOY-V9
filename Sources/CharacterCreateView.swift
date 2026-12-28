import SwiftUI
import SpriteKit

final class PreviewChibiScene: SKScene {
    let characterNode = ChibiCharacterNode()
    private var lastUpdateTime: TimeInterval = 0

    // Authentic video_1.mp4 showcase loop stages
    private enum ShowcaseStage: Int, CaseIterable {
        case idleStart = 0
        case aimDiagonal
        case idleMid
        case aimUp
        case aimStraightShoot
        case runInPlace
    }

    private var stage: ShowcaseStage = .idleStart
    private var stageTimer: CGFloat = 0
    private var didFireInStage: Bool = false

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        scaleMode = .resizeFill
        if characterNode.parent == nil {
            characterNode.setNameVisible(false)
            characterNode.setScale(0.58)
            addChild(characterNode)
        }
        recenterCharacter()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        recenterCharacter()
    }

    private func recenterCharacter() {
        characterNode.position = CGPoint(x: size.width * 0.44, y: max(12, size.height * 0.14))
    }

    func updateCharacter(hair: HairStyle, characterClass: CharacterClass, weapon: WeaponType, changed: Bool) {
        characterNode.applyAppearance(hair: hair, characterClass: characterClass, weapon: weapon, triggerPreviewHop: changed)
        if changed {
            // Immediately show a snappy straight/up aim preview when switching hair/outfit/gun
            stage = .aimStraightShoot
            stageTimer = 0
            didFireInStage = false
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt: CGFloat = (lastUpdateTime == 0) ? (1.0 / 60.0) : CGFloat(min(currentTime - lastUpdateTime, 0.05))
        lastUpdateTime = currentTime
        stageTimer += dt

        var simulatedRunSpeed: CGFloat = 0

        switch stage {
        case .idleStart:
            characterNode.setAimMode(.rest)
            if stageTimer >= 1.35 { advanceStage() }

        case .aimDiagonal:
            characterNode.setAimMode(.diagonal)
            if !didFireInStage && stageTimer >= 0.48 {
                didFireInStage = true
                characterNode.triggerShoot(overrideAim: .diagonal)
            }
            if stageTimer >= 1.45 { advanceStage() }

        case .idleMid:
            characterNode.setAimMode(.rest)
            if stageTimer >= 0.90 { advanceStage() }

        case .aimUp:
            characterNode.setAimMode(.straightUp)
            if !didFireInStage && stageTimer >= 0.48 {
                didFireInStage = true
                characterNode.triggerShoot(overrideAim: .straightUp)
            }
            if stageTimer >= 1.45 { advanceStage() }

        case .aimStraightShoot:
            characterNode.setAimMode(.straight)
            if !didFireInStage && stageTimer >= 0.38 {
                didFireInStage = true
                characterNode.triggerShoot(overrideAim: .straight)
            }
            if stageTimer >= 1.35 { advanceStage() }

        case .runInPlace:
            characterNode.setAimMode(.rest)
            simulatedRunSpeed = 265
            if stageTimer >= 1.75 { advanceStage() }
        }

        characterNode.updateAnimation(dt: dt, horizontalSpeed: simulatedRunSpeed, maxSpeed: 265)
    }

    private func advanceStage() {
        let all = ShowcaseStage.allCases
        let nextIdx = (stage.rawValue + 1) % all.count
        stage = all[nextIdx]
        stageTimer = 0
        didFireInStage = false
    }
}

struct ChibiPreviewSKView: UIViewRepresentable {
    let hair: HairStyle
    let characterClass: CharacterClass
    let weapon: WeaponType

    final class Coordinator {
        let scene = PreviewChibiScene(size: CGSize(width: 136, height: 88))
        var lastSignature: String = ""
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SKView {
        let skView = SKView()
        skView.allowsTransparency = true
        skView.backgroundColor = .clear
        skView.preferredFramesPerSecond = 60
        skView.ignoresSiblingOrder = true
        skView.presentScene(context.coordinator.scene)
        let sig = "\(hair.rawValue)_\(characterClass.rawValue)_\(weapon.rawValue)"
        context.coordinator.lastSignature = sig
        context.coordinator.scene.updateCharacter(hair: hair, characterClass: characterClass, weapon: weapon, changed: false)
        return skView
    }

    func updateUIView(_ uiView: SKView, context: Context) {
        let sig = "\(hair.rawValue)_\(characterClass.rawValue)_\(weapon.rawValue)"
        if context.coordinator.lastSignature != sig {
            context.coordinator.lastSignature = sig
            context.coordinator.scene.updateCharacter(hair: hair, characterClass: characterClass, weapon: weapon, changed: true)
        }
    }
}

struct GameYellowButton: View {
    let title: String
    var height: CGFloat = 32
    var fontSize: CGFloat = 14
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.85, blue: 0.36),
                                Color(red: 0.96, green: 0.67, blue: 0.16)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                Capsule()
                    .fill(Color.white.opacity(0.28))
                    .frame(height: height * 0.42)
                    .padding(.horizontal, 6)
                    .offset(y: -height * 0.22)
                Capsule()
                    .stroke(Color(red: 0.28, green: 0.15, blue: 0.04), lineWidth: 2.0)

                Text(title)
                    .font(.system(size: fontSize, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(red: 0.32, green: 0.12, blue: 0.03))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 10)
            }
            .frame(height: height)
            .shadow(color: Color.black.opacity(0.28), radius: 2, x: 0, y: 2)
        }
        .buttonStyle(ScalePressButtonStyle())
    }
}

struct ScalePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

struct GameBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.84, blue: 0.34),
                                Color(red: 0.94, green: 0.64, blue: 0.14)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(red: 0.28, green: 0.15, blue: 0.04), lineWidth: 2.0)
                    )

                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(Color(red: 0.12, green: 0.08, blue: 0.04))
            }
            .frame(width: 42, height: 32)
            .shadow(color: Color.black.opacity(0.35), radius: 2, x: 0, y: 2)
        }
        .buttonStyle(ScalePressButtonStyle())
    }
}

struct NightSkyBackdrop: View {
    private let stars: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (0.08, 0.15, 2.0, 0.7), (0.16, 0.28, 1.5, 0.5), (0.24, 0.12, 2.2, 0.8),
        (0.33, 0.24, 1.4, 0.4), (0.42, 0.10, 1.8, 0.6), (0.58, 0.14, 2.0, 0.7),
        (0.67, 0.26, 1.5, 0.5), (0.76, 0.11, 2.3, 0.85), (0.84, 0.22, 1.6, 0.55),
        (0.92, 0.16, 2.0, 0.75), (0.12, 0.48, 1.4, 0.45), (0.88, 0.46, 1.8, 0.6),
        (0.20, 0.62, 1.5, 0.4), (0.80, 0.58, 1.6, 0.45), (0.06, 0.74, 1.5, 0.35),
        (0.94, 0.72, 1.4, 0.35)
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.04, green: 0.06, blue: 0.20),
                        Color(red: 0.10, green: 0.14, blue: 0.36),
                        Color(red: 0.18, green: 0.22, blue: 0.44)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                ForEach(0..<stars.count, id: \.self) { idx in
                    let st = stars[idx]
                    Circle()
                        .fill(Color.white.opacity(st.3))
                        .frame(width: st.2, height: st.2)
                        .position(x: geo.size.width * st.0, y: geo.size.height * st.1)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct CharacterCreateView: View {
    @ObservedObject var store: GameConfigStore
    @State private var resetToast: Bool = false

    var body: some View {
        GeometryReader { geo in
            let compactHeight = geo.size.height < 380
            let panelWidth = min(max(296, geo.size.width * 0.37), 346)
            let stats = store.stats

            ZStack {
                NightSkyBackdrop()

                VStack {
                    HStack {
                        GameBackButton {
                            store.characterName = ""
                            store.hair = .teal
                            store.characterClass = .delta
                            store.weapon = .at
                            withAnimation(.easeInOut(duration: 0.2)) {
                                resetToast = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    resetToast = false
                                }
                            }
                        }

                        Spacer()

                        VStack(spacing: 1) {
                            Text("60 FPS")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(red: 0.45, green: 0.98, blue: 0.62))
                            Text("ARMY REBORN")
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.75))
                        }

                        Spacer()

                        Color.clear.frame(width: 42, height: 32)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)

                    Spacer()
                }

                VStack(spacing: compactHeight ? 6 : 8) {
                    VStack(spacing: compactHeight ? 7 : 9) {
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 1.0, green: 0.84, blue: 0.36),
                                            Color(red: 0.98, green: 0.70, blue: 0.20)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(Color(red: 0.36, green: 0.18, blue: 0.04), lineWidth: 1.8)
                                )

                            if store.characterName.isEmpty {
                                Text("Tên nhân vật")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(red: 0.42, green: 0.18, blue: 0.06).opacity(0.82))
                                    .padding(.horizontal, 12)
                                    .allowsHitTesting(false)
                            }

                            TextField("", text: $store.characterName)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.28, green: 0.10, blue: 0.02))
                                .padding(.horizontal, 12)
                                .disableAutocorrection(true)
                                .submitLabel(.done)
                        }
                        .frame(height: compactHeight ? 30 : 33)

                        HStack(spacing: 8) {
                            VStack(spacing: 2) {
                                Text("Số đạn: \(store.weapon.bulletCount)")
                                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                                    .foregroundColor(Color(red: 0.28, green: 0.12, blue: 0.05))

                                ChibiPreviewSKView(
                                    hair: store.hair,
                                    characterClass: store.characterClass,
                                    weapon: store.weapon
                                )
                                .frame(height: compactHeight ? 78 : 88)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: compactHeight ? 5 : 7) {
                                GameYellowButton(
                                    title: store.hair.displayName,
                                    height: compactHeight ? 28 : 31,
                                    fontSize: 13
                                ) {
                                    store.cycleHair()
                                }

                                GameYellowButton(
                                    title: store.characterClass.rawValue,
                                    height: compactHeight ? 28 : 31,
                                    fontSize: 13
                                ) {
                                    store.cycleClass()
                                }

                                GameYellowButton(
                                    title: store.weapon.rawValue,
                                    height: compactHeight ? 28 : 31,
                                    fontSize: 13
                                ) {
                                    store.cycleWeapon()
                                }
                            }
                            .frame(width: panelWidth * 0.47)
                        }

                        VStack(spacing: compactHeight ? 4 : 6) {
                            HStack(spacing: 6) {
                                StatBadgeCell(iconName: "stat_heart", value: stats.hp)
                                StatBadgeCell(iconName: "stat_shield", value: stats.armor)
                                StatBadgeCell(iconName: "stat_damage", value: stats.damage)
                            }
                            HStack(spacing: 6) {
                                StatBadgeCell(iconName: "stat_star", value: stats.star)
                                StatBadgeCell(iconName: "stat_team", value: stats.team)
                                StatBadgeCell(iconName: "stat_range", value: stats.range)
                            }
                        }
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, compactHeight ? 9 : 11)
                    .frame(width: panelWidth)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.05, green: 0.62, blue: 0.90),
                                        Color(red: 0.04, green: 0.52, blue: 0.82)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color(red: 0.02, green: 0.34, blue: 0.58), lineWidth: 2.6)
                            )
                            .shadow(color: Color.black.opacity(0.45), radius: 10, x: 0, y: 5)
                    )

                    GameYellowButton(
                        title: "Bắt đầu",
                        height: compactHeight ? 32 : 35,
                        fontSize: 15
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            store.isInLobby = true
                        }
                    }
                    .frame(width: 136)
                }
                .padding(.top, 16)

                if resetToast {
                    VStack {
                        Spacer()
                        Text("Đã đặt lại cấu hình mặc định")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.75))
                            .cornerRadius(8)
                            .padding(.bottom, 10)
                    }
                    .transition(.opacity)
                }
            }
        }
    }
}

struct StatBadgeCell: View {
    let iconName: String
    let value: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(iconName)
                .resizable()
                .interpolation(.high)
                .frame(width: 24, height: 24)
            Text("\(value)")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundColor(Color(red: 0.34, green: 0.13, blue: 0.04))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}
