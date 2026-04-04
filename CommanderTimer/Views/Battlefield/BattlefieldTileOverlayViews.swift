import SwiftUI

enum MilestoneType {
    case surge
    case exposed
    case critical  // exactly 1 life
}

struct MilestoneOverlayView: View {
    let milestone: MilestoneType
    let edge: TableEdge

    var body: some View {
        ZStack {
            switch milestone {
            case .surge:
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [
                                    Arcane.relicGold.opacity(0.14),
                                    Arcane.violet.opacity(0.06),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 8,
                                endRadius: 220
                            )
                        )

                    VStack {
                        Spacer(minLength: 0)
                        Capsule()
                            .fill(Arcane.relicGold.opacity(0.22))
                            .frame(width: 180, height: 6)
                            .blur(radius: 3)
                            .offset(y: 42)
                    }

                    HStack(spacing: 180) {
                        Capsule()
                            .fill(Arcane.relicGold.opacity(0.16))
                            .frame(width: 38, height: 4)
                            .rotationEffect(.degrees(28))
                        Capsule()
                            .fill(Arcane.relicGold.opacity(0.16))
                            .frame(width: 38, height: 4)
                            .rotationEffect(.degrees(-28))
                    }
                    .offset(y: -18)
                }
                .allowsHitTesting(false)
                .transition(.opacity.combined(with: .scale(scale: 1.03)))
            case .exposed:
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [
                                    Arcane.bloodRose.opacity(0.1),
                                    Arcane.void.opacity(0.18),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 220
                            )
                        )

                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Arcane.void.opacity(0.18),
                                    .clear,
                                    Arcane.void.opacity(0.18)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    HStack {
                        Capsule()
                            .fill(Arcane.bloodRose.opacity(0.16))
                            .frame(width: 46, height: 5)
                            .rotationEffect(.degrees(-34))
                        Spacer()
                        Capsule()
                            .fill(Arcane.bloodRose.opacity(0.16))
                            .frame(width: 46, height: 5)
                            .rotationEffect(.degrees(34))
                    }
                    .padding(.horizontal, 28)
                    .offset(y: 16)
                }
                .allowsHitTesting(false)
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
            case .critical:
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Arcane.bloodRose)
                    .shadow(color: Arcane.bloodRose.opacity(0.8), radius: 20)
                    .rotationEffect(.degrees(edge.rotation))
                    .transition(.scale(scale: 1.3).combined(with: .opacity))
            }
        }
    }
}

struct TurnTransferOverlay: View {
    let edge: TableEdge
    let progress: CGFloat
    let opacity: CGFloat
    let color: Color
    let incoming: Bool

    var body: some View {
        GeometryReader { geo in
            let bandHeight = geo.size.height * (incoming ? 0.34 : 0.26)
            let travel = geo.size.height * (incoming ? 0.54 : 0.36)
            let y = incoming
                ? (-bandHeight * 0.7) + travel * progress
                : (geo.size.height * 0.24) - travel * progress

            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0),
                                .init(color: color.opacity(0.06), location: 0.22),
                                .init(color: color.opacity(incoming ? 0.3 : 0.18), location: 0.5),
                                .init(color: color.opacity(0.06), location: 0.78),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: geo.size.width * 0.94, height: bandHeight)
                    .blur(radius: incoming ? 18 : 12)
                    .offset(y: y)

                Capsule()
                    .fill(color.opacity(incoming ? 0.65 : 0.4))
                    .frame(width: geo.size.width * (incoming ? 0.42 : 0.3), height: incoming ? 4 : 3)
                    .blur(radius: incoming ? 2 : 1)
                    .offset(y: y)

                Circle()
                    .fill(color.opacity(incoming ? 0.34 : 0.2))
                    .frame(width: geo.size.width * 0.26, height: geo.size.width * 0.26)
                    .blur(radius: incoming ? 20 : 14)
                    .offset(y: incoming ? y + bandHeight * 0.18 : y - bandHeight * 0.1)
            }
            .rotationEffect(.degrees(edge.rotation))
            .blendMode(.screen)
            .opacity(opacity)
        }
        .allowsHitTesting(false)
    }
}

struct PriorityInterruptOverlay: View {
    let edge: TableEdge
    let progress: CGFloat
    let opacity: CGFloat
    let color: Color
    let claiming: Bool

    var body: some View {
        GeometryReader { geo in
            let beamHeight = geo.size.height * 0.16
            let beamTravel = geo.size.height * 0.26
            let y = claiming
                ? (geo.size.height * 0.22) - beamTravel * progress
                : (-beamHeight * 0.8) + beamTravel * progress

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0),
                                .init(color: color.opacity(claiming ? 0.12 : 0.16), location: 0.28),
                                .init(color: color.opacity(claiming ? 0.36 : 0.5), location: 0.5),
                                .init(color: color.opacity(claiming ? 0.12 : 0.16), location: 0.72),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: geo.size.width * 0.88, height: beamHeight)
                    .blur(radius: claiming ? 8 : 10)
                    .offset(y: y)

                Capsule()
                    .fill(color.opacity(claiming ? 0.9 : 0.82))
                    .frame(width: geo.size.width * (claiming ? 0.26 : 0.56), height: claiming ? 3 : 4)
                    .blur(radius: 1.2)
                    .offset(y: y)

                Circle()
                    .fill(color.opacity(claiming ? 0.5 : 0.28))
                    .frame(width: geo.size.width * 0.18, height: geo.size.width * 0.18)
                    .blur(radius: claiming ? 8 : 14)
                    .offset(y: claiming ? y - beamHeight * 0.2 : y + beamHeight * 0.12)
            }
            .rotationEffect(.degrees(edge.rotation))
            .blendMode(.screen)
            .opacity(opacity)
        }
        .allowsHitTesting(false)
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
    let priority: VisualPriority

    @ViewBuilder
    var body: some View {
        if showDelta {
            Text(lifeDelta > 0 ? "+\(lifeDelta)" : "\(lifeDelta)")
                .font(.system(size: 18, weight: .black).monospacedDigit())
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
                    TokenBadge(glyph: .monarch, label: "Monarch", tint: Arcane.relicGold)
                }
                if hasInitiative {
                    TokenBadge(glyph: .initiative, label: "Initiative", tint: Arcane.etherBlue)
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

        if priority < .urgent {
            if isClockCritical {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.bloodRose.opacity(clockPulse ? 0.12 : 0.04))
                    .allowsHitTesting(false)
            } else if isClockLow {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.relicGold.opacity(0.06))
                    .allowsHitTesting(false)
            }
        }

        if priority < .alert {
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
                        ArcaneGlyph(
                            kind: .victory,
                            primary: Arcane.relicGold,
                            secondary: Arcane.cream,
                            lineWidth: 2,
                            ornamentOpacity: 0.14
                        )
                        .frame(width: 42, height: 42)
                        .shadow(color: Arcane.relicGold.opacity(0.6), radius: 12)
                    }
                    .rotationEffect(.degrees(edge.rotation))
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }

        if let milestone {
            MilestoneOverlayView(milestone: milestone, edge: edge)
        }
    }
}
