import PhotosUI
import SwiftUI

// MARK: - CommandCenterTab

enum CommandCenterTab: Hashable {
    case game
    case log
    case tools
    case cards
    case modes
    case history
    case settings

    var label: String {
        switch self {
        case .game: return "Game"
        case .log: return "Log"
        case .tools: return "Tools"
        case .cards: return "Cards"
        case .modes: return "Modes"
        case .history: return "History"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .game: return "person.3.sequence.fill"
        case .log: return "scroll.fill"
        case .tools: return "dice.fill"
        case .cards: return "magnifyingglass"
        case .modes: return "sparkles.rectangle.stack"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "slider.horizontal.3"
        }
    }

    static let allTabs: [CommandCenterTab] = [.game, .log, .tools, .cards, .modes, .history, .settings]
}

// MARK: - CommandCenterSheet

struct CommandCenterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: CommandCenterTab
    let onEditPlayer: (PlayerState) -> Void

    var body: some View {
        ZStack {
            Arcane.voidToObsidian.ignoresSafeArea()

            VStack(spacing: 0) {
                // Custom nav bar
                HStack {
                    Text("COMMAND CENTER")
                        .font(.georgia(18))
                        .foregroundStyle(Arcane.cream)

                    Spacer()

                    Button("CLOSE") {
                        dismiss()
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Arcane.relicGold)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 14)

                // Custom tab bar
                HStack(spacing: 0) {
                    ForEach(CommandCenterTab.allTabs, id: \.self) { tab in
                        Button {
                            selection = tab
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 16))
                                Text(tab.label)
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .foregroundStyle(selection == tab ? Arcane.lavender : Arcane.faded)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .overlay(
                                alignment: .bottom
                            ) {
                                if selection == tab {
                                    Rectangle()
                                        .fill(Arcane.violet)
                                        .frame(height: 2)
                                        .padding(.horizontal, 12)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(Arcane.obsidian)
                .overlay(alignment: .bottom) {
                    Divider()
                        .background(Color.white.opacity(0.08))
                }

                // Tab content
                Group {
                    switch selection {
                    case .game:
                        GameCenterView(onEditPlayer: onEditPlayer)
                    case .log:
                        GameLogView()
                    case .tools:
                        ToolsView()
                    case .cards:
                        CardSearchView()
                    case .modes:
                        ModesView()
                    case .history:
                        GameHistoryView()
                    case .settings:
                        SettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

// MARK: - GameCenterView

struct GameCenterView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let onEditPlayer: (PlayerState) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Match section
                SectionCard(title: "Match", subtitle: "Active player, game clock, and turn timer") {
                    VStack(spacing: 14) {
                        HStack(spacing: 10) {
                            MetricPill(title: "Game", value: store.formattedDuration(store.gameElapsed()))
                            MetricPill(title: "Turn", value: store.formattedDuration(store.currentTurnElapsed()))
                            MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")
                        }

                        HStack(spacing: 12) {
                            Button("Pass Turn") {
                                store.advanceTurn()
                            }
                            .buttonStyle(ArcaneButtonStyle())

                            Button(store.state.chessClock.isRunning ? "Pause Clock" : "Resume Clock") {
                                store.toggleChessClock()
                            }
                            .buttonStyle(GhostButtonStyle())
                        }
                    }
                }

                // Tokens section
                SectionCard(title: "Tokens", subtitle: "Monarch, initiative, and day/night cycle") {
                    VStack(alignment: .leading, spacing: 12) {
                        // Monarch
                        tokenRow(
                            icon: "crown.fill",
                            label: "Monarch",
                            tint: Arcane.relicGold,
                            currentID: store.state.tokens.monarchID,
                            onSelect: { store.setMonarch($0) }
                        )

                        Divider().background(Color.white.opacity(0.08))

                        // Initiative
                        tokenRow(
                            icon: "shield.lefthalf.filled",
                            label: "Initiative",
                            tint: Arcane.etherBlue,
                            currentID: store.state.tokens.initiativeID,
                            onSelect: { store.setInitiative($0) }
                        )

                        Divider().background(Color.white.opacity(0.08))

                        // Day/Night
                        HStack {
                            Image(systemName: store.state.tokens.dayNight == .night ? "moon.fill" : "sun.max.fill")
                                .foregroundStyle(store.state.tokens.dayNight == .night ? Arcane.lavender : Arcane.relicGold)
                            Text("Day / Night")
                                .font(.georgia(14, bold: true))
                                .foregroundStyle(Arcane.cream)
                            Spacer()
                            if store.state.tokens.dayNight != .none {
                                Text(store.state.tokens.dayNight == .day ? "Day" : "Night")
                                    .font(.georgia(14))
                                    .foregroundStyle(store.state.tokens.dayNight == .day ? Arcane.relicGold : Arcane.lavender)
                            }
                        }
                        HStack(spacing: 12) {
                            Button(store.state.tokens.dayNight == .none ? "Set Day" : "Toggle") {
                                store.toggleDayNight()
                            }
                            .buttonStyle(ArcaneButtonStyle())

                            if store.state.tokens.dayNight != .none {
                                Button("Clear") {
                                    store.clearDayNight()
                                }
                                .buttonStyle(GhostButtonStyle())
                            }
                        }
                    }
                }

                // Players section
                SectionCard(title: "Players", subtitle: "Life totals and player management") {
                    VStack(spacing: 12) {
                        Stepper(
                            "Players: \(store.state.players.count)",
                            value: Binding(
                                get: { store.state.players.count },
                                set: { store.setPlayerCount($0) }
                            ),
                            in: 2...10
                        )
                        .foregroundStyle(Arcane.cream)

                        ForEach(store.state.players) { player in
                            Button {
                                onEditPlayer(player)
                            } label: {
                                HStack(spacing: 10) {
                                    // Violet glow dot for active player
                                    Circle()
                                        .fill(store.activePlayer?.id == player.id ? Arcane.violet : Color.clear)
                                        .overlay(
                                            Circle()
                                                .stroke(
                                                    store.activePlayer?.id == player.id ? Arcane.violet.opacity(0.5) : Color.white.opacity(0.15),
                                                    lineWidth: 1
                                                )
                                        )
                                        .frame(width: 8, height: 8)
                                        .shadow(color: Arcane.violet.opacity(store.activePlayer?.id == player.id ? 0.8 : 0), radius: 4)

                                    Text(player.name)
                                        .font(.georgia(15))
                                        .foregroundStyle(Arcane.cream)

                                    Spacer()

                                    Text("\(player.life)")
                                        .font(.georgia(22, bold: true))
                                        .monospacedDigit()
                                        .foregroundStyle(player.life <= 5 ? Arcane.bloodRose : Arcane.lavender)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Reset section
                SectionCard(title: "Reset", subtitle: "Start a fresh game with current settings") {
                    Button("New Game") {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            store.resetGame()
                        }
                    }
                    .buttonStyle(DestructiveButtonStyle())
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }

    @ViewBuilder
    private func tokenRow(icon: String, label: String, tint: Color, currentID: UUID?, onSelect: @escaping (UUID) -> Void) -> some View {
        let alivePlayers = store.state.players.filter { !$0.isEliminated }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(label)
                    .font(.georgia(14, bold: true))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                if let currentID, let name = store.state.players.first(where: { $0.id == currentID })?.name {
                    Text(name)
                        .font(.georgia(14))
                        .foregroundStyle(tint)
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(alivePlayers) { player in
                    Button {
                        onSelect(player.id)
                    } label: {
                        Text(player.name)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(currentID == player.id ? Arcane.void : Arcane.cream)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                currentID == player.id ? tint : Arcane.dusk,
                                in: Capsule()
                            )
                            .overlay(Capsule().stroke(tint.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - GameLogView

private struct GameLogView: View {
    @EnvironmentObject private var store: GameStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Combat Log", subtitle: "Life changes, damage, eliminations, and turn events") {
                    VStack(alignment: .leading, spacing: 8) {
                        if store.state.gameLog.isEmpty {
                            Text("No events yet. Start playing to see the log.")
                                .font(.palatino(14, italic: true))
                                .foregroundStyle(Arcane.faded)
                        } else {
                            ForEach(store.state.gameLog) { entry in
                                HStack(alignment: .top, spacing: 10) {
                                    Text("T\(entry.turnNumber)")
                                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                                        .foregroundStyle(Arcane.violet)
                                        .frame(width: 30, alignment: .trailing)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.message)
                                            .font(.georgia(13))
                                            .foregroundStyle(Arcane.cream)
                                        Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                            .font(.caption2)
                                            .foregroundStyle(Arcane.faded)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }
}

// MARK: - GameHistoryView

private struct GameHistoryView: View {
    @EnvironmentObject private var store: GameStore
    @State private var showingStats = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if store.gameHistory.isEmpty {
                    SectionCard(title: "Past Games", subtitle: "Completed games will appear here") {
                        Text("No games recorded yet. Finish a game to see it here.")
                            .font(.palatino(14, italic: true))
                            .foregroundStyle(Arcane.faded)
                    }
                } else {
                    HStack {
                        Button(showingStats ? "Show Games" : "Show Player Stats") {
                            withAnimation(.easeOut(duration: 0.2)) {
                                showingStats.toggle()
                            }
                        }
                        .buttonStyle(GhostButtonStyle())
                        Spacer()
                    }

                    if showingStats {
                        PlayerStatsSection(history: store.gameHistory)
                    }

                    ForEach(store.gameHistory) { game in
                        SectionCard(
                            title: game.winnerName.map { "\($0) wins!" } ?? "Game",
                            subtitle: game.date.formatted(date: .abbreviated, time: .shortened)
                        ) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 10) {
                                    MetricPill(title: "Duration", value: store.formattedDuration(game.duration))
                                    MetricPill(title: "Turns", value: "\(game.turnCount)")
                                    MetricPill(title: "Players", value: "\(game.players.count)")
                                }

                                ForEach(Array(game.players.enumerated()), id: \.offset) { _, player in
                                    HStack(spacing: 8) {
                                        if !player.wasEliminated && game.winnerName == player.name {
                                            Image(systemName: "crown.fill")
                                                .font(.caption2)
                                                .foregroundStyle(Arcane.relicGold)
                                        } else if player.wasEliminated {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.caption2)
                                                .foregroundStyle(Arcane.bloodRose.opacity(0.6))
                                        } else {
                                            Image(systemName: "circle.fill")
                                                .font(.caption2)
                                                .foregroundStyle(Arcane.mist.opacity(0.3))
                                        }
                                        Text(player.name)
                                            .font(.georgia(13))
                                            .foregroundStyle(Arcane.cream)
                                        if !player.commanderName.isEmpty {
                                            Text("(\(player.commanderName))")
                                                .font(.system(size: 11))
                                                .foregroundStyle(Arcane.faded)
                                        }
                                        Spacer()
                                        Text("\(player.finalLife)")
                                            .font(.georgia(14, bold: true))
                                            .monospacedDigit()
                                            .foregroundStyle(player.finalLife <= 0 ? Arcane.bloodRose : Arcane.lavender)
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }
}

// MARK: - PlayerStatsSection

private struct PlayerStatsSection: View {
    let history: [CompletedGame]

    private struct PlayerStat: Identifiable {
        let id = UUID()
        let name: String
        let gamesPlayed: Int
        let wins: Int
        let winRate: Double
        let avgLife: Double
        let commanders: [String]
    }

    private var stats: [PlayerStat] {
        var nameMap: [String: (games: Int, wins: Int, lifeSum: Int, commanders: Set<String>)] = [:]

        for game in history {
            for player in game.players {
                var entry = nameMap[player.name] ?? (0, 0, 0, [])
                entry.games += 1
                if game.winnerName == player.name { entry.wins += 1 }
                entry.lifeSum += player.finalLife
                if !player.commanderName.isEmpty { entry.commanders.insert(player.commanderName) }
                nameMap[player.name] = entry
            }
        }

        return nameMap.map { name, data in
            PlayerStat(
                name: name,
                gamesPlayed: data.games,
                wins: data.wins,
                winRate: data.games > 0 ? Double(data.wins) / Double(data.games) * 100 : 0,
                avgLife: data.games > 0 ? Double(data.lifeSum) / Double(data.games) : 0,
                commanders: Array(data.commanders).sorted()
            )
        }
        .sorted { $0.wins > $1.wins }
    }

    var body: some View {
        ForEach(stats) { stat in
            SectionCard(title: stat.name, subtitle: "\(stat.gamesPlayed) game\(stat.gamesPlayed == 1 ? "" : "s") played") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        MetricPill(title: "Wins", value: "\(stat.wins)")
                        MetricPill(title: "Win %", value: String(format: "%.0f%%", stat.winRate))
                        MetricPill(title: "Avg Life", value: String(format: "%.0f", stat.avgLife))
                    }

                    if !stat.commanders.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("COMMANDERS")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Arcane.faded)
                                .tracking(1)
                            Text(stat.commanders.joined(separator: ", "))
                                .font(.palatino(13, italic: true))
                                .foregroundStyle(Arcane.mist)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - ToolsView

private struct ToolsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var dieSides = 20.0
    @State private var quantity = 1.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Dice & Coin", subtitle: "D4 through D20, high roll, and quick coin flips") {
                    VStack(spacing: 14) {
                        HStack(spacing: 10) {
                            MetricPill(title: "Sides", value: "d\(Int(dieSides))")
                            MetricPill(title: "Qty", value: "\(Int(quantity))")
                        }

                        Slider(value: $dieSides, in: 4...20, step: 2)
                            .tint(Arcane.violet)
                        Text("Die sides: d\(Int(dieSides))")
                            .font(.caption)
                            .foregroundStyle(Arcane.mist)

                        Slider(value: $quantity, in: 1...6, step: 1)
                            .tint(Arcane.violet)
                        Text("Quantity: \(Int(quantity))")
                            .font(.caption)
                            .foregroundStyle(Arcane.mist)

                        HStack(spacing: 12) {
                            Button("Roll Dice") {
                                store.rollDice(sides: Int(dieSides), quantity: Int(quantity))
                            }
                            .buttonStyle(ArcaneButtonStyle())

                            Button("High Roll") {
                                store.highRoll()
                            }
                            .buttonStyle(GhostButtonStyle())

                            Button("Coin Flip") {
                                store.flipCoin()
                            }
                            .buttonStyle(GhostButtonStyle())
                        }
                    }
                }

                SectionCard(title: "Timers", subtitle: "Game stopwatch, current turn, and speed-chess player banks") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            MetricPill(title: "Game", value: store.formattedDuration(store.gameElapsed()))
                            MetricPill(title: "Turn", value: store.formattedDuration(store.currentTurnElapsed()))
                            MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")
                        }

                        HStack(spacing: 12) {
                            Button(store.state.gameClock.runningSince == nil ? "Start Game Clock" : "Pause Game Clock") {
                                store.toggleGameClock()
                            }
                            .buttonStyle(GhostButtonStyle())

                            Button(store.state.chessClock.isRunning ? "Pause Chess Clock" : "Resume Chess Clock") {
                                store.toggleChessClock()
                            }
                            .buttonStyle(ArcaneButtonStyle())
                        }
                    }
                }

                SectionCard(title: "History", subtitle: "Latest dice rolls, flips, and timer events") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(store.state.toolHistory) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.message)
                                    .font(.georgia(14))
                                    .foregroundStyle(Arcane.mist)
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(Arcane.faded)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                            )
                        }
                        if store.state.toolHistory.isEmpty {
                            Text("No rolls yet.")
                                .font(.palatino(14, italic: true))
                                .foregroundStyle(Arcane.faded)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
    }
}

// MARK: - ModesView

private struct ModesView: View {
    @EnvironmentObject private var store: GameStore
    @State private var loadingKinds = Set<ModeKind>()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(ModeKind.allCases) { kind in
                    let deck = currentDeck(for: kind)

                    SectionCard(title: kind.title, subtitle: kind.subtitle) {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle("Enabled", isOn: Binding(get: {
                                deck.isEnabled
                            }, set: { _ in
                                store.toggleMode(kind)
                            }))
                            .tint(Arcane.violet)
                            .foregroundStyle(Arcane.cream)

                            if let currentCard = deck.currentCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(currentCard.title)
                                        .font(.georgia(16, bold: true))
                                        .foregroundStyle(Arcane.cream)
                                    if !currentCard.subtitle.isEmpty {
                                        Text(currentCard.subtitle)
                                            .font(.system(size: 13))
                                            .foregroundStyle(Arcane.mist)
                                    }
                                    if !currentCard.detail.isEmpty {
                                        Text(currentCard.detail)
                                            .font(.palatino(14))
                                            .foregroundStyle(Arcane.lavender)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Arcane.violet.opacity(0.3), lineWidth: 1)
                                )
                            } else {
                                Text("No card revealed yet.")
                                    .font(.palatino(14, italic: true))
                                    .foregroundStyle(Arcane.faded)
                            }

                            HStack(spacing: 12) {
                                Button(deck.cards.isEmpty && deck.currentCard == nil ? "Load Deck" : "Draw") {
                                    Task { await loadOrDraw(kind) }
                                }
                                .buttonStyle(ArcaneButtonStyle())

                                Button("Reshuffle") {
                                    store.reshuffleMode(kind)
                                }
                                .buttonStyle(GhostButtonStyle())
                            }

                            Text("Deck \(deck.cards.count) • Discard \(deck.discard.count)")
                                .font(.caption)
                                .foregroundStyle(Arcane.faded)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Color.clear)
    }

    private func currentDeck(for kind: ModeKind) -> ModeDeck {
        switch kind {
        case .planechase:
            return store.state.modes.planechase
        case .archenemy:
            return store.state.modes.archenemy
        case .bounty:
            return store.state.modes.bounty
        }
    }

    private func loadOrDraw(_ kind: ModeKind) async {
        let deck = currentDeck(for: kind)
        if deck.cards.isEmpty && deck.currentCard == nil && !loadingKinds.contains(kind) {
            loadingKinds.insert(kind)
            await loadDeck(kind)
            loadingKinds.remove(kind)
        }
        store.drawModeCard(kind)
    }

    private func loadDeck(_ kind: ModeKind) async {
        do {
            switch kind {
            case .planechase:
                let cards = try await ScryfallService.shared.searchCards(query: "(type:plane OR type:phenomenon) game:paper")
                let modeCards = cards.map {
                    ModeCard(
                        title: $0.name,
                        subtitle: $0.typeLine,
                        detail: $0.oracleText ?? "",
                        imageURL: $0.displayImageURL
                    )
                }
                store.updateModeDeck(kind, cards: modeCards)
            case .archenemy:
                let cards = try await ScryfallService.shared.searchCards(query: "type:scheme game:paper")
                let modeCards = cards.map {
                    ModeCard(
                        title: $0.name,
                        subtitle: $0.typeLine,
                        detail: $0.oracleText ?? "",
                        imageURL: $0.displayImageURL
                    )
                }
                store.updateModeDeck(kind, cards: modeCards)
            case .bounty:
                let cards = await loadBounties()
                store.replaceBountyDeck(with: cards)
            }
        } catch {
            if kind == .bounty {
                store.replaceBountyDeck(with: ModeCard.bountyNames.map {
                    ModeCard(title: $0, subtitle: "Bounty minigame", detail: "Reveal starting on turn three. Only the active player can claim a bounty reward, and rewards grow when bounties go unclaimed.")
                })
            }
        }
    }

    private func loadBounties() async -> [ModeCard] {
        var cards: [ModeCard] = []
        for name in ModeCard.bountyNames {
            if let card = try? await ScryfallService.shared.namedCard(exact: name) {
                cards.append(
                    ModeCard(
                        title: card.name,
                        subtitle: card.typeLine,
                        detail: card.oracleText ?? "Reveal this bounty and claim it when its condition is met on your turn.",
                        imageURL: card.displayImageURL
                    )
                )
            } else {
                cards.append(
                    ModeCard(
                        title: name,
                        subtitle: "Bounty minigame",
                        detail: "Reveal this bounty and claim it when its condition is met on your turn."
                    )
                )
            }
        }
        return cards
    }
}

// MARK: - SettingsView

private struct SettingsView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var startingLife: Double = 40
    @State private var defaultPlayers: Double = 4
    @State private var defaultChessMinutes: Double = 20
    @State private var poisonThreshold: Double = 10
    @State private var commanderDamageThreshold: Double = 21

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Defaults", subtitle: "Starting conditions for each new game") {
                    VStack(spacing: 14) {
                        arcaneSliderRow(
                            label: "Starting life",
                            value: "\(Int(startingLife))",
                            binding: $startingLife,
                            range: 20...60,
                            step: 5
                        )

                        Divider()
                            .background(Color.white.opacity(0.08))

                        arcaneSliderRow(
                            label: "Default players",
                            value: "\(Int(defaultPlayers))",
                            binding: $defaultPlayers,
                            range: 2...10,
                            step: 1
                        )

                        Divider()
                            .background(Color.white.opacity(0.08))

                        arcaneSliderRow(
                            label: "Chess clock (min)",
                            value: "\(Int(defaultChessMinutes))",
                            binding: $defaultChessMinutes,
                            range: 1...60,
                            step: 1
                        )
                    }
                }

                SectionCard(title: "Elimination Rules", subtitle: "Auto-eliminate when thresholds are reached") {
                    VStack(spacing: 14) {
                        Toggle("Eliminate at 0 life", isOn: Binding(
                            get: { store.state.settings.autoEliminateOnZeroLife },
                            set: { store.state.settings.autoEliminateOnZeroLife = $0 }
                        ))
                        .tint(Arcane.violet)
                        .foregroundStyle(Arcane.cream)

                        Divider().background(Color.white.opacity(0.08))

                        arcaneSliderRow(
                            label: "Poison threshold",
                            value: "\(Int(poisonThreshold))",
                            binding: $poisonThreshold,
                            range: 1...20,
                            step: 1
                        )

                        Divider().background(Color.white.opacity(0.08))

                        arcaneSliderRow(
                            label: "Commander damage threshold",
                            value: "\(Int(commanderDamageThreshold))",
                            binding: $commanderDamageThreshold,
                            range: 1...40,
                            step: 1
                        )
                    }
                }

                SectionCard(title: "Sound", subtitle: "Toggle sound effects on or off") {
                    Toggle("Sound effects", isOn: Binding(
                        get: { store.state.settings.soundEnabled },
                        set: { store.setSoundEnabled($0) }
                    ))
                    .tint(Arcane.violet)
                    .foregroundStyle(Arcane.cream)
                }

                SectionCard(title: "Actions", subtitle: "Apply configuration or start fresh") {
                    HStack(spacing: 12) {
                        Button("Apply Defaults") {
                            store.setStartingLife(Int(startingLife))
                            store.state.settings.defaultPlayerCount = Int(defaultPlayers)
                            store.setChessMinutes(defaultChessMinutes)
                            store.state.settings.poisonThreshold = Int(poisonThreshold)
                            store.state.settings.commanderDamageThreshold = Int(commanderDamageThreshold)
                        }
                        .buttonStyle(ArcaneButtonStyle())

                        Button("New Game") {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                store.resetGame()
                            }
                        }
                        .buttonStyle(DestructiveButtonStyle())
                    }
                }

                SectionCard(title: "Orientation", subtitle: "Lock screen rotation") {
                    Picker("Lock", selection: Binding(
                        get: { store.state.settings.orientationLock },
                        set: { store.setOrientationLock($0) }
                    )) {
                        ForEach(OrientationLock.allCases, id: \.self) { lock in
                            Text(lock.label).tag(lock)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                SectionCard(title: "Included Feature Set", subtitle: "What's in this app") {
                    Text("Life totals, commander damage, partner commanders, poison and custom counters, dice and coin tools, Scryfall card search, Planechase, Archenemy, Bounty, a game stopwatch, turn tracker, and a speed-chess style player timer.")
                        .font(.palatino(14, italic: true))
                        .foregroundStyle(Arcane.mist)
                        .lineSpacing(4)
                }
            }
            .padding(16)
        }
        .background(Arcane.voidToObsidian.ignoresSafeArea())
        .task {
            startingLife = Double(store.state.settings.startingLife)
            defaultPlayers = Double(store.state.settings.defaultPlayerCount)
            defaultChessMinutes = store.state.settings.defaultChessMinutes
            poisonThreshold = Double(store.state.settings.poisonThreshold)
            commanderDamageThreshold = Double(store.state.settings.commanderDamageThreshold)
        }
    }

    @ViewBuilder
    private func arcaneSliderRow(
        label: String,
        value: String,
        binding: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                Text(value)
                    .font(.georgia(16, bold: true))
                    .foregroundStyle(Arcane.lavender)
                    .monospacedDigit()
            }
            Slider(value: binding, in: range, step: step)
                .tint(Arcane.violet)
        }
    }
}

// MARK: - PlayerDetailSheet

struct PlayerDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: UUID

    @State private var name = ""
    @State private var primaryCommander = ""
    @State private var partnerCommander = ""
    @State private var victoryMessage = ""
    @State private var defeatMessage = ""
    @State private var customCounterName = ""
    @State private var selectedTheme: PlayerTheme = PlayerTheme.presets.first!
    @State private var pickerItem: PhotosPickerItem?

    private var player: PlayerState? {
        store.state.players.first(where: { $0.id == playerID })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Arcane.voidToObsidian.ignoresSafeArea()

                if let player {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            // Commander damage section
                            SectionCard(title: "Commander Damage", subtitle: "Incoming damage per commander slot") {
                                CommanderDamageEditor(playerID: playerID)
                            }

                            // Profile section
                            SectionCard(title: "Profile", subtitle: "Name, commander, and flavor messages") {
                                VStack(spacing: 12) {
                                    arcaneTextField("Player name", text: $name)
                                    arcaneTextField("Commander", text: $primaryCommander)
                                    arcaneTextField("Partner commander", text: $partnerCommander)

                                    Button {
                                        store.castCommander(for: playerID)
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: "sparkles")
                                                .font(.system(size: 14, weight: .semibold))
                                            Text("Cast Commander (+2 Tax)")
                                                .font(.system(size: 14, weight: .semibold))
                                            Spacer()
                                            let tax = player.counters.first(where: { $0.name == "Commander Tax" })?.value ?? 0
                                            Text("\(tax)")
                                                .font(.georgia(16, bold: true))
                                                .monospacedDigit()
                                                .foregroundStyle(Arcane.lavender)
                                        }
                                        .foregroundStyle(Arcane.cream)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 12)
                                        .background(Arcane.violet.opacity(0.2), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .stroke(Arcane.violet.opacity(0.3), lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)

                                    arcaneTextField("Victory message", text: $victoryMessage)
                                    arcaneTextField("Defeat message", text: $defeatMessage)
                                }
                            }

                            // Appearance section
                            SectionCard(title: "Appearance", subtitle: "Color theme and background image") {
                                VStack(alignment: .leading, spacing: 12) {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 12) {
                                            ForEach(PlayerTheme.presets, id: \.self) { theme in
                                                Button {
                                                    selectedTheme = theme
                                                } label: {
                                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                        .fill(
                                                            LinearGradient(
                                                                colors: [Color(hex: theme.primaryHex), Color(hex: theme.secondaryHex)],
                                                                startPoint: .topLeading,
                                                                endPoint: .bottomTrailing
                                                            )
                                                        )
                                                        .frame(width: 64, height: 64)
                                                        .overlay(
                                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                                .stroke(
                                                                    selectedTheme == theme ? Arcane.relicGold : Color.white.opacity(0.1),
                                                                    lineWidth: selectedTheme == theme ? 2.5 : 1
                                                                )
                                                        )
                                                        .shadow(
                                                            color: selectedTheme == theme ? Arcane.relicGold.opacity(0.5) : .clear,
                                                            radius: 6
                                                        )
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                        .padding(.vertical, 4)
                                    }

                                    PhotosPicker(selection: $pickerItem, matching: .images) {
                                        Label("Choose background image", systemImage: "photo.on.rectangle")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Arcane.lavender)
                                    }
                                }
                            }

                            // Counters section
                            SectionCard(title: "Counters", subtitle: "Track poison, energy, and custom values") {
                                VStack(spacing: 10) {
                                    ForEach(player.counters) { counter in
                                        HStack {
                                            Text(counter.name)
                                                .font(.georgia(14))
                                                .foregroundStyle(Arcane.cream)
                                            Spacer()
                                            Stepper("\(counter.value)", value: binding(for: counter), in: 0...999)
                                                .labelsHidden()
                                                .foregroundStyle(Arcane.lavender)
                                            Button(role: counter.isBuiltIn ? nil : .destructive) {
                                                store.removeCounter(for: playerID, counterID: counter.id)
                                            } label: {
                                                Image(systemName: counter.isBuiltIn ? "arrow.counterclockwise" : "trash")
                                                    .foregroundStyle(counter.isBuiltIn ? Arcane.mist : Arcane.bloodRose)
                                            }
                                            .padding(.leading, 6)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    }

                                    HStack(spacing: 10) {
                                        arcaneTextField("Custom counter", text: $customCounterName)
                                        Button("Add") {
                                            store.addCustomCounter(for: playerID, name: customCounterName)
                                            customCounterName = ""
                                        }
                                        .buttonStyle(ArcaneButtonStyle())
                                    }
                                }
                            }
                        }
                        .padding(16)
                    }
                    .navigationTitle(player.name)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarColorScheme(.dark, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") {
                                dismiss()
                            }
                            .foregroundStyle(Arcane.mist)
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                save()
                                dismiss()
                            }
                            .foregroundStyle(Arcane.relicGold)
                        }
                    }
                    .task {
                        load(player)
                    }
                    .onChange(of: pickerItem) { _, newValue in
                        guard let newValue else { return }
                        Task {
                            if let data = try? await newValue.loadTransferable(type: Data.self) {
                                selectedTheme.imageData = data
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func arcaneTextField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .font(.georgia(15))
            .foregroundStyle(Arcane.cream)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
    }

    private func binding(for counter: CounterValue) -> Binding<Int> {
        Binding {
            player?.counters.first(where: { $0.id == counter.id })?.value ?? counter.value
        } set: { newValue in
            store.setCounter(for: playerID, counterID: counter.id, value: newValue)
        }
    }

    private func load(_ player: PlayerState) {
        name = player.name
        primaryCommander = player.primaryCommanderName
        partnerCommander = player.partnerCommanderName
        victoryMessage = player.victoryMessage
        defeatMessage = player.defeatMessage
        selectedTheme = player.theme
    }

    private func save() {
        store.renamePlayer(playerID, to: name)
        store.setCommanderNames(for: playerID, primary: primaryCommander, partner: partnerCommander)
        store.setMessages(for: playerID, victory: victoryMessage, defeat: defeatMessage)
        store.setTheme(for: playerID, theme: selectedTheme)
    }
}

// MARK: - CommanderDamageEditor

private struct CommanderDamageEditor: View {
    @EnvironmentObject private var store: GameStore
    let playerID: UUID

    var body: some View {
        let attackers = store.state.players.filter { $0.id != playerID }

        VStack(alignment: .leading, spacing: 14) {
            ForEach(attackers) { attacker in
                VStack(alignment: .leading, spacing: 10) {
                    Text(attacker.name)
                        .font(.georgia(15, bold: true))
                        .foregroundStyle(Arcane.cream)

                    ForEach(CommanderSlot.allCases) { slot in
                        HStack {
                            Text(slot.title)
                                .font(.system(size: 13))
                                .foregroundStyle(Arcane.mist)
                            Spacer()
                            Stepper(
                                "\(currentValue(from: attacker.id, slot: slot))",
                                value: binding(attackerID: attacker.id, slot: slot),
                                in: 0...99
                            )
                            .foregroundStyle(Arcane.lavender)
                        }
                    }
                }
                .padding(.vertical, 4)

                if attacker.id != attackers.last?.id {
                    Divider()
                        .background(Color.white.opacity(0.08))
                }
            }

            Button("Reset Commander Damage") {
                store.resetCommanderDamage(for: playerID)
            }
            .buttonStyle(DestructiveButtonStyle())
        }
    }

    private func currentValue(from attackerID: UUID, slot: CommanderSlot) -> Int {
        guard let player = store.state.players.first(where: { $0.id == playerID }) else { return 0 }
        return player.incomingCommanderDamage.first(where: { $0.sourcePlayerID == attackerID && $0.slot == slot })?.amount ?? 0
    }

    private func binding(attackerID: UUID, slot: CommanderSlot) -> Binding<Int> {
        Binding {
            currentValue(from: attackerID, slot: slot)
        } set: { newValue in
            store.setCommanderDamage(targetID: playerID, sourceID: attackerID, slot: slot, amount: newValue)
        }
    }
}

// MARK: - ManualLifeSheet

struct ManualLifeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: UUID
    @State private var value = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Arcane.voidToObsidian.ignoresSafeArea()

                VStack(spacing: 24) {
                    // Life display
                    Text(value.isEmpty ? "—" : value)
                        .font(.georgia(42, bold: true))
                        .monospacedDigit()
                        .foregroundStyle(Arcane.cream)
                        .frame(minWidth: 160, minHeight: 80)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                        .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Arcane.violet.opacity(0.4), lineWidth: 1.5)
                        )
                        .shadow(color: Arcane.violet.opacity(0.2), radius: 12)

                    // Numpad grid
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                        spacing: 12
                    ) {
                        ForEach(["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "⌫", "Set"], id: \.self) { token in
                            Button {
                                handleKey(token)
                            } label: {
                                Text(token)
                                    .font(.georgia(20, bold: token == "Set"))
                                    .foregroundStyle(token == "Set" ? Arcane.lavender : Arcane.cream)
                                    .frame(maxWidth: .infinity, minHeight: 64)
                                    .background(
                                        token == "Set"
                                            ? Arcane.violet.opacity(0.25)
                                            : Color.white.opacity(0.05),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(
                                                token == "Set"
                                                    ? Arcane.violet.opacity(0.4)
                                                    : Color.white.opacity(0.08),
                                                lineWidth: 1
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Manual Life")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundStyle(Arcane.mist)
                }
            }
            .task {
                if let player = store.state.players.first(where: { $0.id == playerID }) {
                    value = String(player.life)
                }
            }
        }
    }

    private func handleKey(_ token: String) {
        switch token {
        case "⌫":
            if !value.isEmpty {
                value.removeLast()
            }
        case "Set":
            if let life = Int(value) {
                store.setLife(for: playerID, to: life)
                dismiss()
            }
        default:
            if value.count < 4 {
                value.append(token)
            }
        }
    }
}
