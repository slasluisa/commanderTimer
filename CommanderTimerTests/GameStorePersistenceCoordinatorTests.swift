import XCTest

@testable import CommanderTimer

final class GameStorePersistenceCoordinatorTests: GameStoreTestBase {

    @MainActor
    func testPersistenceCoordinatorPersistImmediatelyAppendsRecoveryMessageOnSaveFailure() throws {
        let persistence = try makeBlockingPersistence()
        let store = GameStore(
            persistence: persistence,
            loadResult: PersistenceLoadResult(
                state: AppState.fresh { $0.first?.id },
                history: [],
                recoveryMessages: []
            ),
            startTicker: false,
            soundPlayer: SilentSoundPlayer(),
            haptics: NoopHapticsProvider(),
            dateProvider: FixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
            randomizer: PredictableRandomizer(value: 1),
            invariantFailureHandler: { _ in }
        )

        store.persistenceCoordinator.persistImmediately(reason: "test_failure")

        XCTAssertNotNil(persistence.lastSaveErrorMessage)
        XCTAssertEqual(
            store.persistenceRecoveryMessages,
            ["Could not save the latest game changes. Recent progress may be lost if the app closes."]
        )
    }
}
