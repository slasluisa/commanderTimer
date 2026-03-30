import Foundation

// MARK: - Scryfall Models

struct ScryfallCard: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let setName: String
    let collectorNumber: String
    let typeLine: String
    let oracleText: String?
    let prices: ScryfallPrices
    let legalities: [String: String]
    let imageUris: ScryfallImageUris?
    let cardFaces: [ScryfallCardFace]?
    let printsSearchURI: String?
    let rarity: String

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case setName = "set_name"
        case collectorNumber = "collector_number"
        case typeLine = "type_line"
        case oracleText = "oracle_text"
        case prices
        case legalities
        case imageUris = "image_uris"
        case cardFaces = "card_faces"
        case printsSearchURI = "prints_search_uri"
        case rarity
    }

    var displayImageURL: URL? {
        imageUris?.large ?? cardFaces?.first?.imageUris?.large
    }

    var displayPrice: String {
        if let usd = prices.usd, !usd.isEmpty {
            return "$\(usd)"
        }
        if let usdFoil = prices.usdFoil, !usdFoil.isEmpty {
            return "$\(usdFoil) foil"
        }
        return "Price unavailable"
    }
}

struct ScryfallPrices: Decodable, Hashable {
    let usd: String?
    let usdFoil: String?
    let eur: String?

    enum CodingKeys: String, CodingKey {
        case usd
        case usdFoil = "usd_foil"
        case eur
    }
}

struct ScryfallImageUris: Decodable, Hashable {
    let small: URL?
    let normal: URL?
    let large: URL?
}

struct ScryfallCardFace: Decodable, Hashable {
    let name: String?
    let oracleText: String?
    let imageUris: ScryfallImageUris?

    enum CodingKeys: String, CodingKey {
        case name
        case oracleText = "oracle_text"
        case imageUris = "image_uris"
    }
}

private struct ScryfallListResponse: Decodable {
    let data: [ScryfallCard]
}

// MARK: - Scryfall Errors

enum ScryfallServiceError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case decoding
    case offline
    case timedOut
    case requestFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The Scryfall request URL was invalid."
        case .invalidResponse:
            return "The Scryfall response was invalid."
        case .httpStatus(let statusCode):
            return "Scryfall returned HTTP \(statusCode)."
        case .decoding:
            return "The Scryfall response could not be decoded."
        case .offline:
            return "No internet connection is available."
        case .timedOut:
            return "The Scryfall request timed out."
        case .requestFailed:
            return "The Scryfall request failed."
        }
    }

    var userFacingMessage: String {
        switch self {
        case .offline:
            return "You're offline. Reconnect and try again."
        case .timedOut:
            return "Card lookup took too long. Try again in a moment."
        case .httpStatus:
            return "Scryfall is having trouble right now. Try again shortly."
        default:
            return "Card lookup failed. Check your connection and try again."
        }
    }
}

protocol CardSearching: Sendable {
    func searchCards(query: String) async throws -> [ScryfallCard]
    func printings(for uriString: String) async throws -> [ScryfallCard]
    func namedCard(exact: String) async throws -> ScryfallCard
}

// MARK: - Scryfall Service

