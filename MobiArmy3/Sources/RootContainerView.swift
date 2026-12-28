import SwiftUI

struct RootContainerView: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()

            switch state.screen {
            case .login:
                LoginSelectionView()
            case .arena:
                ArenaView()
            }

            if state.showModPanel {
                ModPanelView()
                    .transition(.opacity)
                    .zIndex(20)
            }
        }
    }
}
