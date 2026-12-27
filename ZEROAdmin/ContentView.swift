import SwiftUI

struct ContentView: View {
    @StateObject private var store = ZeroAdminStore()

    var body: some View {
        let palette = store.palette
        let isHazard = store.powerPhase.isHazardVisible

        ZStack {
            // Nền thép tối sâu màn ảnh rạp kèm lưới vi mô tinh tế
            ZeroTheme.bgOuter
                .ignoresSafeArea()

            Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                var grid = Path()
                let step: CGFloat = 28
                var x: CGFloat = 0
                while x < size.width {
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: size.height))
                    x += step
                }
                var y: CGFloat = 0
                while y < size.height {
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                context.stroke(grid, with: .color(palette.primaryAccent.opacity(0.032)), lineWidth: 0.5)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                if isHazard {
                    ZeroHazardStripeBar(
                        height: 6,
                        speed: store.powerPhase == .lockdown ? 40.0 : 28.0
                    )
                    .transition(.opacity)
                }

                VStack(spacing: 7) {
                    ZeroLogoCardView(store: store)

                    ZeroStatusCardView(store: store)

                    ZStack {
                        if store.isDetailExpanded {
                            ZeroServerDetailView(store: store)
                                .zIndex(4)
                                .transition(
                                    .asymmetric(
                                        insertion: .move(edge: .top).combined(with: .opacity),
                                        removal: .move(edge: .top).combined(with: .opacity)
                                    )
                                )
                        } else if store.activeSection == .accounts {
                            ZeroAccountListView(store: store)
                                .zIndex(3)
                                .transition(
                                    .asymmetric(
                                        insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .trailing).combined(with: .opacity)
                                    )
                                )
                        } else if store.activeSection == .power {
                            ZeroPowerControlView(store: store)
                                .zIndex(2)
                                .transition(
                                    .asymmetric(
                                        insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .trailing).combined(with: .opacity)
                                    )
                                )
                        } else {
                            ZeroServerMenuSectionView(store: store)
                                .zIndex(1)
                                .transition(
                                    .asymmetric(
                                        insertion: .move(edge: .leading).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)
                                    )
                                )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .animation(.spring(response: 0.34, dampingFraction: 0.85), value: store.isDetailExpanded)
                    .animation(.spring(response: 0.32, dampingFraction: 0.86), value: store.activeSection)
                }
                .padding(.horizontal, 9)
                .padding(.top, isHazard ? 5 : 4)
                .padding(.bottom, isHazard ? 5 : 4)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                if isHazard {
                    ZeroHazardStripeBar(
                        height: 6,
                        speed: store.powerPhase == .lockdown ? 40.0 : 28.0
                    )
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: isHazard)

            if let message = store.toastMessage {
                VStack {
                    Spacer()
                    Text(message)
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8.5)
                        .background(ZeroTheme.bgArmorDeep.opacity(0.96))
                        .clipShape(ZeroChamferedShape(cut: 6))
                        .overlay(
                            ZeroChamferedShape(cut: 6)
                                .stroke(palette.primaryAccent.opacity(0.9), lineWidth: 1.1)
                        )
                        .shadow(color: palette.primaryAccent.opacity(0.32), radius: 10, y: 3)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 22)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(.dark)
    }
}
