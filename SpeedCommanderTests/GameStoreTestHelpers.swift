import XCTest

@testable import SpeedCommander

struct FixedDateProvider: DateProviding {
    let value: Date

    func now() -> Date {
        value
    }
}

struct PredictableRandomizer: Randomizing {
    let value: Int

    func int(in range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    func bool() -> Bool {
        value % 2 == 0
    }

    func element<T>(from values: [T]) -> T? {
        values.first
    }
}

@MainActor
final class SilentSoundPlayer: SoundPlaying {
    var isEnabled = false

    func play(_ name: String) {}
}

@MainActor
final class NoopHapticsProvider: HapticsProviding {
    func light() {}
    func medium() {}
    func heavy() {}
    func tick() {}
    func success() {}
    func warning() {}
    func error() {}
}

class GameStoreTestBase: XCTestCase {
    var temporaryDirectories: [URL] = []
    var suiteNames: [String] = []

    override func tearDownWithError() throws {
        let fileManager = FileManager.default
        for directory in temporaryDirectories {
            try? fileManager.removeItem(at: directory)
        }
        for suiteName in suiteNames {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
        }
        temporaryDirectories.removeAll()
        suiteNames.removeAll()
        try super.tearDownWithError()
    }

    @MainActor
    func makeStore(
        loadResult: PersistenceLoadResult = PersistenceLoadResult(
            state: AppState.fresh { $0.first?.id },
            history: [],
            recoveryMessages: []
        ),
        dateProvider: any DateProviding = FixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
        randomizer: any Randomizing = PredictableRandomizer(value: 1),
        invariantFailureHandler: @escaping (String) -> Void = { _ in }
    ) throws -> GameStore {
        let persistence = try makePersistence()
        return GameStore(
            persistence: persistence,
            loadResult: loadResult,
            startTicker: false,
            soundPlayer: SilentSoundPlayer(),
            haptics: NoopHapticsProvider(),
            dateProvider: dateProvider,
            randomizer: randomizer,
            invariantFailureHandler: invariantFailureHandler
        )
    }

    @MainActor
    func makeBlockingPersistence() throws -> AppPersistence {
        let fileManager = FileManager.default
        let tempDirectory = fileManager.temporaryDirectory
            .appendingPathComponent("SpeedCommanderBlockingPersistence-\(UUID().uuidString)", isDirectory: true)
        let blockingFile = tempDirectory.appendingPathComponent("blocked")
        try fileManager.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        try Data("blocked".utf8).write(to: blockingFile)
        temporaryDirectories.append(tempDirectory)

        return AppPersistence(baseDirectoryURL: blockingFile)
    }

    @MainActor
    func makePersistence() throws -> AppPersistence {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpeedCommanderTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        temporaryDirectories.append(directory)

        let suiteName = "SpeedCommanderTests.\(UUID().uuidString)"
        suiteNames.append(suiteName)
        let userDefaults = UserDefaults(suiteName: suiteName) ?? .standard
        userDefaults.removePersistentDomain(forName: suiteName)

        return AppPersistence(
            fileManager: .default,
            baseDirectoryURL: directory,
            userDefaults: userDefaults
        )
    }

}

@MainActor
func gameStoreWaitUntil(
    _ message: @autoclosure () -> String,
    timeoutNanoseconds: UInt64 = 6_000_000_000,
    condition: @escaping @MainActor () -> Bool,
    file: StaticString = #filePath,
    line: UInt = #line
) async {
    let deadline = DispatchTime.now().uptimeNanoseconds + timeoutNanoseconds
    while DispatchTime.now().uptimeNanoseconds < deadline {
        if condition() {
            return
        }
        await Task.yield()
        try? await Task.sleep(nanoseconds: 10_000_000)
    }
    XCTFail(message(), file: file, line: line)
}
