import SwiftUI
import UIKit

class AppDelegate: NSObject, UIApplicationDelegate {
    static var orientationLock: UIInterfaceOrientationMask = .all

    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?)
        -> UIInterfaceOrientationMask
    {
        AppDelegate.orientationLock
    }
}

@main
struct CommanderTimerApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task {
                    DiagnosticsCenter.shared.appDidLaunch()
                }
                .onChange(of: scenePhase) { _, newValue in
                    switch newValue {
                    case .active:
                        DiagnosticsCenter.shared.appDidBecomeActive()
                    case .background:
                        DiagnosticsCenter.shared.appDidEnterBackground()
                        store.handleAppDidEnterBackground()
                    case .inactive:
                        break
                    @unknown default:
                        break
                    }
                }
        }
    }
}
