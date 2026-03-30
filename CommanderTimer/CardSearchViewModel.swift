import Foundation

@MainActor
final class CardSearchViewModel: ObservableObject {
    @Published var searchText = "" {
        didSet {
            scheduleSearch()
        }
    }
    @Published private(set) var cards: [ScryfallCard] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var printingsByCardID: [String: [ScryfallCard]] = [:]
    @Published private(set) var loadingPrintingCardIDs = Set<String>()

    private var searchTask: Task<Void, Never>?
    private var printingTasks: [String: Task<Void, Never>] = [:]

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
        searchTask?.cancel()
        searchText = ""
        cards = []
        errorMessage = nil
    }

    func printings(for card: ScryfallCard) -> [ScryfallCard] {
        printingsByCardID[card.id] ?? []
    }

    func ensurePrintingsLoaded(for card: ScryfallCard) {
        guard printingsByCardID[card.id] == nil,
              loadingPrintingCardIDs.contains(card.id) == false,
              printingTasks[card.id] == nil else { return }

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
            let results = try await ScryfallService.shared.searchCards(query: trimmed)
            try Task.checkCancellation()
            cards = results
        } catch is CancellationError {
            return
        } catch {
            cards = []
            errorMessage = "Card lookup failed. Check your connection and try again."
        }

        isLoading = false
    }

    private func loadPrintings(for card: ScryfallCard) async {
        guard let uri = card.printsSearchURI else { return }
        loadingPrintingCardIDs.insert(card.id)
        defer {
            loadingPrintingCardIDs.remove(card.id)
            printingTasks[card.id] = nil
        }

        do {
            let printings = try await ScryfallService.shared.printings(for: uri)
            try Task.checkCancellation()
            printingsByCardID[card.id] = printings
        } catch is CancellationError {
            return
        } catch {
            printingsByCardID[card.id] = []
        }
    }
}
