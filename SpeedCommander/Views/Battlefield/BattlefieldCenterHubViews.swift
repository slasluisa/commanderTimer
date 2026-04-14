import SwiftUI

// MARK: - CenterHub

struct CenterHub: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var hubBreath: CGFloat = 0
    let onOpenMenu: () -> Void
    let onNewGame: () -> Void

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    private let plateWidth: CGFloat = 152
    private let footerWidth: CGFloat = 160
    private let cradleWidth: CGFloat = 120
    private let cradleHeight: CGFloat = 98
    private let hubShape = RoundedRectangle(cornerRadius: 32, style: .continuous)
    private let insetPlateShape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        VStack(spacing: 0) {
            topPlate
                .padding(.bottom, 8)

            Capsule()
                .fill(Arcane.relicGold.opacity(0.24))
                .frame(width: 84, height: 1.5)

            menuCradle
                .padding(.vertical, 9)

            Capsule()
                .fill(Arcane.relicGold.opacity(0.24))
                .frame(width: 84, height: 1.5)

            footerPlate
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .background(
            ZStack {
                hubShape
                    .fill(
                        LinearGradient(
                            colors: [Arcane.obsidian.opacity(0.97), Arcane.void.opacity(0.99)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Active game aura — subtle glow when game is running
                if store.state.isGameStarted {
                    hubShape
                        .stroke(
                            Arcane.violet.opacity(0.06 + hubBreath * 0.08),
                            lineWidth: 4
                        )
                        .blur(radius: 8)
                }
            }
        )
        .clipShape(hubShape)
        .overlay(
            hubShape
                .stroke(
                    LinearGradient(
                        colors: [
                            Arcane.relicGold.opacity(0.32),
                            Arcane.violet.opacity(0.18),
                            Arcane.relicGold.opacity(0.2)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Arcane.void.opacity(0.5), radius: 28, y: 14)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                hubBreath = 1
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: store.canUndo)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: store.state.isGameStarted)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: store.state.turnNumber)
    }

    private var topPlate: some View {
        Group {
            if store.state.isGameStarted {
                VStack(spacing: 4) {
                    Text("TURN")
                        .font(.chrome(11, weight: .black))
                        .tracking(2.4)
                        .foregroundStyle(Arcane.relicGold)

                    Text("\(store.state.turnNumber)")
                        .font(.displaySerif(36, bold: true))
                        .monospacedDigit()
                        .foregroundStyle(Arcane.pureWhite)
                        .shadow(color: Arcane.relicGold.opacity(0.15), radius: 8)

                    Capsule()
                        .fill(Arcane.relicGold.opacity(0.3))
                        .frame(width: 48, height: 2)
                }
                .frame(width: plateWidth)
                .padding(.vertical, 10)
                .background(insetFill(opacity: 0.96), in: insetPlateShape)
                .overlay(insetStroke)
                .accessibilityLabel("Turn \(store.state.turnNumber)")
                .accessibilityIdentifier("turn-counter")
                .transition(.move(edge: .top).combined(with: .opacity))
            } else {
                Text(UXCopy.commandCenterTitle.uppercased())
                    .font(.chrome(10, weight: .black))
                    .tracking(1.8)
                    .foregroundStyle(Arcane.relicGold.opacity(0.82))
                    .frame(width: plateWidth)
                    .padding(.vertical, 12)
                    .background(insetFill(opacity: 0.85), in: insetPlateShape)
                    .overlay(insetStroke)
            }
        }
    }

    private var menuCradle: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Arcane.void.opacity(0.95))
                .frame(width: cradleWidth, height: cradleHeight)

            ZStack {
                // Outer breathing aura when game is active
                if store.state.isGameStarted {
                    Circle()
                        .fill(Arcane.violet.opacity(0.04 + hubBreath * 0.06))
                        .frame(width: 82, height: 82)
                        .blur(radius: 6)
                }

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Arcane.amethyst, Arcane.void],
                            center: UnitPoint(x: 0.35, y: 0.35),
                            startRadius: 0,
                            endRadius: 36
                        )
                    )
                    .frame(width: 72, height: 72)
                    .overlay(
                        Circle()
                            .stroke(Arcane.relicGold.opacity(0.58), lineWidth: 1.5)
                    )
                    .overlay(
                        ArcaneNoiseOverlay(seed: "center-hub-orb", tint: Arcane.relicGold, opacity: 0.06, density: 44)
                            .clipShape(Circle())
                    )
                    // Outer ring glow
                    .overlay(
                        Circle()
                            .stroke(Arcane.relicGold.opacity(0.12 + hubBreath * 0.1), lineWidth: 3)
                            .blur(radius: 4)
                    )

                ArcaneGlyph(
                    kind: .commandCenter,
                    primary: Arcane.relicGold.opacity(0.94),
                    secondary: Arcane.lavender.opacity(0.96),
                    lineWidth: 1.9,
                    ornamentOpacity: 0.14
                )
                .frame(width: 34, height: 34)
                .shadow(color: Arcane.relicGold.opacity(0.2), radius: 6)
            }
        }
        .frame(width: cradleWidth, height: cradleHeight)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(UXCopy.commandCenterTitle)
        .accessibilityHint("Tap to open menu. Long press to start a new game.")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("command-center-button")
        .gesture(menuCradleGesture)
    }

    private var menuCradleGesture: some Gesture {
        ExclusiveGesture(
            LongPressGesture(minimumDuration: 0.5),
            TapGesture()
        )
        .onEnded { value in
            switch value {
            case .first(true):
                onNewGame()
            case .second:
                onOpenMenu()
            default:
                break
            }
        }
    }

    private var footerPlate: some View {
        Group {
            if store.canUndo {
                Button {
                    store.undo()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 14, weight: .bold))
                        Text("UNDO")
                            .font(.chrome(13, weight: .black))
                            .tracking(1.2)
                    }
                    .foregroundStyle(Arcane.lavender)
                    .frame(width: footerWidth, height: 44)
                    .background(insetFill(opacity: 0.96), in: insetPlateShape)
                    .background(Arcane.violet.opacity(0.08), in: insetPlateShape)
                    .overlay(insetStroke)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Undo last action")
                .accessibilityHint("Restores the previous game action.")
                .accessibilityIdentifier("undo-button")
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 12, weight: .bold))
                    Text("HOLD · NEW GAME")
                        .font(.chrome(10, weight: .black))
                        .tracking(1.2)
                }
                .foregroundStyle(Arcane.mist)
                .frame(width: footerWidth, height: 44)
                .background(insetFill(opacity: 0.78), in: insetPlateShape)
                .overlay(insetStroke.opacity(0.7))
            }
        }
        .padding(.top, 8)
    }

    private func insetFill(opacity: Double) -> some ShapeStyle {
        LinearGradient(
            colors: [Arcane.dusk.opacity(opacity), Arcane.obsidian.opacity(opacity)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var insetStroke: some View {
        insetPlateShape
            .stroke(
                LinearGradient(
                    colors: [Arcane.relicGold.opacity(0.24), Arcane.violet.opacity(0.16)],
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

    private let steps: [(glyph: ArcaneGlyphKind, title: String, detail: String)] = [
        (.lifeTotals, "Life Totals", "Tap the left half of a tile to lose life, the right half to gain. Long-press for ±10."),
        (.turnPass, "Turns & Priority", "The active player can pass their turn. Any other player can take priority to interrupt."),
        (.commandCenter, "Command Center", "Tap the center sigil to open the menu. Long-press it to start a new game.")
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
                ArcaneGlyph(
                    kind: current.glyph,
                    primary: Arcane.relicGold,
                    secondary: Arcane.lavender,
                    lineWidth: 2,
                    ornamentOpacity: 0.12
                )
                .frame(width: 38, height: 38)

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
