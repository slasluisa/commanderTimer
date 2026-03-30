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
    @StateObject private var store = GameStore(startTicker: false)
    @StateObject private var clockTicker = ClockTicker()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(clockTicker)
                .task {
                    DiagnosticsCenter.shared.appDidLaunch()
                }
                .onReceive(clockTicker.$now.dropFirst()) { value in
                    store.handleTick(value)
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
