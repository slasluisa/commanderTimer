import PhotosUI
import SwiftUI

struct ContentView: View {
    var body: some View {
        BattlefieldScreen()
    }
}

private enum CommandCenterTab: Hashable {
    case game
    case tools
    case cards
    case modes
    case settings
}

private enum TableEdge {
    case top
    case bottom
    case left
    case right

    var rotation: Double {
        switch self {
        case .top:
            return 180
        case .bottom:
            return 0
        case .left:
            return 90
        case .right:
            return -90
        }
    }
}

private struct BattlefieldScreen: View {
    @EnvironmentObject private var store: GameStore
    @State private var selectedPlayer: PlayerState?
    @State private var manualLifePlayer: PlayerState?
    @State private var showingCommandCenter = false
    @State private var commandCenterTab: CommandCenterTab = .game

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#F3EFE7"), Color(hex: "#E3DED4")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            GeometryReader { geometry in
                ZStack {
                    RoundedRectangle(cornerRadius: 48, style: .continuous)
                        .fill(.black)
                        .padding(18)

                    BattlefieldBoard(
                        players: store.state.players,
                        onEdit: { selectedPlayer = $0 },
                        onManualLife: { manualLifePlayer = $0 }
                    )
                    .padding(30)

                    CenterHub(
                        activePlayerName: store.activePlayer?.name ?? "No Active Player",
                        isClockRunning: store.state.chessClock.isRunning,
                        onOpenMenu: { showingCommandCenter = true },
                        onPassTurn: { store.advanceTurn() }
                    )
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                }
            }
            .padding(.vertical, 8)
        }
        .sheet(item: $selectedPlayer) { player in
            PlayerDetailSheet(playerID: player.id)
                .presentationDetents([.large])
        }
        .sheet(item: $manualLifePlayer) { player in
            ManualLifeSheet(playerID: player.id)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showingCommandCenter) {
            CommandCenterSheet(selection: $commandCenterTab) { player in
                showingCommandCenter = false
                selectedPlayer = player
            }
            .presentationDetents([.fraction(0.7), .large])
            .presentationDragIndicator(.visible)
        }
    }
}

private struct BattlefieldBoard: View {
    let players: [PlayerState]
    let onEdit: (PlayerState) -> Void
    let onManualLife: (PlayerState) -> Void

    private let divider: CGFloat = 10

    var body: some View {
        Group {
            switch players.count {
            case 2:
                VStack(spacing: divider) {
                    BattlefieldTile(player: players[0], edge: .top, onEdit: { onEdit(players[0]) }, onManualLife: { onManualLife(players[0]) })
                    BattlefieldTile(player: players[1], edge: .bottom, onEdit: { onEdit(players[1]) }, onManualLife: { onManualLife(players[1]) })
                }
            case 3:
                VStack(spacing: divider) {
                    BattlefieldTile(player: players[0], edge: .top, onEdit: { onEdit(players[0]) }, onManualLife: { onManualLife(players[0]) })
                    HStack(spacing: divider) {
                        BattlefieldTile(player: players[1], edge: .left, onEdit: { onEdit(players[1]) }, onManualLife: { onManualLife(players[1]) })
                        BattlefieldTile(player: players[2], edge: .right, onEdit: { onEdit(players[2]) }, onManualLife: { onManualLife(players[2]) })
                    }
                }
            case 4:
                VStack(spacing: divider) {
                    HStack(spacing: divider) {
                        BattlefieldTile(player: players[0], edge: .left, onEdit: { onEdit(players[0]) }, onManualLife: { onManualLife(players[0]) })
                        BattlefieldTile(player: players[1], edge: .right, onEdit: { onEdit(players[1]) }, onManualLife: { onManualLife(players[1]) })
                    }
                    HStack(spacing: divider) {
                        BattlefieldTile(player: players[2], edge: .left, onEdit: { onEdit(players[2]) }, onManualLife: { onManualLife(players[2]) })
                        BattlefieldTile(player: players[3], edge: .right, onEdit: { onEdit(players[3]) }, onManualLife: { onManualLife(players[3]) })
                    }
                }
            default:
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: divider) {
                        ForEach(players) { player in
                            BattlefieldTile(player: player, edge: .bottom, onEdit: { onEdit(player) }, onManualLife: { onManualLife(player) })
                                .frame(minHeight: 220)
                        }
                    }
                }
            }
        }
    }
}

