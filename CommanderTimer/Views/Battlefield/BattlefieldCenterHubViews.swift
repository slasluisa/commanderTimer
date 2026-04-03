import SwiftUI

// MARK: - CenterHub

struct CenterHub: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var breathing = false
    @State private var didLongPress = false
    let onOpenMenu: () -> Void
    let onNewGame: () -> Void

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    var body: some View {
        VStack(spacing: 12) {
            if store.state.isGameStarted {
                Text("Turn \(store.state.turnNumber)")
                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                    .foregroundStyle(Arcane.lavender)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Arcane.obsidian.opacity(0.9), in: Capsule())
                    .overlay(Capsule().stroke(Arcane.violet.opacity(0.3), lineWidth: 1))
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel("Turn \(store.state.turnNumber)")
                    .accessibilityIdentifier("turn-counter")
            }

            ZStack {
                Circle()
                    .fill(Arcane.violet.opacity(breathing ? 0.12 : 0.06))
                    .frame(width: 56, height: 56)
                    .blur(radius: 4)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Arcane.amethyst, Arcane.void],
                            center: UnitPoint(x: 0.35, y: 0.35),
                            startRadius: 0,
                            endRadius: 22
                        )
                    )
                    .frame(width: 44, height: 44)
                    .overlay(
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [Arcane.relicGold.opacity(0.5), Arcane.relicGold.opacity(0.15)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    )
                    .shadow(color: Arcane.violet.opacity(0.3), radius: 10)

                Image(systemName: "sparkle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Arcane.relicGold.opacity(0.8))
                    .shadow(color: Arcane.relicGold.opacity(0.4), radius: 4)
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

            if store.canUndo {
                Button {
                    store.undo()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 10, weight: .bold))
                        Text("Undo")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(Arcane.lavender)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Arcane.obsidian.opacity(0.9), in: Capsule())
                    .overlay(Capsule().stroke(Arcane.violet.opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityLabel("Undo last action")
                .accessibilityHint("Restores the previous game action.")
                .accessibilityIdentifier("undo-button")
                .transition(.scale.combined(with: .opacity))
            }
        }
        .onAppear {
            if reduceMotion {
                breathing = true
            } else {
                withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                    breathing = true
                }
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: store.canUndo)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: store.state.isGameStarted)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: store.state.turnNumber)
    }
}

struct WelcomeOverlay: View {
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Welcome to Commander Timer")
                .font(.georgia(24, bold: true))
                .foregroundStyle(Arcane.cream)

            Text("Everything important is reachable from the battlefield now.")
                .font(.georgia(14))
                .foregroundStyle(Arcane.mist)

            WelcomeTipRow(
                icon: "play.circle.fill",
                title: "Turn Flow",
                detail: "The center hub lets you start the game or pass the turn in one tap."
            )

            WelcomeTipRow(
                icon: "pause.circle.fill",
                title: "Clocks",
                detail: "Pause or resume the chess clock from the center hub without opening the menu."
            )

            WelcomeTipRow(
                icon: "slider.horizontal.3",
                title: UXCopy.commandCenterTitle,
                detail: "Open the command center for logs, tools, cards, modes, history, and settings."
            )

            WelcomeTipRow(
                icon: "sparkles.rectangle.stack",
                title: "Modes",
                detail: "Planechase, Archenemy, and Bounty live under the Modes tab when you are ready."
            )

            Button("Let’s Play") {
                onDismiss()
            }
            .buttonStyle(ArcaneButtonStyle())
        }
        .padding(20)
        .background(Arcane.obsidian.opacity(0.96), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Arcane.relicGold.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: Arcane.void.opacity(0.35), radius: 24, y: 12)
    }
}

struct WelcomeTipRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Arcane.relicGold)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Arcane.cream)
                Text(detail)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Arcane.mist)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
