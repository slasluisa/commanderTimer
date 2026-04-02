import XCTest

@testable import CommanderTimer

private enum StubCardServiceError: Error {
    case forced
    case service(ScryfallServiceError)
}

private actor StubCardService: CardSearching {
    private let searchResults: [String: Result<[ScryfallCard], StubCardServiceError>]
    private let printingResults: [String: Result<[ScryfallCard], StubCardServiceError>]
    private let namedResults: [String: Result<ScryfallCard, StubCardServiceError>]
    private let searchDelayNanoseconds: [String: UInt64]

    private(set) var searchQueries: [String] = []
    private(set) var printingRequests: [String] = []
    private(set) var namedRequests: [String] = []
    private(set) var cancelledSearchQueries: [String] = []

    init(
        searchResults: [String: Result<[ScryfallCard], StubCardServiceError>] = [:],
        printingResults: [String: Result<[ScryfallCard], StubCardServiceError>] = [:],
        namedResults: [String: Result<ScryfallCard, StubCardServiceError>] = [:],
        searchDelayNanoseconds: [String: UInt64] = [:]
    ) {
        self.searchResults = searchResults
        self.printingResults = printingResults
        self.namedResults = namedResults
        self.searchDelayNanoseconds = searchDelayNanoseconds
    }

    func searchCards(query: String) async throws -> [ScryfallCard] {
        searchQueries.append(query)
        if let delay = searchDelayNanoseconds[query] {
            do {
                try await Task.sleep(nanoseconds: delay)
            } catch is CancellationError {
                cancelledSearchQueries.append(query)
                throw CancellationError()
            }
        }
        return try resolve(searchResults[query, default: .success([])])
    }

    func printings(for uriString: String) async throws -> [ScryfallCard] {
        printingRequests.append(uriString)
        return try resolve(printingResults[uriString, default: .success([])])
    }

    func namedCard(exact: String) async throws -> ScryfallCard {
        namedRequests.append(exact)
        return try resolve(namedResults[exact, default: .failure(.forced)])
    }

    private func resolve<T>(_ result: Result<T, StubCardServiceError>) throws -> T {
        switch result {
        case .success(let value):
            return value
        case .failure(.forced):
            throw StubCardServiceError.forced
        case .failure(.service(let error)):
            throw error
        }
    }
}

@MainActor
final class CardSearchViewModelTests: XCTestCase {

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

    func testCardSearchShowsOfflineMessageFromServiceError() async throws {
        let cardService = StubCardService(searchResults: [
            "offline": .failure(.service(.offline))
        ])
        let viewModel = CardSearchViewModel(cardService: cardService)

        viewModel.searchText = "offline"
        viewModel.submitSearch()
        await waitUntil("Expected offline search failure to finish.") {
            viewModel.hasSearched && !viewModel.isLoading
        }

        XCTAssertEqual(viewModel.errorMessage, "You're offline. Reconnect and try again.")
    }

    func testCardSearchCancellationStopsOutstandingSearchWork() async throws {
        let card = makeCard(id: "sol-ring", name: "Sol Ring", printsSearchURI: "stub://printings/sol-ring")
        let cardService = StubCardService(
            searchResults: ["Slow Search": .success([card])],
            searchDelayNanoseconds: ["Slow Search": 1_000_000_000]
        )
        let viewModel = CardSearchViewModel(cardService: cardService)

        viewModel.searchText = "Slow Search"
        viewModel.submitSearch()
        await waitUntil("Expected slow search to begin loading.") {
            viewModel.isLoading
        }

        viewModel.cancelOutstandingWork()
        await waitUntil("Expected cancelled search to stop loading.") {
            !viewModel.isLoading
        }

        XCTAssertEqual(viewModel.cards, [])
        XCTAssertFalse(viewModel.hasSearched)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testCardSearchDebouncedResultsAppearWithinBudget() async throws {
        let card = makeCard(id: "sol-ring", name: "Sol Ring", printsSearchURI: "stub://printings/sol-ring")
        let cardService = StubCardService(searchResults: [
            "Sol Ring": .success([card])
        ])
        let viewModel = CardSearchViewModel(cardService: cardService)

        let startTime = CFAbsoluteTimeGetCurrent()
        viewModel.searchText = "Sol Ring"
        await waitUntil("Expected debounced search results to load.", timeoutNanoseconds: 2_000_000_000) {
            viewModel.hasSearched && !viewModel.isLoading
        }

        XCTAssertEqual(viewModel.cards, [card])
        XCTAssertLessThan(
            CFAbsoluteTimeGetCurrent() - startTime,
            0.5,
            "Expected stubbed card search results to appear within the 0.5 second budget after debounce."
        )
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

    func testCardSearchWithNoResultsShowsEmptyState() async throws {
        let cardService = StubCardService(searchResults: [
            "no match": .success([])
        ])
        let viewModel = CardSearchViewModel(cardService: cardService)

        viewModel.searchText = "no match"
        viewModel.submitSearch()
        await waitUntil("Expected empty search results to finish.") {
            viewModel.hasSearched && !viewModel.isLoading
        }

        XCTAssertTrue(viewModel.cards.isEmpty)
        XCTAssertTrue(viewModel.hasSearched)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testCardSearchIsLoadingDuringSlowRequest() async throws {
        let card = makeCard(id: "sol-ring", name: "Sol Ring", printsSearchURI: "stub://printings/sol-ring")
        let cardService = StubCardService(
            searchResults: ["Slow": .success([card])],
            searchDelayNanoseconds: ["Slow": 2_000_000_000]
        )
        let viewModel = CardSearchViewModel(cardService: cardService)

        viewModel.searchText = "Slow"
        viewModel.submitSearch()
        await waitUntil("Expected slow search to begin loading.") {
            viewModel.isLoading
        }

        XCTAssertTrue(viewModel.isLoading)
        XCTAssertFalse(viewModel.hasSearched)

        viewModel.cancelOutstandingWork()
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
