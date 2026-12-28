import SwiftUI
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        return .landscape
    }
}

@main
struct MobiArmy3App: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var session = GameSession()

    var body: some Scene {
        WindowGroup {
            Group {
                if session.isInLobby {
                    LobbyView(session: session)
                        .transition(.opacity)
                } else {
                    CreateCharacterView(session: session)
                        .transition(.opacity)
                }
            }
            .preferredColorScheme(.dark)
            .statusBar(hidden: true)
        }
    }
}
