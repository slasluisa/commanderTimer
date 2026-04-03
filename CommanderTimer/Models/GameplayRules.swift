import Foundation

enum EliminationRules {
    static func eliminationReason(for player: PlayerState, settings: AppSettings) -> String? {
        if settings.autoEliminateOnZeroLife && player.life <= 0 {
            return "\(player.name) eliminated (life <= 0)"
        }

        let poison = player.counters.first(where: { $0.name == "Poison" })?.value ?? 0
        if poison >= settings.poisonThreshold {
            return "\(player.name) eliminated (\(poison) poison)"
        }

        if let entry = player.incomingCommanderDamage.first(where: { $0.amount >= settings.commanderDamageThreshold }) {
            return "\(player.name) eliminated (\(entry.amount) commander damage from \(entry.sourcePlayerName))"
        }

        return nil
    }
}

enum TurnRules {
    static func nextAlivePlayerID(players: [PlayerState], after currentID: PlayerID) -> PlayerID? {
        guard let currentIndex = players.firstIndex(where: { $0.id == currentID }) else {
            return players.first(where: { !$0.isEliminated })?.id
        }

        for offset in 1...players.count {
            let index = (currentIndex + offset) % players.count
            if !players[index].isEliminated {
                return players[index].id
            }
        }

        return nil
    }
}

enum GameOutcomeRules {
    static func winnerName(players: [PlayerState]) -> String? {
        let alivePlayers = players.filter { !$0.isEliminated }
        return alivePlayers.count == 1 ? alivePlayers.first?.name : nil
    }

    static func winnerID(players: [PlayerState]) -> PlayerID? {
        let alivePlayers = players.filter { !$0.isEliminated }
        return alivePlayers.count == 1 ? alivePlayers.first?.id : nil
    }
}
