import Foundation

// MARK: - CardSearchViewModel

@MainActor
final class CardSearchViewModel: ObservableObject {
    @Published var searchText = "" {
        didSet {
            scheduleSearch()
        }
    }
    @Published private(set) var cards: [ScryfallCard] = []
    @Published private(set) var hasSearched = false
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var printingsByCardID: [String: [ScryfallCard]] = [:]
    @Published private(set) var loadingPrintingCardIDs = Set<String>()
    @Published private(set) var printingErrorByCardID: [String: String] = [:]

    private let cardService: any CardSearching
    private var searchTask: Task<Void, Never>?
    private var printingTasks: [String: Task<Void, Never>] = [:]

    init(cardService: any CardSearching = ScryfallService.shared) {
        self.cardService = cardService
    }

    deinit {
        searchTask?.cancel()
        printingTasks.values.forEach { $0.cancel() }
    }

    func submitSearch() {
        searchTask?.cancel()
        searchTask = Task { [weak self] in
            await self?.performSearch()
        }
    }

    func clearSearch() {
        cancelOutstandingWork()
        searchText = ""
        cards = []
        hasSearched = false
        errorMessage = nil
    }

    func cancelOutstandingWork() {
        searchTask?.cancel()
        searchTask = nil
        printingTasks.values.forEach { $0.cancel() }
        printingTasks.removeAll()
        isLoading = false
        loadingPrintingCardIDs.removeAll()
    }

    func printings(for card: ScryfallCard) -> [ScryfallCard] {
        printingsByCardID[card.id] ?? []
    }

    func isLoadingPrintings(for card: ScryfallCard) -> Bool {
        loadingPrintingCardIDs.contains(card.id)
    }

    func printingError(for card: ScryfallCard) -> String? {
        printingErrorByCardID[card.id]
    }

    func retryPrintings(for card: ScryfallCard) {
        printingTasks[card.id]?.cancel()
        printingTasks[card.id] = nil
        printingErrorByCardID[card.id] = nil
        ensurePrintingsLoaded(for: card)
    }

    func ensurePrintingsLoaded(for card: ScryfallCard) {
        guard printingsByCardID[card.id] == nil,
            loadingPrintingCardIDs.contains(card.id) == false,
            printingTasks[card.id] == nil
        else { return }

        printingErrorByCardID[card.id] = nil

        let task = Task<Void, Never> { [weak self] in
            guard let self else { return }
            await self.loadPrintings(for: card)
        }
        printingTasks[card.id] = task
    }

    private func scheduleSearch() {
        searchTask?.cancel()
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            cards = []
            hasSearched = false
            errorMessage = nil
            isLoading = false
            return
        }

        searchTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(350))
                await self?.performSearch()
            } catch {
                // Search debounce cancellation is expected during typing.
            }
        }
    }

    private func performSearch() async {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isLoading = true
        errorMessage = nil

        do {
            let results = try await cardService.searchCards(query: trimmed)
            try Task.checkCancellation()
            cards = results
            hasSearched = true
        } catch is CancellationError {
            return
        } catch {
            AppLogger.networking.error(
                "Card search failed for query \(trimmed, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            DiagnosticsCenter.shared.recordFailure(
                category: "card_search", message: String(describing: error), metadata: ["query": trimmed])
            cards = []
            hasSearched = true
            errorMessage = userFacingMessage(for: error)
        }

        isLoading = false
    }

    private func loadPrintings(for card: ScryfallCard) async {
        guard let uri = card.printsSearchURI else { return }
        loadingPrintingCardIDs.insert(card.id)
        printingErrorByCardID[card.id] = nil
        defer {
            loadingPrintingCardIDs.remove(card.id)
            printingTasks[card.id] = nil
        }

        do {
            let printings = try await cardService.printings(for: uri)
            try Task.checkCancellation()
            printingsByCardID[card.id] = printings
        } catch is CancellationError {
            return
        } catch {
            AppLogger.networking.error(
                "Failed to load printings for \(card.name, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            DiagnosticsCenter.shared.recordFailure(
                category: "card_printings", message: String(describing: error), metadata: ["card": card.name])
            printingsByCardID[card.id] = []
            printingErrorByCardID[card.id] = userFacingMessage(for: error)
        }
    }

    private func userFacingMessage(for error: Error) -> String {
        if let serviceError = error as? ScryfallServiceError {
            return serviceError.userFacingMessage
        }
        return "Card lookup failed. Check your connection and try again."
    }
}
