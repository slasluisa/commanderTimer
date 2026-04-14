import XCTest

@testable import SpeedCommander

private enum ModesStubError: Error {
    case forced
    case service(ScryfallServiceError)
}

private actor ModesStubCardService: CardSearching {
    private let searchResults: [String: Result<[ScryfallCard], ModesStubError>]
    private let namedResults: [String: Result<ScryfallCard, ModesStubError>]

    private(set) var searchQueries: [String] = []
    private(set) var namedRequests: [String] = []

    init(
        searchResults: [String: Result<[ScryfallCard], ModesStubError>] = [:],
        namedResults: [String: Result<ScryfallCard, ModesStubError>] = [:]
    ) {
        self.searchResults = searchResults
        self.namedResults = namedResults
    }

    func searchCards(query: String) async throws -> [ScryfallCard] {
        searchQueries.append(query)
        return try resolve(searchResults[query, default: .success([])])
    }

    func printings(for uriString: String) async throws -> [ScryfallCard] {
        []
    }

    func namedCard(exact: String) async throws -> ScryfallCard {
        namedRequests.append(exact)
        return try resolve(namedResults[exact, default: .failure(.forced)])
    }

    private func resolve<T>(_ result: Result<T, ModesStubError>) throws -> T {
        switch result {
        case .success(let value):
            return value
        case .failure(.forced):
            throw ModesStubError.forced
        case .failure(.service(let error)):
            throw error
        }
    }
}

@MainActor
final class ModesViewModelTests: XCTestCase {
    private var temporaryDirectories: [URL] = []
    private var suiteNames: [String] = []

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

    func testModesViewModelLoadsPlanechaseDeckFromInjectedService() async throws {
        let plane = makeCard(
            id: "plane-1", name: "The Eternities Map", typeLine: "Plane", oracleText: "Planes matter.",
            printsSearchURI: "stub://printings/plane-1")
        let cardService = ModesStubCardService(searchResults: [
            "(type:plane OR type:phenomenon) game:paper": .success([plane])
        ])
        let viewModel = ModesViewModel(cardService: cardService)
        let store = try makeStore()

        viewModel.loadOrDraw(.planechase, store: store)
        await waitUntil("Expected planechase deck to load and draw.") {
            viewModel.hasLoaded(.planechase) && store.state.modes.planechase.currentCard?.title == plane.name
        }

        XCTAssertNil(viewModel.errorMessage(for: .planechase))
        XCTAssertTrue(store.state.modes.planechase.isEnabled)
        XCTAssertEqual(store.state.modes.planechase.currentCard?.detail, plane.oracleText)
        let queries = await cardService.searchQueries
        XCTAssertEqual(queries, ["(type:plane OR type:phenomenon) game:paper"])
    }

    func testModesViewModelFallsBackToBuiltInBountiesWhenStubFails() async throws {
        let cardService = ModesStubCardService()
        let viewModel = ModesViewModel(cardService: cardService)
        let store = try makeStore()

        viewModel.retryLoad(.bounty, store: store)
        await waitUntil("Expected bounty fallback deck to load.") {
            viewModel.hasLoaded(.bounty) && !viewModel.isLoading(.bounty)
        }

        XCTAssertEqual(store.state.modes.bounty.cards.count, ModeCard.bountyNames.count)
        XCTAssertTrue(store.state.modes.bounty.isEnabled)
        XCTAssertNil(viewModel.errorMessage(for: .bounty))
        let requests = await cardService.namedRequests
        XCTAssertEqual(requests.count, ModeCard.bountyNames.count)
    }

    func testModesViewModelShowsDegradedServiceMessageForPlanechaseLoad() async throws {
        let cardService = ModesStubCardService(searchResults: [
            "(type:plane OR type:phenomenon) game:paper": .failure(.service(.httpStatus(503)))
        ])
        let viewModel = ModesViewModel(cardService: cardService)
        let store = try makeStore()

        viewModel.loadOrDraw(.planechase, store: store)
        await waitUntil("Expected planechase failure to surface.") {
            !viewModel.isLoading(.planechase) && viewModel.errorMessage(for: .planechase) != nil
        }

        XCTAssertEqual(
            viewModel.errorMessage(for: .planechase),
            "Could not load the Planechase deck. Scryfall is having trouble right now. Try again shortly."
        )
    }

    private func makeStore() throws -> GameStore {
        let persistence = try makePersistence()
        let loadResult = PersistenceLoadResult(
            state: AppState.fresh { $0.first?.id },
            history: [],
            recoveryMessages: []
        )
        return GameStore(
            persistence: persistence,
            loadResult: loadResult,
            startTicker: false,
            soundPlayer: SilentSoundPlayer(),
            haptics: NoopHapticsProvider(),
            dateProvider: FixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
            randomizer: PredictableRandomizer(value: 1)
        )
    }

    private func makePersistence() throws -> AppPersistence {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpeedCommanderModesViewModelTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        temporaryDirectories.append(directory)

        let suiteName = "SpeedCommanderModesViewModelTests.\(UUID().uuidString)"
        suiteNames.append(suiteName)
        let userDefaults = UserDefaults(suiteName: suiteName) ?? .standard
        userDefaults.removePersistentDomain(forName: suiteName)

        return AppPersistence(
            fileManager: .default,
            baseDirectoryURL: directory,
            userDefaults: userDefaults
        )
    }

    private func waitUntil(
        _ message: String, timeoutNanoseconds: UInt64 = 1_000_000_000, condition: @escaping () -> Bool
    ) async {
        let deadline = DispatchTime.now().uptimeNanoseconds + timeoutNanoseconds
        while !condition() && DispatchTime.now().uptimeNanoseconds < deadline {
            await Task.yield()
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTAssertTrue(condition(), message)
    }

    private func makeCard(
        id: String,
        name: String,
        setName: String = "Commander Collection",
        collectorNumber: String = "1",
        typeLine: String = "Artifact",
        oracleText: String? = nil,
        printsSearchURI: String? = nil,
        rarity: String = "rare"
    ) -> ScryfallCard {
        ScryfallCard(
            id: id,
            name: name,
            setName: setName,
            collectorNumber: collectorNumber,
            typeLine: typeLine,
            oracleText: oracleText,
            prices: ScryfallPrices(usd: "1.00", usdFoil: nil, eur: nil),
            legalities: ["commander": "legal"],
            imageUris: nil,
            cardFaces: nil,
            printsSearchURI: printsSearchURI,
            rarity: rarity
        )
    }
}
