import SwiftUI

enum MilestoneType {
    case golden    // crossed above 40
    case danger    // crossed below 10
    case critical  // exactly 1 life
}

struct MilestoneOverlayView: View {
    let milestone: MilestoneType
    let edge: TableEdge
    @State private var appear = false

    var body: some View {
        ZStack {
            switch milestone {
            case .golden:
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.relicGold.opacity(appear ? 0.12 : 0))
                    .allowsHitTesting(false)
            case .danger:
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.bloodRose.opacity(appear ? 0.15 : 0))
                    .allowsHitTesting(false)
            case .critical:
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Arcane.bloodRose)
                    .shadow(color: Arcane.bloodRose.opacity(0.6), radius: 16)
                    .scaleEffect(appear ? 1.0 : 1.3)
                    .opacity(appear ? 0.7 : 0)
                    .rotationEffect(.degrees(edge.rotation))
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.3)) {
                appear = true
            }
        }
    }
}

// MARK: - BattlefieldTileNormalModeOverlays

struct BattlefieldTileNormalModeOverlays: View {
    let showDelta: Bool
    let lifeDelta: Int
    let edge: TableEdge
    let hasMonarch: Bool
    let hasInitiative: Bool
    let counters: [CounterValue]
    let lifeFlash: Bool
    let isClockCritical: Bool
    let isClockLow: Bool
    let clockPulse: Bool
    let isRouletteHighlighted: Bool
    let isRouletteWinner: Bool
    let milestone: MilestoneType?

    @ViewBuilder
    var body: some View {
        if showDelta {
            Text(lifeDelta > 0 ? "+\(lifeDelta)" : "\(lifeDelta)")
                .font(.system(size: 14, weight: .black).monospacedDigit())
                .foregroundStyle(lifeDelta > 0 ? Arcane.etherBlue : Arcane.bloodRose)
                .shadow(color: (lifeDelta > 0 ? Arcane.etherBlue : Arcane.bloodRose).opacity(0.5), radius: 8)
                .transition(
                    .asymmetric(
                        insertion: .scale(scale: 0.5).combined(with: .opacity),
                        removal: .opacity
                    )
                )
                .rotationEffect(.degrees(edge.rotation))
        }

        if hasMonarch || hasInitiative || !counters.isEmpty {
            HStack(spacing: 6) {
                if hasMonarch {
                    TokenBadge(icon: "crown.fill", label: "Monarch", tint: Arcane.relicGold)
                }
                if hasInitiative {
                    TokenBadge(icon: "shield.lefthalf.filled", label: "Initiative", tint: Arcane.etherBlue)
                }
                ForEach(counters) { counter in
                    SmallCounterBadge(counter: counter)
                }
                Spacer()
            }
            .padding(14)
            .rotationEffect(.degrees(edge.rotation))
        }

        if lifeFlash {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    lifeDelta > 0
                        ? Arcane.etherBlue.opacity(0.08)
                        : Arcane.bloodRose.opacity(0.1)
                )
                .allowsHitTesting(false)
        }

        if isClockCritical {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Arcane.bloodRose.opacity(clockPulse ? 0.12 : 0.04))
                .allowsHitTesting(false)
        } else if isClockLow {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Arcane.relicGold.opacity(0.06))
                .allowsHitTesting(false)
        }

        if isRouletteHighlighted {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    isRouletteWinner
                        ? Arcane.relicGold.opacity(0.15)
                        : Arcane.violet.opacity(0.1)
                )
                .allowsHitTesting(false)

            if isRouletteWinner {
                VStack(spacing: 4) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(Arcane.relicGold)
                        .shadow(color: Arcane.relicGold.opacity(0.6), radius: 12)
                }
                .rotationEffect(.degrees(edge.rotation))
                .transition(.scale.combined(with: .opacity))
            }
        }

        if let milestone {
            MilestoneOverlayView(milestone: milestone, edge: edge)
        }
    }
}
