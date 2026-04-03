import Foundation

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
        case .ambient:  return 0.15
        case .active:   return 0.4
        case .alert:    return 0.6
        case .urgent:   return 0.8
        case .critical: return 1.0
        }
    }

    /// Saturation multiplier for accent colors. Ambient tiles are desaturated
    /// so active/alert elements pop against a muted backdrop.
    var saturationFactor: CGFloat {
        switch self {
        case .ambient:  return 0.55
        case .active:   return 1.0
        case .alert:    return 1.0
        case .urgent:   return 1.1
        case .critical: return 1.15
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
