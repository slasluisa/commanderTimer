import Foundation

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

actor ScryfallService {
    static let shared = ScryfallService()

    func searchCards(query: String) async throws -> [ScryfallCard] {
        try await fetchList(path: "/cards/search", queryItems: [URLQueryItem(name: "q", value: query)])
    }

    func printings(for uriString: String) async throws -> [ScryfallCard] {
        guard let url = URL(string: uriString) else { return [] }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(ScryfallListResponse.self, from: data).data
    }

    func namedCard(exact: String) async throws -> ScryfallCard {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.scryfall.com"
        components.path = "/cards/named"
        components.queryItems = [URLQueryItem(name: "exact", value: exact)]
        let url = try validatedURL(from: components)
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(ScryfallCard.self, from: data)
    }

    private func fetchList(path: String, queryItems: [URLQueryItem]) async throws -> [ScryfallCard] {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.scryfall.com"
        components.path = path
        components.queryItems = queryItems
        let url = try validatedURL(from: components)
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(ScryfallListResponse.self, from: data).data
    }

    private func validatedURL(from components: URLComponents) throws -> URL {
        guard let url = components.url else {
            throw URLError(.badURL)
        }
        return url
    }
}
