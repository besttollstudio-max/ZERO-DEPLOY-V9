import SwiftUI
import UIKit

final class ArmyAppDelegate: NSObject, UIApplicationDelegate {
    static var orientationLock: UIInterfaceOrientationMask = .landscape

    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        return ArmyAppDelegate.orientationLock
    }
}

@main
struct MobiArmy3App: App {
    @UIApplicationDelegateAdaptor(ArmyAppDelegate.self) var appDelegate
    @StateObject private var gameState = GameState()

    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(gameState)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
        }
    }
}
