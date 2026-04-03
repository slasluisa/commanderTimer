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
                .overlay(
                    RadialGradient(
                        colors: [Arcane.violet.opacity(breathing ? 0.14 : 0.08), .clear],
                        center: UnitPoint(x: 0.5, y: 0.42),
                        startRadius: 4,
                        endRadius: 92
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Arcane.relicGold.opacity(0.24), Arcane.relicGold.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .inset(by: 1.5)
                .stroke(Arcane.violet.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: Arcane.void.opacity(0.45), radius: 24, y: 12)
        .shadow(color: Arcane.violet.opacity(0.14), radius: 14)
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
                .fill(
                    LinearGradient(
                        colors: [Arcane.void.opacity(0.95), Arcane.obsidian.opacity(0.92)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: cradleWidth, height: 86)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Arcane.relicGold.opacity(0.1), lineWidth: 1)
                )

            HStack(spacing: 0) {
                Capsule()
                    .fill(Arcane.relicGold.opacity(0.1))
                    .frame(width: 18, height: 2)
                Spacer()
                Capsule()
                    .fill(Arcane.relicGold.opacity(0.1))
                    .frame(width: 18, height: 2)
            }
            .frame(width: cradleWidth + 16)

            ZStack {
                Circle()
                    .fill(Arcane.violet.opacity(breathing ? 0.16 : 0.08))
                    .frame(width: 74, height: 74)
                    .blur(radius: 6)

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
                            .stroke(
                                LinearGradient(
                                    colors: [Arcane.relicGold.opacity(0.58), Arcane.relicGold.opacity(0.18)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.8
                            )
                    )
                    .overlay(
                        Circle()
                            .inset(by: 5)
                            .stroke(Arcane.violet.opacity(0.18), lineWidth: 1)
                    )
                    .shadow(color: Arcane.violet.opacity(0.28), radius: 12)

                Image(systemName: "pentagon.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Arcane.relicGold.opacity(0.86))
                    .shadow(color: Arcane.relicGold.opacity(0.3), radius: 4)
                    .rotationEffect(.degrees(breathing ? 0.5 : -0.5))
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