actor ScryfallService {
    static let shared = ScryfallService()

    private let session: URLSession
    private let decoder = JSONDecoder()
    private enum StubMode: String {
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
            if stubMode == .empty {
                return []
            }
            return stubCards(matching: query)
        }
        return try await fetchList(path: "/cards/search", queryItems: [URLQueryItem(name: "q", value: query)])
    }

    func printings(for uriString: String) async throws -> [ScryfallCard] {
        try Task.checkCancellation()
        if useStubResponses {
            try await applyStubBehavior()
            if stubMode == .empty {
                return []
            }
            return stubPrintings(for: uriString)
        }
        guard let url = URL(string: uriString) else {
            throw ScryfallServiceError.invalidURL
        }
        let response: ScryfallListResponse = try await fetch(url: url)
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
        let url = try validatedURL(from: components)
        return try await fetch(url: url)
    }

    private func fetchList(path: String, queryItems: [URLQueryItem]) async throws -> [ScryfallCard] {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.scryfall.com"
        components.path = path
        components.queryItems = queryItems
        let url = try validatedURL(from: components)
        let response: ScryfallListResponse = try await fetch(url: url)
        return response.data
    }

    private func fetch<T: Decodable>(url: URL) async throws -> T {
        let maxAttempts = 3
        var delayNanoseconds: UInt64 = 300_000_000

        for attempt in 1...maxAttempts {
            try Task.checkCancellation()
            do {
                var request = URLRequest(url: url)
                request.timeoutInterval = 15
                let (data, response) = try await session.data(for: request)
                try Task.checkCancellation()

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw ScryfallServiceError.invalidResponse
                }

                if (200...299).contains(httpResponse.statusCode) == false {
                    if shouldRetry(statusCode: httpResponse.statusCode, attempt: attempt, maxAttempts: maxAttempts) {
                        try await Task.sleep(nanoseconds: delayNanoseconds)
                        delayNanoseconds *= 2
                        continue
                    }
                    throw ScryfallServiceError.httpStatus(httpResponse.statusCode)
                }

                do {
                    return try decoder.decode(T.self, from: data)
                } catch {
                    throw ScryfallServiceError.decoding
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch let urlError as URLError {
                if urlError.code == .notConnectedToInternet {
                    throw ScryfallServiceError.offline
                }
                if urlError.code == .timedOut {
                    if attempt < maxAttempts {
                        try await Task.sleep(nanoseconds: delayNanoseconds)
                        delayNanoseconds *= 2
                        continue
                    }
                    throw ScryfallServiceError.timedOut
                }
                if shouldRetry(urlError: urlError, attempt: attempt, maxAttempts: maxAttempts) {
                    try await Task.sleep(nanoseconds: delayNanoseconds)
                    delayNanoseconds *= 2
                    continue
                }
                throw ScryfallServiceError.requestFailed
            } catch let serviceError as ScryfallServiceError {
                throw serviceError
            } catch {
                throw ScryfallServiceError.requestFailed
            }
        }

        throw ScryfallServiceError.requestFailed
    }

    private func shouldRetry(statusCode: Int, attempt: Int, maxAttempts: Int) -> Bool {
        attempt < maxAttempts && (500...599).contains(statusCode)
    }

    private func shouldRetry(urlError: URLError, attempt: Int, maxAttempts: Int) -> Bool {
        guard attempt < maxAttempts else { return false }
        switch urlError.code {
        case .networkConnectionLost, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .resourceUnavailable:
            return true
        default:
            return false
        }
    }

    private func validatedURL(from components: URLComponents) throws -> URL {
        guard let url = components.url else {
            throw ScryfallServiceError.invalidURL
        }
        return url
    }

    private var useStubResponses: Bool {
        ProcessInfo.processInfo.environment["COMMANDER_TIMER_USE_STUB_SCRYFALL"] == "1"
    }

    private var stubMode: StubMode {
        let rawValue = ProcessInfo.processInfo.environment["COMMANDER_TIMER_STUB_SCRYFALL_MODE"]?.lowercased()
        return rawValue.flatMap(StubMode.init(rawValue:)) ?? .normal
    }

    private var stubDelayNanoseconds: UInt64 {
        guard
            let rawValue = ProcessInfo.processInfo.environment["COMMANDER_TIMER_STUB_SCRYFALL_DELAY_MS"],
            let milliseconds = UInt64(rawValue)
        else {
            return 0
        }
        return milliseconds * 1_000_000
    }

    private func applyStubBehavior() async throws {
        if stubDelayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: stubDelayNanoseconds)
        }

        if stubMode == .offline {
            throw ScryfallServiceError.offline
        }
    }

    private func stubCards(matching query: String) -> [ScryfallCard] {
        let normalized = query.lowercased()
        if normalized.contains("type:plane") || normalized.contains("type:phenomenon") {
            return [
                stubCard(
                    id: "stub-planechase-1",
                    name: "The Eternities Map",
                    setName: "Planechase Anthology",
                    collectorNumber: "1",
                    typeLine: "Plane",
                    oracleText: "Whenever a player planeswalks away, draw a card.",
                    rarity: "rare",
                    printsSearchURI: "stub://planechase/the-eternities-map"
                ),
                stubCard(
                    id: "stub-planechase-2",
                    name: "Mysterious Phenomenon",
                    setName: "Planechase Anthology",
                    collectorNumber: "2",
                    typeLine: "Phenomenon",
                    oracleText: "When you encounter this phenomenon, each player draws two cards.",
                    rarity: "mythic",
                    printsSearchURI: "stub://planechase/mysterious-phenomenon"
                ),
            ]
        }

        if normalized.contains("type:scheme") {
            return [
                stubCard(
                    id: "stub-scheme-1",
                    name: "My Crushing Masterstroke",
                    setName: "Archenemy",
                    collectorNumber: "7",
                    typeLine: "Scheme",
                    oracleText: "When you set this scheme in motion, each opponent sacrifices a creature.",
                    rarity: "rare",
                    printsSearchURI: "stub://archenemy/my-crushing-masterstroke"
                ),
                stubCard(
                    id: "stub-scheme-2",
                    name: "Your Fate Is Thrice Sealed",
                    setName: "Archenemy",
                    collectorNumber: "20",
                    typeLine: "Scheme",
                    oracleText: "When you set this scheme in motion, draw three cards.",
                    rarity: "rare",
                    printsSearchURI: "stub://archenemy/your-fate-is-thrice-sealed"
                ),
            ]
        }

        return stubCatalog.filter {
            normalized.isEmpty
                || $0.name.lowercased().contains(normalized)
                || $0.typeLine.lowercased().contains(normalized)
        }
    }

    private func stubPrintings(for uriString: String) -> [ScryfallCard] {
        if uriString.contains("sol-ring") {
            return [
                stubCard(
                    id: "stub-sol-ring-cmm",
                    name: "Sol Ring",
                    setName: "Commander Masters",
                    collectorNumber: "892",
                    typeLine: "Artifact",
                    oracleText: "{T}: Add {C}{C}.",
                    rarity: "uncommon",
                    printsSearchURI: "stub://printings/sol-ring"
                ),
                stubCard(
                    id: "stub-sol-ring-clb",
                    name: "Sol Ring",
                    setName: "Commander Legends: Battle for Baldur's Gate",
                    collectorNumber: "924",
                    typeLine: "Artifact",
                    oracleText: "{T}: Add {C}{C}.",
                    rarity: "uncommon",
                    printsSearchURI: "stub://printings/sol-ring"
                ),
            ]
        }

        return []
    }

    private func stubCard(named exact: String) -> ScryfallCard? {
        stubCatalog.first { $0.name.caseInsensitiveCompare(exact) == .orderedSame }
    }

    private var stubCatalog: [ScryfallCard] {
        [
            stubCard(
                id: "stub-sol-ring",
                name: "Sol Ring",
                setName: "Commander Collection",
                collectorNumber: "261",
                typeLine: "Artifact",
                oracleText: "{T}: Add {C}{C}.",
                rarity: "uncommon",
                printsSearchURI: "stub://printings/sol-ring",
                usd: "1.50"
            ),
            stubCard(
                id: "stub-command-tower",
                name: "Command Tower",
                setName: "Commander Foundations",
                collectorNumber: "318",
                typeLine: "Land",
                oracleText: "{T}: Add one mana of any color in your commander's color identity.",
                rarity: "common",
                printsSearchURI: "stub://printings/command-tower",
                usd: "0.35"
            ),
            stubCard(
                id: "stub-lightning-bolt",
                name: "Lightning Bolt",
                setName: "Magic 2010",
                collectorNumber: "146",
                typeLine: "Instant",
                oracleText: "Lightning Bolt deals 3 damage to any target.",
                rarity: "common",
                printsSearchURI: "stub://printings/lightning-bolt",
                usd: "1.10"
            ),
        ]
    }

    private func stubCard(
        id: String,
        name: String,
        setName: String,
        collectorNumber: String,
        typeLine: String,
        oracleText: String,
        rarity: String,
        printsSearchURI: String,
        usd: String = "0.99"
    ) -> ScryfallCard {
        ScryfallCard(
            id: id,
            name: name,
            setName: setName,
            collectorNumber: collectorNumber,
            typeLine: typeLine,
            oracleText: oracleText,
            prices: ScryfallPrices(usd: usd, usdFoil: nil, eur: nil),
            legalities: ["commander": "legal", "legacy": "legal"],
            imageUris: nil,
            cardFaces: nil,
            printsSearchURI: printsSearchURI,
            rarity: rarity
        )
    }
}

// MARK: - CardSearching

extension ScryfallService: CardSearching {}
