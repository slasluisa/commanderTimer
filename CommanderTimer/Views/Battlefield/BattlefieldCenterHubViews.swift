import SwiftUI

// MARK: - CenterHub

struct CenterHub: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var didLongPress = false
    let onOpenMenu: () -> Void
    let onNewGame: () -> Void

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    private let plateWidth: CGFloat = 126
    private let footerWidth: CGFloat = 138
    private let cradleWidth: CGFloat = 104

    var body: some View {
        VStack(spacing: 0) {
            topPlate
                .padding(.bottom, 6)

            Capsule()
                .fill(Arcane.relicGold.opacity(0.08))
                .frame(width: 52, height: 1)

            menuCradle
                .padding(.vertical, 7)

            Capsule()
                .fill(Arcane.relicGold.opacity(0.08))
                .frame(width: 52, height: 1)

            footerPlate
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Arcane.obsidian.opacity(0.97), Arcane.void.opacity(0.99)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Arcane.relicGold.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: Arcane.void.opacity(0.45), radius: 24, y: 12)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: store.canUndo)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: store.state.isGameStarted)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: store.state.turnNumber)
    }

    private var topPlate: some View {
        Group {
            if store.state.isGameStarted {
                VStack(spacing: 2) {
                    Text("TURN")
                        .font(.chrome(8, weight: .black))
                        .tracking(1.8)
                        .foregroundStyle(Arcane.relicGold.opacity(0.82))
                    Text("\(store.state.turnNumber)")
                        .font(.displaySerif(24, bold: true))
                        .monospacedDigit()
                        .foregroundStyle(Arcane.cream)
                }
                .frame(width: plateWidth)
                .padding(.vertical, 8)
                .background(insetFill(opacity: 0.96))
                .overlay(insetStroke)
                .accessibilityLabel("Turn \(store.state.turnNumber)")
                .accessibilityIdentifier("turn-counter")
                .transition(.move(edge: .top).combined(with: .opacity))
            } else {
                Text(UXCopy.commandCenterTitle.uppercased())
                    .font(.chrome(9, weight: .black))
                    .tracking(1.6)
                    .foregroundStyle(Arcane.relicGold.opacity(0.72))
                    .frame(width: plateWidth)
                    .padding(.vertical, 10)
                    .background(insetFill(opacity: 0.85))
                    .overlay(insetStroke)
            }
        }
    }

    private var menuCradle: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Arcane.void.opacity(0.95))
                .frame(width: cradleWidth, height: 86)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Arcane.amethyst, Arcane.void],
                            center: UnitPoint(x: 0.35, y: 0.35),
                            startRadius: 0,
                            endRadius: 28
                        )
                    )
                    .frame(width: 58, height: 58)
                    .overlay(
                        Circle()
                            .stroke(Arcane.relicGold.opacity(0.38), lineWidth: 1.5)
                    )

                Image(systemName: "pentagon.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Arcane.relicGold.opacity(0.86))
            }
            .contentShape(Circle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(UXCopy.commandCenterTitle)
            .accessibilityHint("Tap to open menu. Long press to start a new game.")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("command-center-button")
            .onTapGesture {
                if !didLongPress {
                    onOpenMenu()
                }
                didLongPress = false
            }
            .onLongPressGesture(minimumDuration: 0.5) {
                didLongPress = true
                onNewGame()
            }
        }
    }

    private var footerPlate: some View {
        Group {
            if store.canUndo {
                Button {
                    store.undo()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 11, weight: .bold))
                        Text("Undo")
                            .font(.chrome(10, weight: .black))
                            .tracking(0.8)
                    }
                    .foregroundStyle(Arcane.lavender)
                    .frame(width: footerWidth, height: 36)
                    .background(insetFill(opacity: 0.96))
                    .overlay(insetStroke)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Undo last action")
                .accessibilityHint("Restores the previous game action.")
                .accessibilityIdentifier("undo-button")
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .bold))
                    Text("Hold for New Game")
                        .font(.chrome(8, weight: .bold))
                        .tracking(1)
                }
                .foregroundStyle(Arcane.faded.opacity(0.85))
                .frame(width: footerWidth, height: 36)
                .background(insetFill(opacity: 0.78))
                .overlay(insetStroke.opacity(0.7))
            }
        }
        .padding(.top, 6)
    }

    private func insetFill(opacity: Double) -> some ShapeStyle {
        LinearGradient(
            colors: [Arcane.dusk.opacity(opacity), Arcane.obsidian.opacity(opacity)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var insetStroke: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(
                LinearGradient(
                    colors: [Arcane.relicGold.opacity(0.18), Arcane.violet.opacity(0.12)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1
            )
    }
}

struct WelcomeOverlay: View {
    let onDismiss: () -> Void
    @State private var step = 0

    private let steps: [(icon: String, title: String, detail: String)] = [
        ("hand.tap.fill", "Life Totals", "Tap the left half of a tile to lose life, the right half to gain. Long-press for ±10."),
        ("arrow.right.circle.fill", "Turns & Priority", "The active player can pass their turn. Any other player can take priority to interrupt."),
        ("pentagon.fill", "Command Center", "Tap the center pentagon to open the menu. Long-press it to start a new game.")
    ]

    var body: some View {
        VStack(spacing: 20) {
            // Step indicator
            HStack(spacing: 6) {
                ForEach(0..<steps.count, id: \.self) { i in
                    Capsule()
                        .fill(i == step ? Arcane.relicGold : Arcane.faded)
                        .frame(width: i == step ? 24 : 8, height: 4)
                        .animation(.easeOut(duration: 0.2), value: step)
                }
            }

            // Current tip
            let current = steps[step]
            VStack(spacing: 14) {
                Image(systemName: current.icon)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Arcane.relicGold)

                Text(current.title)
                    .font(.georgia(20, bold: true))
                    .foregroundStyle(Arcane.cream)

                Text(current.detail)
                    .font(.georgia(14))
                    .foregroundStyle(Arcane.mist)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .id(step)
            .transition(.opacity)
            .animation(.easeOut(duration: 0.25), value: step)

            // Navigation
            HStack(spacing: 12) {
                if step > 0 {
                    Button("Back") {
                        step -= 1
                    }
                    .buttonStyle(GhostButtonStyle())
                }

                Button(step < steps.count - 1 ? "Next" : "Let’s Play") {
                    if step < steps.count - 1 {
                        step += 1
                    } else {
                        onDismiss()
                    }
                }
                .buttonStyle(ArcaneButtonStyle())
            }
        }
        .padding(24)
        .frame(maxWidth: 360)
        .background(Arcane.obsidian.opacity(0.96), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Arcane.relicGold.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: Arcane.void.opacity(0.35), radius: 24, y: 12)
    }
}
