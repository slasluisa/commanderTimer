import Foundation

extension ScryfallService {
    var useStubResponses: Bool {
        ProcessInfo.processInfo.environment["SPEED_COMMANDER_USE_STUB_SCRYFALL"] == "1"
    }

    var stubMode: StubMode {
        let rawValue = ProcessInfo.processInfo.environment["SPEED_COMMANDER_STUB_SCRYFALL_MODE"]?.lowercased()
        return rawValue.flatMap(StubMode.init(rawValue:)) ?? .normal
    }

    var stubDelayNanoseconds: UInt64 {
        guard
            let rawValue = ProcessInfo.processInfo.environment["SPEED_COMMANDER_STUB_SCRYFALL_DELAY_MS"],
            let milliseconds = UInt64(rawValue)
        else {
            return 0
        }
        return milliseconds * 1_000_000
    }

    func applyStubBehavior() async throws {
        if stubDelayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: stubDelayNanoseconds)
        }

        if stubMode == .offline {
            throw ScryfallServiceError.offline
        }
    }

    func stubCards(matching query: String) -> [ScryfallCard] {
        let normalized = query.lowercased()
        if normalized.contains("type:plane") || normalized.contains("type:phenomenon") {
            return stubPlanechaseCards
        }

        if normalized.contains("type:scheme") {
            return stubSchemeCards
        }

        return stubCatalog.filter {
            normalized.isEmpty
                || $0.name.lowercased().contains(normalized)
                || $0.typeLine.lowercased().contains(normalized)
        }
    }

    func stubPrintings(for uriString: String) -> [ScryfallCard] {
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

    func stubCard(named exact: String) -> ScryfallCard? {
        stubCatalog.first { $0.name.caseInsensitiveCompare(exact) == .orderedSame }
    }

    var stubCatalog: [ScryfallCard] {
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

    var stubPlanechaseCards: [ScryfallCard] {
        [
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

    var stubSchemeCards: [ScryfallCard] {
        [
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

    func stubCard(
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
