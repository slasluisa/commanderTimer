import Foundation

struct PlayerState: Codable, Identifiable, Hashable {
    let id: PlayerID
    var seat: Int
    var name: String
    var life: Int
    var isEliminated: Bool
    var primaryCommanderName: String
    var partnerCommanderName: String
    var counters: [CounterValue]
    var incomingCommanderDamage: [CommanderDamageEntry]
    var theme: PlayerTheme
    var victoryMessage: String
    var defeatMessage: String

    static func fresh(index: Int, startingLife: Int) -> PlayerState {
        PlayerState(
            id: PlayerID(),
            seat: index + 1,
            name: "Player \(index + 1)",
            life: startingLife,
            isEliminated: false,
            primaryCommanderName: "",
            partnerCommanderName: "",
            counters: CounterValue.defaultCounters,
            incomingCommanderDamage: [],
            theme: PlayerTheme.presets[index % PlayerTheme.presets.count],
            victoryMessage: "Victory is mine.",
            defeatMessage: "I’ll get you next game."
        )
    }
}

struct PlayerTheme: Codable, Hashable {
    var primaryHex: String
    var secondaryHex: String
    var imageAssetID: String?

    private var legacyImageData: Data?

    enum CodingKeys: String, CodingKey {
        case primaryHex
        case secondaryHex
        case imageAssetID
        case legacyImageData = "imageData"
    }

    init(primaryHex: String, secondaryHex: String, imageAssetID: String? = nil, legacyImageData: Data? = nil) {
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.imageAssetID = imageAssetID
        self.legacyImageData = legacyImageData
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        primaryHex = try container.decode(String.self, forKey: .primaryHex)
        secondaryHex = try container.decode(String.self, forKey: .secondaryHex)
        imageAssetID = try container.decodeIfPresent(String.self, forKey: .imageAssetID)
        legacyImageData = try container.decodeIfPresent(Data.self, forKey: .legacyImageData)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(primaryHex, forKey: .primaryHex)
        try container.encode(secondaryHex, forKey: .secondaryHex)
        try container.encodeIfPresent(imageAssetID, forKey: .imageAssetID)
    }

    var hasLegacyImageData: Bool {
        legacyImageData != nil
    }

    func migratedTheme(using assetID: String?) -> PlayerTheme {
        PlayerTheme(primaryHex: primaryHex, secondaryHex: secondaryHex, imageAssetID: assetID)
    }

    func legacyImageBytes() -> Data? {
        legacyImageData
    }

    static let presets: [PlayerTheme] = [
        PlayerTheme(primaryHex: "#8B3A1A", secondaryHex: "#D4713A"),
        PlayerTheme(primaryHex: "#1A3A5C", secondaryHex: "#3A7ABD"),
        PlayerTheme(primaryHex: "#1A4A2A", secondaryHex: "#3A8A4A"),
        PlayerTheme(primaryHex: "#6B1A3A", secondaryHex: "#C04060"),
        PlayerTheme(primaryHex: "#2D1B5E", secondaryHex: "#6B3FD0"),
        PlayerTheme(primaryHex: "#1A2A5C", secondaryHex: "#3060C0"),
        PlayerTheme(primaryHex: "#5C4A0A", secondaryHex: "#B89A20"),
        PlayerTheme(primaryHex: "#1A1A2E", secondaryHex: "#3A3A5E"),
    ]
}

struct CounterValue: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var value: Int
    var isBuiltIn: Bool

    init(name: String, value: Int = 0, isBuiltIn: Bool = false) {
        self.id = UUID()
        self.name = name
        self.value = value
        self.isBuiltIn = isBuiltIn
    }

    static let defaultCounters: [CounterValue] = [
        CounterValue(name: "Poison", isBuiltIn: true),
        CounterValue(name: "Energy", isBuiltIn: true),
        CounterValue(name: "Experience", isBuiltIn: true),
        CounterValue(name: "Storm", isBuiltIn: true),
        CounterValue(name: "Charge", isBuiltIn: true),
        CounterValue(name: "Commander Tax", isBuiltIn: true),
        CounterValue(name: "Mana", isBuiltIn: true),
    ]
}

struct CommanderDamageEntry: Codable, Identifiable, Hashable {
    let id: UUID
    let sourcePlayerID: PlayerID
    var sourcePlayerName: String
    var slot: CommanderSlot
    var amount: Int

    init(sourcePlayerID: PlayerID, sourcePlayerName: String, slot: CommanderSlot, amount: Int = 0) {
        self.id = UUID()
        self.sourcePlayerID = sourcePlayerID
        self.sourcePlayerName = sourcePlayerName
        self.slot = slot
        self.amount = amount
    }
}

enum CommanderSlot: String, Codable, CaseIterable, Identifiable {
    case primary
    case partner

    var id: String { rawValue }

    var title: String {
        self == .primary ? "Primary" : "Partner"
    }
}
