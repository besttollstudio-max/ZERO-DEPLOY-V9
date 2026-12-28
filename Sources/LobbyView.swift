import SwiftUI
import SpriteKit

final class LobbyController: ObservableObject {
    let scene = LobbyScene(size: CGSize(width: 844, height: 390))
    @Published var liveFPS: Int = 60
    @Published var moveState: String = "Đứng"
    @Published var activeDirection: Int = 0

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

    func triggerInteract() {
        scene.triggerInteractPulse()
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

    func updateUIView(_ uiView: SKView, context: Context) {}
}

/// Original Mobi Army 3 style Left/Right arrow buttons (supports press-hold & thumb-glide).
struct DirectionalPadView: View {
    let activeDirection: Int
    let onDirectionChange: (Int) -> Void

    private let buttonW: CGFloat = 52
    private let buttonH: CGFloat = 58
    private let gap: CGFloat = 18

    var body: some View {
        let totalWidth = buttonW * 2 + gap

        HStack(spacing: gap) {
            arrowButton(pointingLeft: true, isActive: activeDirection == -1)
            arrowButton(pointingLeft: false, isActive: activeDirection == 1)
        }
        .frame(width: totalWidth, height: buttonH)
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

    private func arrowButton(pointingLeft: Bool, isActive: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isActive
                            ? [Color(red: 1.0, green: 0.92, blue: 0.46), Color(red: 0.98, green: 0.72, blue: 0.16)]
                            : [Color(red: 0.96, green: 0.80, blue: 0.30).opacity(0.62), Color(red: 0.86, green: 0.62, blue: 0.14).opacity(0.62)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(red: 0.22, green: 0.12, blue: 0.04).opacity(0.85), lineWidth: 2.2)
                )

            Image(systemName: pointingLeft ? "arrowtriangle.left.fill" : "arrowtriangle.right.fill")
                .font(.system(size: 22, weight: .black))
                .foregroundColor(Color(red: 0.26, green: 0.13, blue: 0.04).opacity(isActive ? 1.0 : 0.85))
        }
        .frame(width: buttonW, height: buttonH)
        .scaleEffect(isActive ? 0.93 : 1.0)
        .shadow(color: isActive ? Color.yellow.opacity(0.35) : Color.black.opacity(0.3), radius: isActive ? 6 : 2, x: 0, y: 2)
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

                    Color.clear.frame(width: 42, height: 32)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                Spacer()

                HStack(alignment: .bottom) {
                    DirectionalPadView(activeDirection: controller.activeDirection) { dir in
                        controller.setDirection(dir)
                    }

                    Spacer()

                    // Plain translucent yellow interact circle matching original lobby (no jump!)
                    Button {
                        controller.triggerInteract()
                    } label: {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.96, green: 0.80, blue: 0.30).opacity(0.62),
                                        Color(red: 0.86, green: 0.62, blue: 0.14).opacity(0.62)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                Circle()
                                    .stroke(Color(red: 0.22, green: 0.12, blue: 0.04).opacity(0.85), lineWidth: 2.2)
                            )
                            .frame(width: 54, height: 54)
                            .shadow(color: Color.black.opacity(0.3), radius: 2, x: 0, y: 2)
                    }
                    .buttonStyle(ScalePressButtonStyle())
                }
                .padding(.horizontal, 26)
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
