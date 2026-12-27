import SwiftUI

struct ContentView: View {
    @StateObject private var store = ZeroAdminStore()

    var body: some View {
        let isHazard = store.powerPhase.isHazardVisible

        ZStack {
            ZeroTheme.bgOuter
                .ignoresSafeArea()

            VStack(spacing: 0) {
                if isHazard {
                    ZeroHazardStripeBar(
                        height: 6,
                        speed: store.powerPhase == .lockdown ? 38.0 : 26.0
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
                                .transition(.opacity)
                        } else if store.activeSection == .accounts {
                            ZeroAccountListView(store: store)
                                .zIndex(3)
                                .transition(.opacity)
                        } else if store.activeSection == .power {
                            ZeroPowerControlView(store: store)
                                .zIndex(2)
                                .transition(.opacity)
                        } else {
                            ZeroServerMenuSectionView(store: store)
                                .zIndex(1)
                                .transition(.opacity)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .animation(.easeInOut(duration: 0.22), value: store.isDetailExpanded)
                    .animation(.easeInOut(duration: 0.22), value: store.activeSection)
                }
                .padding(.horizontal, 10)
                .padding(.top, 5)
                .padding(.bottom, 5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                if isHazard {
                    ZeroHazardStripeBar(
                        height: 6,
                        speed: store.powerPhase == .lockdown ? 38.0 : 26.0
                    )
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.22), value: isHazard)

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
                                .stroke(ZeroTheme.hazardYellow.opacity(0.9), lineWidth: 1.1)
                        )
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
