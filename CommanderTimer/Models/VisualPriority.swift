import SwiftUI

enum LifeRaceBadgeTone {
    case ahead
    case behind
    case neutral
}

struct LifeRaceStatus: Equatable {
    let rank: Int
    let aliveCount: Int
    let isLeader: Bool
    let sharesLead: Bool
    let isTrailing: Bool
    let sharesLast: Bool
    let leadMargin: Int
    let gapToLeader: Int
    let gapToNextAbove: Int
    let gapToNextBelow: Int
    let aheadIntensity: CGFloat
    let behindIntensity: CGFloat
    let perilIntensity: CGFloat

    static let neutral = LifeRaceStatus(
        rank: 1,
        aliveCount: 1,
        isLeader: true,
        sharesLead: false,
        isTrailing: true,
        sharesLast: false,
        leadMargin: 0,
        gapToLeader: 0,
        gapToNextAbove: 0,
        gapToNextBelow: 0,
        aheadIntensity: 0,
        behindIntensity: 0,
        perilIntensity: 0
    )

    static func resolve(
        for playerID: PlayerID,
        in players: [PlayerState],
        startingLife: Int
    ) -> LifeRaceStatus {
        let alivePlayers = players
            .filter { !$0.isEliminated }
            .sorted {
                if $0.life != $1.life {
                    return $0.life > $1.life
                }
                return $0.seat < $1.seat
            }

        guard let index = alivePlayers.firstIndex(where: { $0.id == playerID }) else {
            return .neutral
        }

        let safeStartingLife = max(startingLife, 1)
        let player = alivePlayers[index]
        let highestLife = alivePlayers.first?.life ?? player.life
        let lowestLife = alivePlayers.last?.life ?? player.life
        let nextAboveLife = index > 0 ? alivePlayers[index - 1].life : player.life
        let nextBelowLife = index + 1 < alivePlayers.count ? alivePlayers[index + 1].life : player.life
        let secondHighestLife = alivePlayers.count > 1 ? alivePlayers[1].life : player.life
        let secondLowestLife = alivePlayers.count > 1 ? alivePlayers[alivePlayers.count - 2].life : player.life
        let averageLife = CGFloat(alivePlayers.map(\.life).reduce(0, +)) / CGFloat(alivePlayers.count)
        let positionDelta = CGFloat(player.life) - averageLife
        let positionScale = CGFloat(max(8, safeStartingLife / 3))
        let normalizedLeadingPosition = min(1, max(0, positionDelta / positionScale))
        let normalizedTrailingPosition = min(1, max(0, -positionDelta / positionScale))
        let isLeader = player.life == highestLife
        let isTrailing = player.life == lowestLife
        let sharesLead = alivePlayers.filter { $0.life == highestLife }.count > 1
        let sharesLast = alivePlayers.filter { $0.life == lowestLife }.count > 1
        let leadMargin = isLeader ? max(0, player.life - secondHighestLife) : 0
        let gapToLeader = max(0, highestLife - player.life)
        let gapToNextAbove = index > 0 ? max(0, nextAboveLife - player.life) : 0
        let gapToNextBelow = index + 1 < alivePlayers.count ? max(0, player.life - nextBelowLife) : 0
        let normalizedLead = min(1, CGFloat(leadMargin) / CGFloat(max(4, safeStartingLife / 5)))
        let normalizedDeficit = min(1, CGFloat(gapToLeader) / CGFloat(max(8, safeStartingLife / 2)))
        let lowLifePressure = min(
            1,
            max(0, CGFloat((safeStartingLife / 2) - player.life)) / CGFloat(max(1, safeStartingLife / 2))
        )
        let trailingIsolation = isTrailing
            ? min(1, CGFloat(max(0, secondLowestLife - player.life)) / CGFloat(max(4, safeStartingLife / 6)))
            : 0

        let aheadIntensity = min(
            1,
            normalizedLeadingPosition * 0.45 + normalizedLead * 0.85 + (isLeader ? 0.12 : 0)
        )
        let behindIntensity = min(
            1,
            normalizedTrailingPosition * 0.35
                + normalizedDeficit * 0.4
                + trailingIsolation * 0.65
                + lowLifePressure * 0.55
                + (isTrailing && alivePlayers.count > 1 ? 0.14 : 0)
        )
        let perilIntensity = min(
            1,
            max(lowLifePressure, trailingIsolation * 0.85 + normalizedDeficit * 0.5)
        )

        return LifeRaceStatus(
            rank: index + 1,
            aliveCount: alivePlayers.count,
            isLeader: isLeader,
            sharesLead: sharesLead,
            isTrailing: isTrailing,
            sharesLast: sharesLast,
            leadMargin: leadMargin,
            gapToLeader: gapToLeader,
            gapToNextAbove: gapToNextAbove,
            gapToNextBelow: gapToNextBelow,
            aheadIntensity: aheadIntensity,
            behindIntensity: behindIntensity,
            perilIntensity: perilIntensity
        )
    }

    var badgeText: String? {
        guard aliveCount > 1 else { return nil }

        if isLeader {
            if sharesLead {
                return "TIED LEAD"
            }
            if leadMargin >= 2 {
                return "AHEAD +\(leadMargin)"
            }
            return "LEADING"
        }

        if isTrailing && !sharesLast && (perilIntensity >= 0.45 || gapToLeader >= 4) {
            return gapToNextAbove >= 3 ? "EXPOSED" : "LAST"
        }

        if rank == 2 && gapToLeader <= 3 && aheadIntensity >= 0.18 {
            return "CHASE"
        }

        return nil
    }

    var badgeTone: LifeRaceBadgeTone {
        if isLeader {
            return .ahead
        }
        if isTrailing && !sharesLast && (perilIntensity >= 0.45 || gapToLeader >= 4) {
            return .behind
        }
        return .neutral
    }
}

enum VisualPriority: Int, Comparable, Equatable {
    case ambient  = 1
    case active   = 2
    case alert    = 3
    case urgent   = 4
    case critical = 5

    static func < (lhs: VisualPriority, rhs: VisualPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Maps tier to Metal shader intensity uniform (0.0–1.0).
    var shaderIntensity: Float {
        switch self {
        case .ambient:  return 0.22
        case .active:   return 0.5
        case .alert:    return 0.7
        case .urgent:   return 0.88
        case .critical: return 1.0
        }
    }

    /// Saturation multiplier for accent colors. Ambient tiles are desaturated
    /// so active/alert elements pop against a muted backdrop.
    var saturationFactor: CGFloat {
        switch self {
        case .ambient:  return 0.7
        case .active:   return 1.0
        case .alert:    return 1.05
        case .urgent:   return 1.15
        case .critical: return 1.2
        }
    }

    /// Resolves the highest-priority visual tier from current tile state.
    static func resolve(
        isEliminated: Bool,
        isGameWinner: Bool,
        isClockCritical: Bool,
        isClockLow: Bool,
        activeMilestone: MilestoneType?,
        isRouletteWinner: Bool,
        isActive: Bool,
        hasPriority: Bool,
        isRouletteHighlighted: Bool
    ) -> VisualPriority {
        // Tier 5: Critical
        if isEliminated || isGameWinner {
            return .critical
        }

        // Tier 4: Urgent
        if isClockCritical {
            return .urgent
        }

        // Tier 3: Alert
        if isClockLow || activeMilestone != nil || isRouletteWinner {
            return .alert
        }

        // Tier 2: Active
        if isActive || hasPriority || isRouletteHighlighted {
            return .active
        }

        // Tier 1: Ambient
        return .ambient
    }
}
