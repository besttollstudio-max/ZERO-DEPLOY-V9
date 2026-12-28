import SwiftUI
import SpriteKit

final class LobbyController: ObservableObject {
    let scene = LobbyScene(size: CGSize(width: 844, height: 390))
    @Published var liveFPS: Int = 60
    @Published var moveState: String = "Đứng"
    @Published var activeDirection: Int = 0 // -1 left, 0 none, +1 right

    init() {
        scene.onHUDUpdate = { [weak self] fps, state in
            self?.liveFPS = fps
            self?.moveState = state
        }
    }

    func apply(store: GameConfigStore) {
        scene.configurePlayer(
            name: store.resolvedName,
            hair: store.hair,
            characterClass: store.characterClass,
            weapon: store.weapon
        )
    }

    func setDirection(_ dir: Int) {
        if activeDirection != dir {
            activeDirection = dir
            scene.moveDirection = CGFloat(dir)
        }
    }

    func triggerAction() {
        scene.triggerJumpAction()
    }
}

struct LobbySKView: UIViewRepresentable {
    let scene: LobbyScene

    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.preferredFramesPerSecond = 60
        view.ignoresSiblingOrder = true
        view.showsFPS = false
        view.showsNodeCount = false
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ uiView: SKView, context: Context) {
        // Scene drives its own 60 FPS game loop
    }
}

/// Slide-friendly Left/Right pad: hold either arrow or glide thumb smoothly between them!
struct DirectionalPadView: View {
    let activeDirection: Int
    let onDirectionChange: (Int) -> Void

    private let buttonSize: CGFloat = 58
    private let gap: CGFloat = 14

    var body: some View {
        let totalWidth = buttonSize * 2 + gap

        HStack(spacing: gap) {
            arrowCircle(systemName: "arrowtriangle.left.fill", isActive: activeDirection == -1)
            arrowCircle(systemName: "arrowtriangle.right.fill", isActive: activeDirection == 1)
        }
        .frame(width: totalWidth, height: buttonSize)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let x = value.location.x
                    if x < totalWidth * 0.48 {
                        onDirectionChange(-1)
                    } else if x > totalWidth * 0.52 {
                        onDirectionChange(1)
                    }
                }
                .onEnded { _ in
                    onDirectionChange(0)
                }
        )
    }

    private func arrowCircle(systemName: String, isActive: Bool) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: isActive
                            ? [Color(red: 1.0, green: 0.90, blue: 0.45), Color(red: 0.98, green: 0.68, blue: 0.14)]
                            : [Color(red: 1.0, green: 0.82, blue: 0.30).opacity(0.92), Color(red: 0.92, green: 0.60, blue: 0.12).opacity(0.92)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    Circle()
                        .stroke(Color(red: 0.28, green: 0.14, blue: 0.04), lineWidth: 2.6)
                )

            Image(systemName: systemName)
                .font(.system(size: 22, weight: .black))
                .foregroundColor(Color(red: 0.26, green: 0.11, blue: 0.03))
        }
        .frame(width: buttonSize, height: buttonSize)
        .scaleEffect(isActive ? 0.92 : 1.0)
        .shadow(color: Color.black.opacity(0.35), radius: 3, x: 0, y: 2)
        .animation(.easeOut(duration: 0.08), value: isActive)
    }
}

struct LobbyView: View {
    @ObservedObject var store: GameConfigStore
    @StateObject private var controller = LobbyController()

    var body: some View {
        ZStack {
            LobbySKView(scene: controller.scene)
                .ignoresSafeArea()

            // Top HUD bar
            VStack {
                HStack {
                    GameBackButton {
                        controller.setDirection(0)
                        withAnimation(.easeInOut(duration: 0.2)) {
                            store.isInLobby = false
                        }
                    }

                    Spacer()

                    HStack(spacing: 10) {
                        Text("\(controller.liveFPS) FPS")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(red: 0.40, green: 0.96, blue: 0.58))

                        Text("•")
                            .foregroundColor(.white.opacity(0.4))

                        Text("\(store.characterClass.rawValue) / \(store.weapon.rawValue)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(red: 0.34, green: 0.84, blue: 0.98))

                        Text("•")
                            .foregroundColor(.white.opacity(0.4))

                        Text(controller.moveState)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(red: 0.98, green: 0.78, blue: 0.28))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Color(red: 0.05, green: 0.06, blue: 0.10).opacity(0.75))
                    .overlay(
                        Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .clipShape(Capsule())

                    Spacer()

                    Color.clear.frame(width: 44, height: 34)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                Spacer()

                // Bottom Game Controls (Left/Right yellow pad bottom-left, Action circle bottom-right)
                HStack(alignment: .bottom) {
                    DirectionalPadView(activeDirection: controller.activeDirection) { dir in
                        controller.setDirection(dir)
                    }

                    Spacer()

                    Button {
                        controller.triggerAction()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 1.0, green: 0.84, blue: 0.34),
                                            Color(red: 0.93, green: 0.62, blue: 0.12)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(
                                    Circle()
                                        .stroke(Color(red: 0.28, green: 0.14, blue: 0.04), lineWidth: 2.6)
                                )

                            Image(systemName: "arrow.up")
                                .font(.system(size: 22, weight: .black))
                                .foregroundColor(Color(red: 0.26, green: 0.11, blue: 0.03))
                        }
                        .frame(width: 60, height: 60)
                        .shadow(color: Color.black.opacity(0.35), radius: 3, x: 0, y: 2)
                    }
                    .buttonStyle(ScalePressButtonStyle())
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
        }
        .onAppear {
            controller.apply(store: store)
        }
        .onDisappear {
            controller.setDirection(0)
        }
    }
}
