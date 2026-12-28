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
        scene.triggerInteractAction()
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

/// Custom rounded triangle shape matching the exact original Mobi Army 3 Left/Right lobby controls!
struct RoundedArrowShape: Shape {
    let pointingLeft: Bool

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let r: CGFloat = 9.0
        let tip: CGPoint
        let topCorner: CGPoint
        let botCorner: CGPoint

        if pointingLeft {
            tip = CGPoint(x: 2, y: h * 0.5)
            topCorner = CGPoint(x: w - 2, y: 2)
            botCorner = CGPoint(x: w - 2, y: h - 2)
        } else {
            tip = CGPoint(x: w - 2, y: h * 0.5)
            topCorner = CGPoint(x: 2, y: 2)
            botCorner = CGPoint(x: 2, y: h - 2)
        }

        var path = Path()
        let midBase = CGPoint(x: (topCorner.x + botCorner.x) * 0.5, y: (topCorner.y + botCorner.y) * 0.5)
        path.move(to: midBase)
        path.addArc(tangent1End: topCorner, tangent2End: tip, radius: r)
        path.addArc(tangent1End: tip, tangent2End: botCorner, radius: r)
        path.addArc(tangent1End: botCorner, tangent2End: topCorner, radius: r)
        path.closeSubpath()
        return path
    }
}

struct DirectionalPadView: View {
    let activeDirection: Int
    let onDirectionChange: (Int) -> Void

    private let arrowW: CGFloat = 48
    private let arrowH: CGFloat = 58
    private let gap: CGFloat = 22

    var body: some View {
        let totalWidth = arrowW * 2 + gap

        HStack(spacing: gap) {
            arrowItem(pointingLeft: true, isActive: activeDirection == -1)
            arrowItem(pointingLeft: false, isActive: activeDirection == 1)
        }
        .frame(width: totalWidth, height: arrowH)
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

    private func arrowItem(pointingLeft: Bool, isActive: Bool) -> some View {
        ZStack {
            RoundedArrowShape(pointingLeft: pointingLeft)
                .fill(
                    LinearGradient(
                        colors: isActive
                            ? [Color(red: 1.0, green: 0.96, blue: 0.62), Color(red: 0.98, green: 0.78, blue: 0.22)]
                            : [Color(red: 0.94, green: 0.78, blue: 0.30).opacity(0.68), Color(red: 0.82, green: 0.60, blue: 0.16).opacity(0.68)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            RoundedArrowShape(pointingLeft: pointingLeft)
                .stroke(Color(red: 0.18, green: 0.10, blue: 0.03).opacity(0.88), lineWidth: 2.2)
        }
        .frame(width: arrowW, height: arrowH)
        .scaleEffect(isActive ? 0.93 : 1.0)
        .shadow(color: isActive ? Color.yellow.opacity(0.55) : Color.black.opacity(0.35), radius: isActive ? 8 : 2, x: 0, y: 2)
        .animation(.easeOut(duration: 0.07), value: isActive)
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

                // Controls sit cleanly INSIDE the elevated dark grey brick floor band!
                HStack(alignment: .bottom) {
                    DirectionalPadView(activeDirection: controller.activeDirection) { dir in
                        controller.setDirection(dir)
                    }

                    Spacer()

                    Button {
                        controller.triggerInteract()
                    } label: {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.94, green: 0.78, blue: 0.30).opacity(0.68),
                                        Color(red: 0.82, green: 0.60, blue: 0.16).opacity(0.68)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                Circle()
                                    .stroke(Color(red: 0.18, green: 0.10, blue: 0.03).opacity(0.88), lineWidth: 2.2)
                            )
                            .frame(width: 54, height: 54)
                            .shadow(color: Color.black.opacity(0.35), radius: 2, x: 0, y: 2)
                    }
                    .buttonStyle(ScalePressButtonStyle())
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 18)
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