private struct BattlefieldTile: View {
    @EnvironmentObject private var store: GameStore

    let player: PlayerState
    let edge: TableEdge
    let onEdit: () -> Void
    let onManualLife: () -> Void

    private var nonZeroCounters: [CounterValue] {
        player.counters.filter { $0.value > 0 }.prefix(3).map { $0 }
    }

    private var clockString: String {
        store.formattedDuration(store.remainingClock(for: player.id))
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                tileBackground

                RotatedLifeFace(
                    player: player,
                    edge: edge,
                    onManualLife: onManualLife
                )
                .padding(geometry.size.width * 0.08)

                VStack {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(player.name)
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .lineLimit(1)
                            Text(clockString)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.black.opacity(0.68))
                        }
                        Spacer()
                        if store.state.activePlayerID == player.id {
                            Text("LIVE")
                                .font(.caption2.weight(.black))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.72), in: Capsule())
                        }
                    }
                    .padding(16)

                    Spacer()

                    if !nonZeroCounters.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(nonZeroCounters) { counter in
                                SmallCounterBadge(counter: counter)
                            }
                            Spacer()
                        }
                        .padding(16)
                    }
                }

                if player.isEliminated {
                    Color.black.opacity(0.45)
                    VStack(spacing: 6) {
                        Text("DEFEATED")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                        Text(player.defeatMessage)
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(20)
                    .multilineTextAlignment(.center)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .stroke(store.state.activePlayerID == player.id ? Color.white.opacity(0.82) : .clear, lineWidth: 4)
            )
            .contentShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
            .onLongPressGesture(minimumDuration: 0.45, perform: onEdit)
        }
    }

    @ViewBuilder
    private var tileBackground: some View {
        if let imageData = player.theme.imageData, let uiImage = UIImage(data: imageData) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.2), Color(hex: player.theme.primaryHex).opacity(0.35)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else {
            LinearGradient(
                colors: [Color(hex: player.theme.secondaryHex), Color(hex: player.theme.primaryHex)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

private struct RotatedLifeFace: View {
    @EnvironmentObject private var store: GameStore

    let player: PlayerState
    let edge: TableEdge
    let onManualLife: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            LifeAdjustButton(symbol: "minus", tint: Color.black.opacity(0.24)) {
                store.adjustLife(for: player.id, by: -1)
            } onLongPress: {
                store.adjustLife(for: player.id, by: -10)
            }

            Spacer()

            Button(action: onManualLife) {
                Text("\(player.life)")
                    .font(.system(size: 96, weight: .black, design: .rounded))
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .foregroundStyle(.black)
                    .contentTransition(.numericText())
            }
            .buttonStyle(.plain)

            Spacer()

            LifeAdjustButton(symbol: "plus", tint: Color.black.opacity(0.24)) {
                store.adjustLife(for: player.id, by: 1)
            } onLongPress: {
                store.adjustLife(for: player.id, by: 10)
            }
        }
        .padding(.vertical, 16)
        .rotationEffect(.degrees(edge.rotation))
    }
}

private struct LifeAdjustButton: View {
    let symbol: String
    let tint: Color
    let action: () -> Void
    let onLongPress: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .black))
                .foregroundStyle(tint)
                .frame(width: 54, height: 54)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                onLongPress()
            }
        )
    }
}

private struct SmallCounterBadge: View {
    let counter: CounterValue

    var body: some View {
        HStack(spacing: 6) {
            Text(counter.name)
                .lineLimit(1)
            Text("\(counter.value)")
                .font(.caption.monospacedDigit().weight(.bold))
        }
        .font(.caption2.weight(.black))
        .foregroundStyle(.black.opacity(0.72))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.52), in: Capsule())
    }
}

