import XCTest

@testable import CommanderTimer

private enum StubCardServiceError: Error {
    case forced
}

private actor StubCardService: CardSearching {
    private let searchResults: [String: Result<[ScryfallCard], StubCardServiceError>]
    private let printingResults: [String: Result<[ScryfallCard], StubCardServiceError>]
    private let namedResults: [String: Result<ScryfallCard, StubCardServiceError>]

    private(set) var searchQueries: [String] = []
    private(set) var printingRequests: [String] = []
    private(set) var namedRequests: [String] = []

    init(
        searchResults: [String: Result<[ScryfallCard], StubCardServiceError>] = [:],
        printingResults: [String: Result<[ScryfallCard], StubCardServiceError>] = [:],
        namedResults: [String: Result<ScryfallCard, StubCardServiceError>] = [:]
    ) {
        self.searchResults = searchResults
        self.printingResults = printingResults
        self.namedResults = namedResults
    }

    func searchCards(query: String) async throws -> [ScryfallCard] {
        searchQueries.append(query)
        return try searchResults[query, default: .success([])].get()
    }

    func printings(for uriString: String) async throws -> [ScryfallCard] {
        printingRequests.append(uriString)
        return try printingResults[uriString, default: .success([])].get()
    }

    func namedCard(exact: String) async throws -> ScryfallCard {
        namedRequests.append(exact)
        return try namedResults[exact, default: .failure(.forced)].get()
    }
}

@MainActor
private final class ViewModelSilentSoundPlayer: SoundPlaying {
    var isEnabled = false

    func play(_ name: String) {}
}

@MainActor
private final class ViewModelNoopHapticsProvider: HapticsProviding {
    func light() {}
    func medium() {}
    func heavy() {}
    func tick() {}
    func success() {}
    func warning() {}
    func error() {}
}

private struct ViewModelFixedDateProvider: DateProviding {
    let value: Date

    func now() -> Date {
        value
    }
}

private struct ViewModelRandomizer: Randomizing {
    func int(in range: ClosedRange<Int>) -> Int {
        range.lowerBound
    }

    func bool() -> Bool {
        true
    }

    func element<T>(from values: [T]) -> T? {
        values.first
    }
}

@MainActor
final class ViewModelInjectionTests: XCTestCase {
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

    func testCardSearchUsesInjectedServiceAndTrimmedQuery() async throws {
        let card = makeCard(id: "sol-ring", name: "Sol Ring", printsSearchURI: "stub://printings/sol-ring")
        let cardService = StubCardService(searchResults: [
            "Sol Ring": .success([card])
        ])
        let viewModel = CardSearchViewModel(cardService: cardService)

        viewModel.searchText = "  Sol Ring  "
        viewModel.submitSearch()
        await waitUntil("Expected search results to load.") {
            viewModel.hasSearched && !viewModel.isLoading
        }

        XCTAssertEqual(viewModel.cards, [card])
        XCTAssertNil(viewModel.errorMessage)
        let queries = await cardService.searchQueries
        XCTAssertEqual(queries, ["Sol Ring"])
    }

    func testCardSearchShowsDeterministicStubbedFailure() async throws {
        let cardService = StubCardService(searchResults: [
            "bad query": .failure(.forced)
        ])
        let viewModel = CardSearchViewModel(cardService: cardService)

        viewModel.searchText = "bad query"
        viewModel.submitSearch()
        await waitUntil("Expected failed search to finish.") {
            viewModel.hasSearched && !viewModel.isLoading
        }

        XCTAssertTrue(viewModel.cards.isEmpty)
        XCTAssertEqual(viewModel.errorMessage, "Card lookup failed. Check your connection and try again.")
    }

    func testCardSearchLoadsPrintingsFromInjectedService() async throws {
        let card = makeCard(id: "sol-ring", name: "Sol Ring", printsSearchURI: "stub://printings/sol-ring")
        let printings = [
            makeCard(
                id: "sol-ring-cmm", name: "Sol Ring", setName: "Commander Masters",
                printsSearchURI: "stub://printings/sol-ring"),
            makeCard(
                id: "sol-ring-clb", name: "Sol Ring", setName: "Commander Legends",
                printsSearchURI: "stub://printings/sol-ring"),
        ]
        let cardService = StubCardService(printingResults: [
            "stub://printings/sol-ring": .success(printings)
        ])
        let viewModel = CardSearchViewModel(cardService: cardService)

        viewModel.ensurePrintingsLoaded(for: card)
        await waitUntil("Expected printings to load.") {
            viewModel.printings(for: card) == printings && !viewModel.isLoadingPrintings(for: card)
        }

        XCTAssertEqual(viewModel.printings(for: card), printings)
        XCTAssertNil(viewModel.printingError(for: card))
        let requests = await cardService.printingRequests
        XCTAssertEqual(requests, ["stub://printings/sol-ring"])
    }

    func testModesViewModelLoadsPlanechaseDeckFromInjectedService() async throws {
        let plane = makeCard(
            id: "plane-1", name: "The Eternities Map", typeLine: "Plane", oracleText: "Planes matter.",
            printsSearchURI: "stub://printings/plane-1")
        let cardService = StubCardService(searchResults: [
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
        let cardService = StubCardService()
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
            soundPlayer: ViewModelSilentSoundPlayer(),
            haptics: ViewModelNoopHapticsProvider(),
            dateProvider: ViewModelFixedDateProvider(value: Date(timeIntervalSinceReferenceDate: 0)),
            randomizer: ViewModelRandomizer()
        )
    }

    private func makePersistence() throws -> AppPersistence {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CommanderTimerViewModelTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        temporaryDirectories.append(directory)

        let suiteName = "CommanderTimerViewModelTests.\(UUID().uuidString)"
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
        oracleText: String? = "{T}: Add {C}{C}.",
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
