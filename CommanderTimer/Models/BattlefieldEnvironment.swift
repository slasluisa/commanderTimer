import SwiftUI
import Combine

// MARK: - BattlefieldTension

enum BattlefieldTension {
    /// Computes battlefield tension (0.0–1.0) from current game state.
    static func compute(
        lives: [Int],
        turnNumber: Int,
        aliveCount: Int,
        totalCount: Int
    ) -> Float {
        guard !lives.isEmpty else { return 0 }

        let lowestLife = lives.min() ?? 40
        let lifePressure: Float
        switch lowestLife {
        case ...5:
            lifePressure = 0.8
        case ...10:
            lifePressure = 0.62
        case ...15:
            lifePressure = 0.48
        case ...20:
            lifePressure = 0.34
        case ...30:
            lifePressure = 0.18
        default:
            lifePressure = 0
        }

        let turnPressure: Float
        switch turnNumber {
        case 0...4:
            turnPressure = 0
        case 5...8:
            turnPressure = 0.08
        case 9...12:
            turnPressure = 0.16
        default:
            turnPressure = 0.24
        }

        // Elimination pressure: huge jump when players start dying
        let eliminatedCount = totalCount - aliveCount
        let eliminationPressure: Float
        if totalCount <= 2 {
            eliminationPressure = 0
        } else {
            eliminationPressure = Float(eliminatedCount) / Float(totalCount - 1) * 0.5
        }

        // Final showdown bonus: 2 players left, both below 15
        let showdownBonus: Float
        if aliveCount == 2 && totalCount > 2 && lowestLife < 15 {
            showdownBonus = 0.2
        } else {
            showdownBonus = 0
        }

        let raw = lifePressure * 0.4 + turnPressure + eliminationPressure + showdownBonus
        return min(1.0, max(0.0, raw))
    }
}

// MARK: - LifeGravity

enum LifeGravity {
    /// Computes gravity for a single player (-1.0 to 1.0).
    /// Positive = composed/inward. Negative = unstable/leaking outward.
    static func compute(playerLife: Int, startingLife: Int) -> Float {
        guard startingLife > 0 else { return 0 }
        let ratio = Float(playerLife) / Float(startingLife)

        switch ratio {
        case ..<0.2:
            return -0.9
        case ..<0.35:
            return -0.65
        case ..<0.55:
            return -0.4
        case ..<0.85:
            return -0.15
        case ..<1.1:
            return 0.05
        case ..<1.4:
            return 0.22
        default:
            return 0.35
        }
    }
}

// MARK: - DamageRipple

struct DamageRippleEvent: Identifiable {
    let id = UUID()
    let originSeat: Int
    let damage: Int
    let timestamp: Date
}

enum DamageRipple {
    static let damageThreshold = 5

    /// Returns ripple strength (0.0–1.0) for a tile at given distance from damage source.
    static func attenuate(damage: Int, distance: Int) -> Float {
        guard damage >= damageThreshold else { return 0 }
        let baseMagnitude = min(1.0, Float(damage) / 20.0)
        let distanceFalloff: Float = distance <= 1 ? 1.0 : 0.4
        return baseMagnitude * distanceFalloff
    }
}

// MARK: - BattlefieldEnvironment

@MainActor
final class BattlefieldEnvironment: ObservableObject {
    @Published var tension: Float = 0
    @Published var ripples: [DamageRippleEvent] = []

    func update(players: [PlayerState], turnNumber: Int) {
        let alivePlayers = players.filter { !$0.isEliminated }
        tension = BattlefieldTension.compute(
            lives: alivePlayers.map(\.life),
            turnNumber: turnNumber,
            aliveCount: alivePlayers.count,
            totalCount: players.count
        )
    }

    func emitRipple(fromSeat seat: Int, damage: Int) {
        guard damage >= DamageRipple.damageThreshold else { return }
        let event = DamageRippleEvent(originSeat: seat, damage: damage, timestamp: Date())
        ripples.append(event)

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.8))
            ripples.removeAll { $0.id == event.id }
        }
    }

    func gravity(for playerLife: Int, startingLife: Int) -> Float {
        LifeGravity.compute(playerLife: playerLife, startingLife: startingLife)
    }
}
