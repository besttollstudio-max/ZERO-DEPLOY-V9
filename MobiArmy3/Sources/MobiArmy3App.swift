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
    @StateObject private var viewModel = CharacterSelectViewModel()

    var body: some Scene {
        WindowGroup {
            Group {
                switch viewModel.route {
                case .title:
                    TitleSplashView(viewModel: viewModel)
                case .characterSelect:
                    CharacterSelectView(viewModel: viewModel)
                case .lobbyReady:
                    LobbyReadyView(viewModel: viewModel)
                }
            }
            .preferredColorScheme(.dark)
            .statusBarHidden(true)
        }
    }
}
