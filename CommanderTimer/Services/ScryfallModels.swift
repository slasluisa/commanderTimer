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

    var artCropImageURL: URL? {
        imageUris?.artCrop ?? cardFaces?.first?.imageUris?.artCrop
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
    let artCrop: URL?

    enum CodingKeys: String, CodingKey {
        case small, normal, large
        case artCrop = "art_crop"
    }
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

struct ScryfallListResponse: Decodable {
    let data: [ScryfallCard]
}

struct ScryfallAutocompleteResponse: Decodable {
    let data: [String]
}
