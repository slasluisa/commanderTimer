import Foundation

// MARK: - Typed IDs

struct PlayerID: Hashable, Codable, CustomStringConvertible {
    let rawValue: UUID

    init() { self.rawValue = UUID() }
    init(_ rawValue: UUID) { self.rawValue = rawValue }

    init(from decoder: Decoder) throws {
        rawValue = try UUID(from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        try rawValue.encode(to: encoder)
    }

    var description: String { rawValue.uuidString }
}

struct GameID: Hashable, Codable, CustomStringConvertible {
    let rawValue: UUID

    init() { self.rawValue = UUID() }
    init(_ rawValue: UUID) { self.rawValue = rawValue }

    init(from decoder: Decoder) throws {
        rawValue = try UUID(from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        try rawValue.encode(to: encoder)
    }

    var description: String { rawValue.uuidString }
}
