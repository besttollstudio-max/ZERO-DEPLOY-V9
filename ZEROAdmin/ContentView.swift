import SwiftUI

struct ContentView: View {
    @StateObject private var store = ZeroAdminStore()

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter
                .ignoresSafeArea()

            VStack(spacing: 10) {
                ZeroLogoCardView(powerPhase: store.powerPhase)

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
                .animation(.spring(response: 0.36, dampingFraction: 0.85), value: store.isDetailExpanded)
                .animation(.spring(response: 0.34, dampingFraction: 0.86), value: store.activeSection)
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            if let message = store.toastMessage {
                VStack {
                    Spacer()
                    Text(message)
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(ZeroTheme.bgInput)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(ZeroTheme.borderActive, lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.55), radius: 10, y: 4)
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
