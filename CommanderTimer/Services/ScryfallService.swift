import Foundation

// MARK: - Scryfall Service

actor ScryfallService {
    static let shared = ScryfallService()

    let session: URLSession
    let decoder = JSONDecoder()

    enum StubMode: String {
        case normal
        case offline
        case empty
    }

    init(session: URLSession = .shared) {
        self.session = session
    }

    func searchCards(query: String) async throws -> [ScryfallCard] {
        try Task.checkCancellation()
        if useStubResponses {
            try await applyStubBehavior()
            return stubMode == .empty ? [] : stubCards(matching: query)
        }

        return try await fetchList(path: "/cards/search", queryItems: [URLQueryItem(name: "q", value: query)])
    }

    func printings(for uriString: String) async throws -> [ScryfallCard] {
        try Task.checkCancellation()
        if useStubResponses {
            try await applyStubBehavior()
            return stubMode == .empty ? [] : stubPrintings(for: uriString)
        }

        guard let url = URL(string: uriString) else {
            throw ScryfallServiceError.invalidURL
        }

        let response: ScryfallListResponse = try await fetch(url: url)
        return response.data
    }

    func autocomplete(query: String) async throws -> [String] {
        try Task.checkCancellation()
        guard query.count >= 2 else { return [] }

        if useStubResponses {
            try await applyStubBehavior()
            return stubMode == .empty ? [] : stubCards(matching: query).map(\.name)
        }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.scryfall.com"
        components.path = "/cards/autocomplete"
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        let url = try validatedURL(from: components)
        let response: ScryfallAutocompleteResponse = try await fetch(url: url)
        return response.data
    }

    func namedCard(exact: String) async throws -> ScryfallCard {
        try Task.checkCancellation()
        if useStubResponses {
            try await applyStubBehavior()
            if let card = stubCard(named: exact) {
                return card
            }
            throw ScryfallServiceError.invalidResponse
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.scryfall.com"
        components.path = "/cards/named"
        components.queryItems = [URLQueryItem(name: "exact", value: exact)]
        return try await fetch(url: validatedURL(from: components))
    }
}

// MARK: - CardSearching

extension ScryfallService: CardSearching {}