private struct CenterHub: View {
    let activePlayerName: String
    let isClockRunning: Bool
    let onOpenMenu: () -> Void
    let onPassTurn: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Button(action: onOpenMenu) {
                ZStack {
                    Hexagon()
                        .fill(.black)
                    Hexagon()
                        .stroke(
                            LinearGradient(
                                colors: [Color(hex: "#9AE3FF"), Color(hex: "#E0A8FF")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 6
                        )
                    VStack(spacing: 6) {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 24, weight: .black))
                        Text(isClockRunning ? "Clock On" : "Clock Paused")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(.white)
                }
                .frame(width: 108, height: 116)
            }
            .buttonStyle(.plain)

            Button(action: onPassTurn) {
                Text("Pass Turn")
                    .font(.caption.weight(.black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.black.opacity(0.9), in: Capsule())
            }
            .buttonStyle(.plain)

            Text(activePlayerName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.black.opacity(0.8))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.white.opacity(0.7), in: Capsule())
        }
        .shadow(color: .black.opacity(0.2), radius: 14, y: 10)
    }
}

private struct Hexagon: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height

        var path = Path()
        path.move(to: CGPoint(x: width / 2, y: 0))
        path.addLine(to: CGPoint(x: width, y: height * 0.25))
        path.addLine(to: CGPoint(x: width, y: height * 0.75))
        path.addLine(to: CGPoint(x: width / 2, y: height))
        path.addLine(to: CGPoint(x: 0, y: height * 0.75))
        path.addLine(to: CGPoint(x: 0, y: height * 0.25))
        path.closeSubpath()
        return path
    }
}

