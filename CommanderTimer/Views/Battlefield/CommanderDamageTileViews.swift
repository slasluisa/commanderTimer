import SwiftUI

// MARK: - CommanderDamageTile

struct CommanderDamageTile: View {
    @EnvironmentObject private var store: GameStore

    let targetPlayerID: PlayerID
    let sourcePlayer: PlayerState
    let requestingEdge: TableEdge

    private var hasPartner: Bool {
        !sourcePlayer.partnerCommanderName.isEmpty
    }

    private func currentAmount(slot: CommanderSlot) -> Int {
        guard let target = store.state.players.first(where: { $0.id == targetPlayerID }) else { return 0 }
        return target.incomingCommanderDamage.first(where: {
            $0.sourcePlayerID == sourcePlayer.id && $0.slot == slot
        })?.amount ?? 0
    }

    private func adjust(slot: CommanderSlot, delta: Int) {
        let current = currentAmount(slot: slot)
        let newValue = max(0, current + delta)
        store.setCommanderDamage(targetID: targetPlayerID, sourceID: sourcePlayer.id, slot: slot, amount: newValue)
    }

    var body: some View {
        VStack(spacing: 8) {
            Spacer()

            Text("FROM \(sourcePlayer.name.uppercased())")
                .font(.system(size: 10, weight: .black))
                .tracking(1.5)
                .foregroundStyle(Arcane.lavender.opacity(0.7))

            if hasPartner {
                commanderRow(
                    label: sourcePlayer.primaryCommanderName.isEmpty ? "Primary" : sourcePlayer.primaryCommanderName,
                    slot: .primary
                )
                commanderRow(
                    label: sourcePlayer.partnerCommanderName,
                    slot: .partner
                )
            } else {
                damageCounter(slot: .primary, fontSize: 54)
            }

            Spacer()
        }
        .rotationEffect(.degrees(requestingEdge.rotation))
    }

    @ViewBuilder
    private func commanderRow(label: String, slot: CommanderSlot) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Arcane.lavender.opacity(0.5))
                .lineLimit(1)
            damageCounter(slot: slot, fontSize: 36)
        }
    }

    @ViewBuilder
    private func damageCounter(slot: CommanderSlot, fontSize: CGFloat) -> some View {
        let amount = currentAmount(slot: slot)
        HStack(spacing: 14) {
            LifeAdjustButton(
                symbol: "minus",
                accessibilityLabel: "Decrease commander damage from \(sourcePlayer.name)",
                accessibilityHint: "Reduces commander damage by 1"
            ) {
                adjust(slot: slot, delta: -1)
            } onLongPress: {
                adjust(slot: slot, delta: -5)
            }

            Text("\(amount)")
                .font(Font.georgia(fontSize, bold: true))
                .minimumScaleFactor(0.3)
                .lineLimit(1)
                .monospacedDigit()
                .foregroundStyle(
                    amount >= store.state.settings.commanderDamageThreshold
                        ? Arcane.bloodRose
                        : amount > 0 ? Arcane.cream : Arcane.lavender.opacity(0.5)
                )
                .shadow(
                    color: amount >= store.state.settings.commanderDamageThreshold
                        ? Arcane.bloodRose.opacity(0.5)
                        : Arcane.violet.opacity(0.3), radius: 12
                )
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.25), value: amount)
                .frame(minWidth: 48)

            LifeAdjustButton(
                symbol: "plus",
                accessibilityLabel: "Increase commander damage from \(sourcePlayer.name)",
                accessibilityHint: "Increases commander damage by 1"
            ) {
                adjust(slot: slot, delta: 1)
            } onLongPress: {
                adjust(slot: slot, delta: 5)
            }
        }
    }
}

// MARK: - CommanderDamageSummaryTile

struct CommanderDamageSummaryTile: View {
    @EnvironmentObject private var store: GameStore

    let player: PlayerState
    let requestingEdge: TableEdge
    let onDismiss: () -> Void

    private var opponents: [PlayerState] {
        store.state.players.filter { $0.id != player.id }
    }

    private func totalDamage(from sourceID: PlayerID) -> Int {
        player.incomingCommanderDamage
            .filter { $0.sourcePlayerID == sourceID }
            .reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        VStack(spacing: 8) {
            Spacer()

            Text("COMMANDER DAMAGE")
                .font(.system(size: 10, weight: .black))
                .tracking(2)
                .foregroundStyle(Arcane.lavender.opacity(0.7))

            Text("Tap +/\u{2212} on each opponent\u{2019}s tile to track damage they dealt to you")
                .font(.palatino(11, italic: true))
                .foregroundStyle(Arcane.lavender.opacity(0.45))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 12)

            HStack(spacing: 12) {
                ForEach(opponents) { opponent in
                    let total = totalDamage(from: opponent.id)
                    VStack(spacing: 2) {
                        Text(opponent.name)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Arcane.lavender.opacity(0.5))
                            .lineLimit(1)
                        Text("\(total)")
                            .font(Font.georgia(16, bold: true))
                            .monospacedDigit()
                            .foregroundStyle(
                                total >= store.state.settings.commanderDamageThreshold
                                    ? Arcane.bloodRose
                                    : total > 0 ? Arcane.cream : Arcane.lavender.opacity(0.4)
                            )
                    }
                }
            }

            Button(action: onDismiss) {
                Text("DONE")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Arcane.lavender)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(
                        Arcane.violet.opacity(0.25),
                        in: Capsule()
                    )
                    .overlay(Capsule().stroke(Arcane.violet.opacity(0.4), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
            .accessibilityLabel("Done tracking commander damage")
            .accessibilityIdentifier("commander-damage-done-button")

            Spacer()
        }
        .rotationEffect(.degrees(requestingEdge.rotation))
    }
}
