import SwiftUI
import SpriteKit

final class LobbyController: ObservableObject {
    let scene = LobbyScene(size: CGSize(width: 844, height: 390))
    @Published var liveFPS: Int = 60
    @Published var moveState: String = "Đứng"
    @Published var aimMode: AimMode = .rest
    @Published var activeDirection: Int = 0

    init() {
        scene.onHUDUpdate = { [weak self] fps, state, aim in
            self?.liveFPS = fps
            self?.moveState = state
            self?.aimMode = aim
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
            if dir != 0 {
                aimMode = .rest
                moveState = "Chạy"
            }
        }
    }

    func aimUp() {
        setDirection(0)
        aimMode = scene.stepAimUp()
        moveState = aimMode.label
    }

    func aimDown() {
        setDirection(0)
        aimMode = scene.stepAimDown()
        moveState = aimMode.label
    }

    func fire() {
        setDirection(0)
        aimMode = scene.triggerShootAction()
        moveState = aimMode.label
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

struct RoundedArrowShape: Shape {
    enum Direction { case left, right, up, down }
    let direction: Direction

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let r: CGFloat = min(w, h) * 0.16
        let p1: CGPoint
        let p2: CGPoint
        let p3: CGPoint

        switch direction {
        case .left:
            p1 = CGPoint(x: 2, y: h * 0.5)
            p2 = CGPoint(x: w - 2, y: 2)
            p3 = CGPoint(x: w - 2, y: h - 2)
        case .right:
            p1 = CGPoint(x: w - 2, y: h * 0.5)
            p2 = CGPoint(x: 2, y: 2)
            p3 = CGPoint(x: 2, y: h - 2)
        case .up:
            p1 = CGPoint(x: w * 0.5, y: 2)
            p2 = CGPoint(x: w - 2, y: h - 2)
            p3 = CGPoint(x: 2, y: h - 2)
        case .down:
            p1 = CGPoint(x: w * 0.5, y: h - 2)
            p2 = CGPoint(x: w - 2, y: 2)
            p3 = CGPoint(x: 2, y: 2)
        }

        var path = Path()
        let mid23 = CGPoint(x: (p2.x + p3.x) * 0.5, y: (p2.y + p3.y) * 0.5)
        path.move(to: mid23)
        path.addArc(tangent1End: p2, tangent2End: p1, radius: r)
        path.addArc(tangent1End: p1, tangent2End: p3, radius: r)
        path.addArc(tangent1End: p3, tangent2End: p2, radius: r)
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
            arrowItem(dir: .left, isActive: activeDirection == -1)
            arrowItem(dir: .right, isActive: activeDirection == 1)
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

    private func arrowItem(dir: RoundedArrowShape.Direction, isActive: Bool) -> some View {
        ZStack {
            RoundedArrowShape(direction: dir)
                .fill(
                    LinearGradient(
                        colors: isActive
                            ? [Color(red: 1.0, green: 0.96, blue: 0.62), Color(red: 0.98, green: 0.78, blue: 0.22)]
                            : [Color(red: 0.94, green: 0.78, blue: 0.30).opacity(0.68), Color(red: 0.82, green: 0.60, blue: 0.16).opacity(0.68)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            RoundedArrowShape(direction: dir)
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
                // Top HUD Bar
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

                // Bottom Controls sitting cleanly inside the elevated 3-row stone brick band
                HStack(alignment: .bottom) {
                    // Bottom-Left: Left / Right Run Pad
                    DirectionalPadView(activeDirection: controller.activeDirection) { dir in
                        controller.setDirection(dir)
                    }

                    Spacer()

                    // Bottom-Right: Compact Aim Up/Down + Fire Circle (test Straight, Diagonal, Up, Recoil!)
                    HStack(alignment: .center, spacing: 14) {
                        VStack(spacing: 8) {
                            Button {
                                controller.aimUp()
                            } label: {
                                ZStack {
                                    RoundedArrowShape(direction: .up)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.96, green: 0.82, blue: 0.34).opacity(controller.aimMode == .straightUp ? 0.38 : 0.78),
                                                    Color(red: 0.84, green: 0.62, blue: 0.16).opacity(controller.aimMode == .straightUp ? 0.38 : 0.78)
                                                ],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                    RoundedArrowShape(direction: .up)
                                        .stroke(Color(red: 0.18, green: 0.10, blue: 0.03).opacity(0.85), lineWidth: 2.0)
                                }
                                .frame(width: 36, height: 28)
                            }
                            .buttonStyle(ScalePressButtonStyle())

                            Button {
                                controller.aimDown()
                            } label: {
                                ZStack {
                                    RoundedArrowShape(direction: .down)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.96, green: 0.82, blue: 0.34).opacity(controller.aimMode == .rest ? 0.38 : 0.78),
                                                    Color(red: 0.84, green: 0.62, blue: 0.16).opacity(controller.aimMode == .rest ? 0.38 : 0.78)
                                                ],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                    RoundedArrowShape(direction: .down)
                                        .stroke(Color(red: 0.18, green: 0.10, blue: 0.03).opacity(0.85), lineWidth: 2.0)
                                }
                                .frame(width: 36, height: 28)
                            }
                            .buttonStyle(ScalePressButtonStyle())
                        }

                        // Main Yellow Fire Button
                        Button {
                            controller.fire()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 1.0, green: 0.84, blue: 0.34).opacity(0.82),
                                                Color(red: 0.90, green: 0.60, blue: 0.14).opacity(0.82)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .overlay(
                                        Circle()
                                            .stroke(Color(red: 0.20, green: 0.10, blue: 0.03).opacity(0.90), lineWidth: 2.4)
                                    )

                                Image(systemName: "scope")
                                    .font(.system(size: 22, weight: .black))
                                    .foregroundColor(Color(red: 0.28, green: 0.12, blue: 0.03))
                            }
                            .frame(width: 58, height: 58)
                            .shadow(color: Color.black.opacity(0.35), radius: 3, x: 0, y: 2)
                        }
                        .buttonStyle(ScalePressButtonStyle())
                    }
                }
                .padding(.horizontal, 28)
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