private struct CommandCenterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: CommandCenterTab
    let onEditPlayer: (PlayerState) -> Void

    var body: some View {
        NavigationStack {
            TabView(selection: $selection) {
                GameCenterView(onEditPlayer: onEditPlayer)
                    .tag(CommandCenterTab.game)
                    .tabItem {
                        Label("Game", systemImage: "person.3.sequence.fill")
                    }

                ToolsView()
                    .tag(CommandCenterTab.tools)
                    .tabItem {
                        Label("Tools", systemImage: "dice.fill")
                    }

                CardSearchView()
                    .tag(CommandCenterTab.cards)
                    .tabItem {
                        Label("Cards", systemImage: "magnifyingglass")
                    }

                ModesView()
                    .tag(CommandCenterTab.modes)
                    .tabItem {
                        Label("Modes", systemImage: "sparkles.rectangle.stack")
                    }

                SettingsView()
                    .tag(CommandCenterTab.settings)
                    .tabItem {
                        Label("Settings", systemImage: "slider.horizontal.3")
                    }
            }
            .navigationTitle("Command Center")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct GameCenterView: View {
    @EnvironmentObject private var store: GameStore
    let onEditPlayer: (PlayerState) -> Void

    var body: some View {
        Form {
            Section("Match") {
                LabeledContent("Active player", value: store.activePlayer?.name ?? "None")
                LabeledContent("Game clock", value: store.formattedDuration(store.gameElapsed()))
                LabeledContent("Current turn", value: store.formattedDuration(store.currentTurnElapsed()))

                HStack {
                    Button("Pass Turn") {
                        store.advanceTurn()
                    }
                    .buttonStyle(PrimaryActionButtonStyle())

                    Button(store.state.chessClock.isRunning ? "Pause Clock" : "Resume Clock") {
                        store.toggleChessClock()
                    }
                    .buttonStyle(SecondaryActionButtonStyle())
                }
            }

            Section("Players") {
                Stepper("Players: \(store.state.players.count)", value: Binding(
                    get: { store.state.players.count },
                    set: { store.setPlayerCount($0) }
                ), in: 2...10)

                ForEach(store.state.players) { player in
                    Button {
                        onEditPlayer(player)
                    } label: {
                        HStack {
                            Text(player.name)
                            Spacer()
                            Text("\(player.life)")
                                .font(.headline.monospacedDigit())
                        }
                    }
                }
            }

            Section("Reset") {
                Button("New Game", role: .destructive) {
                    store.resetGame()
                }
            }
        }
    }
}

private struct PlayerDetailSheet: View {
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
            if let player {
                Form {
                    Section("Profile") {
                        TextField("Player name", text: $name)
                        TextField("Commander", text: $primaryCommander)
                        TextField("Partner commander", text: $partnerCommander)
                        TextField("Victory message", text: $victoryMessage)
                        TextField("Defeat message", text: $defeatMessage)
                    }

                    Section("Appearance") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(PlayerTheme.presets, id: \.self) { theme in
                                    Button {
                                        selectedTheme = theme
                                    } label: {
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color(hex: theme.primaryHex), Color(hex: theme.secondaryHex)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 72, height: 72)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                                    .stroke(selectedTheme == theme ? Color.primary : .clear, lineWidth: 3)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }

                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label("Choose background image", systemImage: "photo.on.rectangle")
                        }
                    }

                    Section("Counters") {
                        ForEach(player.counters) { counter in
                            HStack {
                                Text(counter.name)
                                Spacer()
                                Stepper("\(counter.value)", value: binding(for: counter), in: 0...999)
                                    .labelsHidden()
                                Button(role: .destructive) {
                                    store.removeCounter(for: playerID, counterID: counter.id)
                                } label: {
                                    Image(systemName: counter.isBuiltIn ? "arrow.counterclockwise" : "trash")
                                }
                            }
                        }

                        HStack {
                            TextField("Custom counter", text: $customCounterName)
                            Button("Add") {
                                store.addCustomCounter(for: playerID, name: customCounterName)
                                customCounterName = ""
                            }
                        }
                    }

                    Section("Commander Damage") {
                        CommanderDamageEditor(playerID: playerID)
                    }
                }
                .navigationTitle(player.name)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") {
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            save()
                            dismiss()
                        }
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

private struct CommanderDamageEditor: View {
    @EnvironmentObject private var store: GameStore
    let playerID: UUID

    var body: some View {
        let attackers = store.state.players.filter { $0.id != playerID }

        VStack(alignment: .leading, spacing: 14) {
            ForEach(attackers) { attacker in
                VStack(alignment: .leading, spacing: 10) {
                    Text(attacker.name)
                        .font(.headline)
                    ForEach(CommanderSlot.allCases) { slot in
                        HStack {
                            Text(slot.title)
                            Spacer()
                            Stepper("\(currentValue(from: attacker.id, slot: slot))", value: binding(attackerID: attacker.id, slot: slot), in: 0...99)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Button("Reset Commander Damage", role: .destructive) {
                store.resetCommanderDamage(for: playerID)
            }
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

private struct ManualLifeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: GameStore

    let playerID: UUID
    @State private var value = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                TextField("Life total", text: $value)
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    ForEach(["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "⌫", "Set"], id: \.self) { token in
                        Button {
                            handleKey(token)
                        } label: {
                            Text(token)
                                .font(.title2.weight(.bold))
                                .frame(maxWidth: .infinity, minHeight: 64)
                        }
                        .buttonStyle(SecondaryActionButtonStyle())
                    }
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Manual Life")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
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

private struct ToolsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var dieSides = 20.0
    @State private var quantity = 1.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionCard(title: "Dice & Coin", subtitle: "D4 through D20, high roll, and quick coin flips") {
                    VStack(spacing: 14) {
                        LabeledContent("Sides", value: "d\(Int(dieSides))")
                        Slider(value: $dieSides, in: 4...20, step: 2)
                        LabeledContent("Quantity", value: "\(Int(quantity))")
                        Slider(value: $quantity, in: 1...6, step: 1)

                        HStack(spacing: 12) {
                            Button("Roll Dice") {
                                store.rollDice(sides: Int(dieSides), quantity: Int(quantity))
                            }
                            .buttonStyle(PrimaryActionButtonStyle())

                            Button("High Roll") {
                                store.highRoll()
                            }
                            .buttonStyle(SecondaryActionButtonStyle())

                            Button("Coin Flip") {
                                store.flipCoin()
                            }
                            .buttonStyle(SecondaryActionButtonStyle())
                        }
                    }
                }

                SectionCard(title: "Timers", subtitle: "Game stopwatch, current turn, and speed-chess player banks") {
                    VStack(alignment: .leading, spacing: 12) {
                        MetricPill(title: "Game", value: store.formattedDuration(store.gameElapsed()))
                        MetricPill(title: "Turn", value: store.formattedDuration(store.currentTurnElapsed()))
                        MetricPill(title: "Active", value: store.activePlayer?.name ?? "None")

                        HStack(spacing: 12) {
                            Button(store.state.gameClock.runningSince == nil ? "Start Game Clock" : "Pause Game Clock") {
                                store.toggleGameClock()
                            }
                            .buttonStyle(SecondaryActionButtonStyle())

                            Button(store.state.chessClock.isRunning ? "Pause Chess Clock" : "Resume Chess Clock") {
                                store.toggleChessClock()
                            }
                            .buttonStyle(PrimaryActionButtonStyle())
                        }
                    }
                }

                SectionCard(title: "History", subtitle: "Latest dice rolls, flips, and timer events") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(store.state.toolHistory) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.message)
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        if store.state.toolHistory.isEmpty {
                            Text("No rolls yet.")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(16)
        }
        .navigationTitle("Tools")
        .background(
            LinearGradient(colors: [Color(hex: "#111827"), Color(hex: "#1F2937")], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }
}

private struct CardSearchView: View {
    @State private var searchText = ""
    @State private var cards: [ScryfallCard] = []
    @State private var selectedCard: ScryfallCard?
    @State private var printings: [ScryfallCard] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }

            ForEach(cards) { card in
                Button {
                    selectedCard = card
                    Task {
                        await loadPrintings(for: card)
                    }
                } label: {
                    HStack(spacing: 14) {
                        AsyncCardImage(url: card.displayImageURL)
                            .frame(width: 66, height: 92)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(card.name)
                                .font(.headline)
                            Text(card.typeLine)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text("\(card.setName) • \(card.displayPrice)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .overlay {
            if isLoading {
                ProgressView("Searching Scryfall…")
            }
        }
        .navigationTitle("Card Search")
        .searchable(text: $searchText, prompt: "Search any MTG card")
        .onSubmit(of: .search) {
            Task { await search() }
        }
        .sheet(item: $selectedCard) { card in
            CardDetailSheet(card: card, printings: printings)
        }
    }

    private func search() async {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        isLoading = true
        errorMessage = nil
        do {
            cards = try await ScryfallService.shared.searchCards(query: searchText)
        } catch {
            errorMessage = "Card lookup failed. Check your connection and try again."
        }
        isLoading = false
    }

    private func loadPrintings(for card: ScryfallCard) async {
        guard let uri = card.printsSearchURI else { return }
        do {
            printings = try await ScryfallService.shared.printings(for: uri)
        } catch {
            printings = []
        }
    }
}

private struct CardDetailSheet: View {
    let card: ScryfallCard
    let printings: [ScryfallCard]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    AsyncCardImage(url: card.displayImageURL)
                        .frame(height: 360)
                        .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(card.name)
                            .font(.system(size: 30, weight: .black, design: .rounded))
                        Text(card.typeLine)
                            .foregroundStyle(.secondary)
                        Text(card.oracleText ?? card.cardFaces?.compactMap(\.oracleText).joined(separator: "\n\n") ?? "No oracle text available.")
                    }

                    SectionCard(title: "Market", subtitle: card.displayPrice) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Set: \(card.setName)")
                            Text("Collector #: \(card.collectorNumber)")
                            Text("Rarity: \(card.rarity.capitalized)")
                        }
                    }

                    SectionCard(title: "Legality", subtitle: "Quick rules lookup") {
                        FlowLayout(items: card.legalities.sorted(by: { $0.key < $1.key }), itemContent: { format, legality in
                            Text("\(format.capitalized): \(legality.capitalized)")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(legality == "legal" ? Color.green.opacity(0.2) : Color.white.opacity(0.08), in: Capsule())
                        })
                    }

                    if !printings.isEmpty {
                        SectionCard(title: "Printings", subtitle: "Available versions") {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(printings.prefix(12)) { printing in
                                    HStack {
                                        Text(printing.setName)
                                        Spacer()
                                        Text(printing.displayPrice)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Card Details")
        }
    }
}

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

                            if let currentCard = deck.currentCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(currentCard.title)
                                        .font(.headline)
                                    if !currentCard.subtitle.isEmpty {
                                        Text(currentCard.subtitle)
                                            .foregroundStyle(.secondary)
                                    }
                                    if !currentCard.detail.isEmpty {
                                        Text(currentCard.detail)
                                            .font(.subheadline)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            } else {
                                Text("No card revealed yet.")
                                    .foregroundStyle(.secondary)
                            }

                            HStack(spacing: 12) {
                                Button(deck.cards.isEmpty && deck.currentCard == nil ? "Load Deck" : "Draw") {
                                    Task { await loadOrDraw(kind) }
                                }
                                .buttonStyle(PrimaryActionButtonStyle())

                                Button("Reshuffle") {
                                    store.reshuffleMode(kind)
                                }
                                .buttonStyle(SecondaryActionButtonStyle())
                            }

                            Text("Deck \(deck.cards.count) • Discard \(deck.discard.count)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(16)
        }
        .navigationTitle("Modes")
        .background(
            LinearGradient(colors: [Color(hex: "#171123"), Color(hex: "#2A1F4F")], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
        )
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

private struct SettingsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var startingLife: Double = 40
    @State private var defaultPlayers: Double = 4
    @State private var defaultChessMinutes: Double = 20

    var body: some View {
        Form {
            Section("Defaults") {
                LabeledContent("Starting life", value: "\(Int(startingLife))")
                Slider(value: $startingLife, in: 20...60, step: 5)

                LabeledContent("Default players", value: "\(Int(defaultPlayers))")
                Slider(value: $defaultPlayers, in: 2...10, step: 1)

                LabeledContent("Chess clock minutes", value: "\(Int(defaultChessMinutes))")
                Slider(value: $defaultChessMinutes, in: 5...60, step: 1)
            }

            Section("Actions") {
                Button("Apply Defaults") {
                    store.setStartingLife(Int(startingLife))
                    store.state.settings.defaultPlayerCount = Int(defaultPlayers)
                    store.setChessMinutes(defaultChessMinutes)
                }

                Button("New Game", role: .destructive) {
                    store.resetGame()
                }
            }

            Section("Included Feature Set") {
                Text("Life totals, commander damage, partner commanders, poison and custom counters, dice and coin tools, Scryfall card search, Planechase, Archenemy, Bounty, a game stopwatch, turn tracker, and a speed-chess style player timer.")
                    .font(.subheadline)
            }
        }
        .navigationTitle("Settings")
        .task {
            startingLife = Double(store.state.settings.startingLife)
            defaultPlayers = Double(store.state.settings.defaultPlayerCount)
            defaultChessMinutes = store.state.settings.defaultChessMinutes
        }
    }
}

private struct AsyncCardImage: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { image in
            image
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        } placeholder: {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(ProgressView())
        }
    }
}

private struct MetricPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.08), in: Capsule())
    }
}

private struct SectionCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 24, weight: .black, design: .rounded))
                Text(subtitle)
                    .foregroundStyle(.secondary)
            }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

private struct CircleActionButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .frame(width: 50, height: 50)
            .background(color.opacity(configuration.isPressed ? 0.7 : 1), in: Circle())
    }
}

private struct PrimaryActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(.black)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color(hex: "#F3D39A").opacity(configuration.isPressed ? 0.65 : 1), in: Capsule())
    }
}

private struct SecondaryActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.white.opacity(configuration.isPressed ? 0.08 : 0.14), in: Capsule())
    }
}

private struct FlowLayout<Data, Content>: View where Data: RandomAccessCollection, Data.Element == (key: String, value: String), Content: View {
    let items: Data
    let itemContent: (String, String) -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, pair in
                itemContent(pair.key, pair.value)
            }
        }
    }
}

private extension GameStore {
    func formattedDuration(_ interval: TimeInterval) -> String {
        let totalSeconds = max(0, Int(interval))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

private extension Color {
    init(hex: String) {
        let sanitized = hex.replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }
}
