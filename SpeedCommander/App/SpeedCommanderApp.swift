import CoreText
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

enum BundledFontRegistrar {
    static func registerFonts(bundle: Bundle = .main) {
        registerFont(named: "Cinzel", extension: "ttf", bundle: bundle)
    }

    private static func registerFont(named name: String, extension fileExtension: String, bundle: Bundle) {
        guard let url = bundle.url(forResource: name, withExtension: fileExtension) else { return }

        var error: Unmanaged<CFError>?
        let didRegister = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)

        if didRegister == false,
           let registrationError = error?.takeRetainedValue() as Error?,
           (registrationError as NSError).code != CTFontManagerError.alreadyRegistered.rawValue
        {
            assertionFailure("Failed to register bundled font: \(registrationError.localizedDescription)")
        }
    }
}

@main
struct SpeedCommanderApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var store = GameStore(startTicker: false)
    @StateObject private var clockTicker = ClockTicker()

    init() {
        BundledFontRegistrar.registerFonts()
        _ = LaunchPerformanceTracker.shared
        DiagnosticsCenter.shared.startMetricKitCollection()
    }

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

@MainActor
final class LaunchPerformanceTracker {
    static let shared = LaunchPerformanceTracker()
    static let interactiveBattlefieldFileName = "launch-interactive-battlefield-seconds.txt"

    private let metricFileURL: URL?
    private let startUptime: TimeInterval
    private var didRecordInteractiveBattlefield = false

    private init(processInfo: ProcessInfo = .processInfo) {
        metricFileURL = processInfo.environment["SPEED_COMMANDER_PERSISTENCE_DIR"].map {
            URL(fileURLWithPath: $0, isDirectory: true).appendingPathComponent(Self.interactiveBattlefieldFileName)
        }
        startUptime = processInfo.systemUptime
        if let metricFileURL {
            try? FileManager.default.removeItem(at: metricFileURL)
        }
    }

    func recordInteractiveBattlefieldIfNeeded() {
        guard didRecordInteractiveBattlefield == false else { return }
        didRecordInteractiveBattlefield = true
        let elapsed = ProcessInfo.processInfo.systemUptime - startUptime
        guard let metricFileURL else { return }
        try? FileManager.default.createDirectory(
            at: metricFileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? Data(String(elapsed).utf8).write(to: metricFileURL, options: .atomic)
    }
}
