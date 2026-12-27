import SwiftUI

struct ContentView: View {
    @StateObject private var store = ZeroAdminStore()

    var body: some View {
        let palette = store.palette
        let isHazard = store.powerPhase.isHazardVisible

        ZStack {
            ZeroTheme.bgOuter
                .ignoresSafeArea()

            VStack(spacing: 0) {
                if isHazard {
                    ZeroHazardStripeBar(
                        height: 6,
                        speed: store.powerPhase == .lockdown ? 40.0 : 28.0
                    )
                    .transition(.opacity)
                }

                VStack(spacing: 9) {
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
                    .animation(.spring(response: 0.36, dampingFraction: 0.85), value: store.isDetailExpanded)
                    .animation(.spring(response: 0.34, dampingFraction: 0.86), value: store.activeSection)
                }
                .padding(.horizontal, 12)
                .padding(.top, isHazard ? 6 : 6)
                .padding(.bottom, isHazard ? 6 : 8)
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
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(ZeroTheme.bgInput)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(palette.primaryAccent.opacity(0.75), lineWidth: 1.05)
                        )
                        .shadow(color: Color.black.opacity(0.6), radius: 10, y: 4)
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
