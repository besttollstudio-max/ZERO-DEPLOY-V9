import SwiftUI

struct ContentView: View {
    @StateObject private var store = GameConfigStore()

    var body: some View {
        ZStack {
            if store.isInLobby {
                LobbyView(store: store)
                    .transition(.opacity)
            } else {
                CharacterCreateView(store: store)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
    }
}
