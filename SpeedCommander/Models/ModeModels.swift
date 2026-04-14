import Foundation

struct ModeDeckState: Codable {
    var planechase: ModeDeck
    var archenemy: ModeDeck
    var bounty: ModeDeck

    static let empty = ModeDeckState(
        planechase: ModeDeck(kind: .planechase),
        archenemy: ModeDeck(kind: .archenemy),
        bounty: ModeDeck(kind: .bounty)
    )
}

struct ModeDeck: Codable {
    var kind: ModeKind
    var isEnabled: Bool
    var cards: [ModeCard]
    var discard: [ModeCard]
    var currentCard: ModeCard?

    init(
        kind: ModeKind,
        isEnabled: Bool = false,
        cards: [ModeCard] = [],
        discard: [ModeCard] = [],
        currentCard: ModeCard? = nil
    ) {
        self.kind = kind
        self.isEnabled = isEnabled
        self.cards = cards
        self.discard = discard
        self.currentCard = currentCard
    }
}

enum ModeKind: String, Codable, CaseIterable, Identifiable {
    case planechase
    case archenemy
    case bounty

    var id: String { rawValue }

    var title: String {
        switch self {
        case .planechase:
            return "Planechase"
        case .archenemy:
            return "Archenemy"
        case .bounty:
            return "Bounty"
        }
    }

    var subtitle: String {
        switch self {
        case .planechase:
            return "Planes and phenomena deck"
        case .archenemy:
            return "Scheme deck with reshuffle support"
        case .bounty:
            return "Outlaws of Thunder Junction bounty deck"
        }
    }
}

struct ModeCard: Codable, Identifiable, Hashable {
    let id: UUID
    var title: String
    var subtitle: String
    var detail: String
    var imageURL: URL?

    init(title: String, subtitle: String = "", detail: String = "", imageURL: URL? = nil) {
        self.id = UUID()
        self.title = title
        self.subtitle = subtitle
        self.detail = detail
        self.imageURL = imageURL
    }

    static let bountyNames = [
        "Bounty: Eriana, Wrecking Ball",
        "Bounty: Frankie the Fang",
        "Bounty: Gorra Tash and Silas",
        "Bounty: Lord Fajjal",
        "Bounty: Lyssa, Sterling Collector",
        "Bounty: Miron Tillas Jr.",
        "Bounty: The Outsider",
        "Bounty: Paq, Fleeting Filcher",
        "Bounty: Rissa \"Blades\" Lee",
        "Bounty: Sleepy Sovka",
        "Bounty: Squeakers of the Sly",
        "Bounty: Vara Beth Hannifer",
    ]
}
