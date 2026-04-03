import SwiftUI

// MARK: - TableEdge

enum TableEdge {
    case top, bottom, left, right

    var rotation: Double {
        switch self {
        case .top: return 180
        case .bottom: return 0
        case .left: return 90
        case .right: return -90
        }
    }
}

// MARK: - BattlefieldBoard

struct BattlefieldBoard: View {
    let players: [PlayerState]
    let onEdit: (PlayerState) -> Void
    let onManualLife: (PlayerState) -> Void
    let onPassTurn: () -> Void
    let onStartGame: () -> Void
    let onTakePriority: (PlayerState) -> Void
    let onReleasePriority: () -> Void
    var commanderDamageTrackerID: PlayerID?
    let onCommanderDamage: (PlayerState) -> Void
    let onDismissCommanderDamage: () -> Void
    var ghostSeatIndex: Int?
    @EnvironmentObject private var battlefieldEnv: BattlefieldEnvironment
    private var tension: Float { battlefieldEnv.tension }

    private let divider: CGFloat = DividerView.thickness

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            Group {
                switch players.count {
                case 2:
                    if size.width > size.height {
                        HStack(spacing: 0) {
                            tile(for: 0, edge: .left, size: size)
                            DividerView(axis: .vertical, tension: tension)
                            tile(for: 1, edge: .right, size: size)
                        }
                    } else {
                        VStack(spacing: 0) {
                            tile(for: 0, edge: .top, size: size)
                            DividerView(axis: .horizontal, tension: tension)
                            tile(for: 1, edge: .bottom, size: size)
                        }
                    }
                case 3:
                    ghostAwareFourGrid(size: size)
                case 4:
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            tile(for: 0, edge: .top, size: size)
                            DividerView(axis: .vertical, tension: tension)
                            tile(for: 1, edge: .top, size: size)
                        }
                        DividerView(axis: .horizontal, tension: tension)
                        HStack(spacing: 0) {
                            tile(for: 3, edge: .bottom, size: size)
                            DividerView(axis: .vertical, tension: tension)
                            tile(for: 2, edge: .bottom, size: size)
                        }
                    }
                default:
                    let columns = gridColumnCount(for: size)
                    let rows = CGFloat((players.count + columns - 1) / columns)
                    let minTileHeight = max(180, (size.height - ((rows + 1) * divider) - 8) / rows)

                    ScrollView {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: divider), count: columns),
                            spacing: divider
                        ) {
                            ForEach(Array(players.enumerated()), id: \.element.id) { index, _ in
                                tile(for: index, edge: .bottom, size: size)
                                    .frame(minHeight: minTileHeight)
                            }
                        }
                        .padding(4)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func tile(for index: Int, edge: TableEdge, size: CGSize) -> some View {
        let player = players[index]
        BattlefieldTile(
            player: player,
            edge: edge,
            onEdit: { onEdit(player) },
            onManualLife: { onManualLife(player) },
            onPassTurn: onPassTurn,
            onStartGame: onStartGame,
            onTakePriority: { onTakePriority(player) },
            onReleasePriority: onReleasePriority,
            commanderDamageTrackerID: commanderDamageTrackerID,
            requestingEdge: requestingEdge(for: size),
            onCommanderDamage: { onCommanderDamage(player) },
            onDismissCommanderDamage: onDismissCommanderDamage
        )
    }

    private func requestingEdge(for size: CGSize) -> TableEdge? {
        guard let trackerID = commanderDamageTrackerID,
            let trackerIndex = players.firstIndex(where: { $0.id == trackerID })
        else {
            return nil
        }
        return edgeForPlayer(at: trackerIndex, size: size)
    }

    private func edgeForPlayer(at index: Int, size: CGSize? = nil) -> TableEdge {
        let isLandscape = (size?.width ?? 0) > (size?.height ?? 0)
        switch players.count {
        case 2:
            if isLandscape {
                return index == 0 ? .left : .right
            }
            return index == 0 ? .top : .bottom
        case 3:
            let ghost = ghostSeatIndex ?? 0
            let slots = ghostSlotMapping(ghostIndex: ghost)
            if let gridPos = slots.firstIndex(where: { $0 == index }) {
                return gridPos < 2 ? .top : .bottom
            }
            return .bottom
        case 4:
            return index < 2 ? .top : .bottom
        default:
            return .bottom
        }
    }

    private func gridColumnCount(for size: CGSize) -> Int {
        if size.width >= 1180 {
            return 4
        }
        if size.width >= 800 || size.width > size.height {
            return 3
        }
        return 2
    }

    @ViewBuilder
    private func ghostAwareFourGrid(size: CGSize) -> some View {
        let ghost = ghostSeatIndex ?? 0
        let slots = ghostSlotMapping(ghostIndex: ghost)

        VStack(spacing: 0) {
            HStack(spacing: 0) {
                slotView(slots[0], edge: .top, size: size)
                DividerView(axis: .vertical, tension: tension)
                slotView(slots[1], edge: .top, size: size)
            }
            DividerView(axis: .horizontal, tension: tension)
            HStack(spacing: 0) {
                slotView(slots[3], edge: .bottom, size: size)
                DividerView(axis: .vertical, tension: tension)
                slotView(slots[2], edge: .bottom, size: size)
            }
        }
    }

    private func ghostSlotMapping(ghostIndex: Int) -> [Int?] {
        var slots: [Int?] = Array(repeating: nil, count: 4)
        var playerIndex = 0

        for gridPosition in 0..<4 {
            if gridPosition == ghostIndex {
                slots[gridPosition] = nil
            } else {
                slots[gridPosition] = playerIndex
                playerIndex += 1
            }
        }

        return slots
    }

    @ViewBuilder
    private func slotView(_ playerIndex: Int?, edge: TableEdge, size: CGSize) -> some View {
        if let playerIndex {
            tile(for: playerIndex, edge: edge, size: size)
        } else {
            GhostTile()
        }
    }
}

// MARK: - GhostTile

struct GhostTile: View {
    var body: some View {
        ZStack {
            Color.black
            Arcane.void.opacity(0.6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.04), lineWidth: 1)
        )
    }
}
