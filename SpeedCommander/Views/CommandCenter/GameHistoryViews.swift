import SwiftUI

struct GameHistoryView: View {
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

struct PlayerStatsSection: View {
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
            SectionCard(
                title: stat.name, subtitle: "\(stat.gamesPlayed) game\(stat.gamesPlayed == 1 ? "" : "s") played"
            ) {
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
