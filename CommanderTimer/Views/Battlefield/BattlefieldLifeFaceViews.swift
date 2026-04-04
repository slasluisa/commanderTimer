import SwiftUI

// MARK: - RotatedLifeFace

struct RotatedLifeFace: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    @State private var showDecrementFlash = false
    @State private var showIncrementFlash = false
    @State private var didLongPressDecrement = false
    @State private var didLongPressIncrement = false
    @State private var actionButtonBreath: CGFloat = 0

    let player: PlayerState
    let edge: TableEdge
    let isActive: Bool
    let isGameStarted: Bool
    let remainingSeconds: TimeInterval
    let onManualLife: () -> Void
    let onPassTurn: () -> Void
    let onStartGame: () -> Void
    let onEdit: () -> Void
    let onCommanderDamage: () -> Void
    let onTakePriority: () -> Void
    let onReleasePriority: () -> Void

    private var clockString: String {
        store.formattedDuration(remainingSeconds)
    }

    private var isClockLow: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 60
    }

    private var isClockCritical: Bool {
        store.state.chessClock.isEnabled && remainingSeconds > 0 && remainingSeconds <= 15
    }

    private var hasPriority: Bool {
        store.state.priorityPlayerID == player.id
    }

    private var canTakePriority: Bool {
        isGameStarted && !isActive && !player.isEliminated && store.state.priorityPlayerID == nil
    }

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    private var lifeRaceStatus: LifeRaceStatus {
        LifeRaceStatus.resolve(
            for: player.id,
            in: store.state.players,
            startingLife: store.state.settings.startingLife
        )
    }

    private func flashDecrement() {
        showDecrementFlash = true
        withAnimation(.easeOut(duration: 0.15)) {
            showDecrementFlash = false
        }
    }

    private func flashIncrement() {
        showIncrementFlash = true
        withAnimation(.easeOut(duration: 0.15)) {
            showIncrementFlash = false
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            Spacer()

            HStack(alignment: .center, spacing: 8) {
                Text(player.name)
                    .font(Font.displaySerif(18, bold: true))
                    .foregroundStyle(Arcane.pureWhite)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .onLongPressGesture(minimumDuration: 0.45) {
                        onEdit()
                    }

                if isGameStarted, !player.isEliminated, let badgeText = lifeRaceStatus.badgeText {
                    LifeRaceBadge(text: badgeText, tone: lifeRaceStatus.badgeTone)
                }

                if isActive && !isGameStarted {
                    Text("FIRST")
                        .font(.chrome(10, weight: .black))
                        .foregroundStyle(Arcane.relicGold)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Arcane.relicGold.opacity(0.15),
                            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Arcane.relicGold.opacity(0.3), lineWidth: 1)
                        )
                }
            }

            if isGameStarted && store.state.chessClock.isEnabled {
                Text(clockString)
                    .font(Font.instrument(44))
                    .minimumScaleFactor(0.45)
                    .lineLimit(1)
                    .monospacedDigit()
                    .foregroundStyle(
                        isClockCritical ? Arcane.bloodRose : isClockLow ? Arcane.relicGold : Arcane.lavender
                    )
                    .shadow(
                        color: isClockCritical
                            ? Arcane.bloodRose.opacity(0.5)
                            : isClockLow ? Arcane.relicGold.opacity(0.4) : Arcane.violet.opacity(0.3),
                        radius: 12
                    )
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityLabel("\(player.name) chess clock")
                    .accessibilityValue(Text(clockString))
            }

            ZStack {
                // Invisible decrement zone (left half)
                HStack(spacing: 0) {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if didLongPressDecrement {
                                didLongPressDecrement = false
                            } else {
                                store.adjustLife(for: player.id, by: -1)
                                flashDecrement()
                            }
                        }
                        .simultaneousGesture(
                            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                                didLongPressDecrement = true
                                store.adjustLife(for: player.id, by: -10)
                                flashDecrement()
                            }
                        )
                        .accessibilityLabel("Decrease \(player.name) life")
                        .accessibilityHint("Double tap to lose 1 life. Long press to lose 10.")

                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if didLongPressIncrement {
                                didLongPressIncrement = false
                            } else {
                                store.adjustLife(for: player.id, by: 1)
                                flashIncrement()
                            }
                        }
                        .simultaneousGesture(
                            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                                didLongPressIncrement = true
                                store.adjustLife(for: player.id, by: 10)
                                flashIncrement()
                            }
                        )
                        .accessibilityLabel("Increase \(player.name) life")
                        .accessibilityHint("Double tap to gain 1 life. Long press to gain 10.")
                }

                // Tap flash overlays
                HStack(spacing: 0) {
                    Arcane.bloodRose
                        .opacity(showDecrementFlash ? 0.1 : 0)
                        .allowsHitTesting(false)

                    Arcane.etherBlue
                        .opacity(showIncrementFlash ? 0.1 : 0)
                        .allowsHitTesting(false)
                }

                // Centered life total (tappable for manual entry)
                Button(action: onManualLife) {
                    LifeTotalReadout(
                        life: player.life,
                        status: lifeRaceStatus,
                        reduceMotion: reduceMotion
                    )
                }
                .buttonStyle(.plain)
                .frame(minWidth: 88, minHeight: 88)
                .accessibilityIdentifier("life-total-button-\(player.seat)")
                .accessibilityLabel("\(player.name) life total")
                .accessibilityValue(Text("\(player.life)"))
                .accessibilityHint("Opens manual life entry.")
            }
            .frame(minHeight: 88)

            if isActive {
                if !isGameStarted {
                Button(action: onStartGame) {
                    BattlefieldActionLabel(
                        glyph: .commandCenter,
                        title: UXCopy.startGame,
                        accent: Arcane.relicGold,
                        emphasis: .strong
                        )
                    }
                    .buttonStyle(BattlefieldActionButtonStyle(accent: Arcane.relicGold, emphasis: .strong))
                    .frame(minHeight: 48)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Arcane.relicGold.opacity(0.15 + actionButtonBreath * 0.2), lineWidth: 2)
                            .blur(radius: 6)
                            .allowsHitTesting(false)
                    )
                    .onAppear {
                        guard !reduceMotion else { return }
                        withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                            actionButtonBreath = 1
                        }
                    }
                    .accessibilityLabel("Start game")
                    .accessibilityHint("Begins the match with \(player.name) taking the first turn.")
                    .accessibilityIdentifier("start-game-button-\(player.seat)")
                } else {
                    Button(action: onPassTurn) {
                        BattlefieldActionLabel(
                            glyph: .turnPass,
                            title: UXCopy.passTurn,
                            accent: Arcane.violet
                        )
                    }
                    .buttonStyle(BattlefieldActionButtonStyle(accent: Arcane.violet, emphasis: .standard))
                    .frame(minHeight: 42)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Arcane.violet.opacity(0.08 + actionButtonBreath * 0.12), lineWidth: 1.5)
                            .blur(radius: 4)
                            .allowsHitTesting(false)
                    )
                    .onAppear {
                        guard !reduceMotion else { return }
                        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                            actionButtonBreath = 1
                        }
                    }
                    .accessibilityLabel("Pass turn")
                    .accessibilityHint("Ends \(player.name)'s turn and advances to the next player.")
                    .accessibilityIdentifier("pass-turn-button-\(player.seat)")
                }
            } else if hasPriority {
                Button(action: onReleasePriority) {
                    BattlefieldActionLabel(
                        glyph: .priorityRelease,
                        title: "Release Priority",
                        accent: Arcane.bloodRose,
                        emphasis: .subtle
                    )
                }
                .buttonStyle(BattlefieldActionButtonStyle(accent: Arcane.bloodRose, emphasis: .subtle))
                .frame(minHeight: 34)
                .accessibilityLabel("Release priority")
                .accessibilityHint("Stops \(player.name)'s priority and returns the clock to the active player.")
                .accessibilityIdentifier("release-priority-button-\(player.seat)")
            } else if canTakePriority {
                Button(action: onTakePriority) {
                    BattlefieldActionLabel(
                        glyph: .priority,
                        title: "Priority",
                        accent: Arcane.etherBlue,
                        emphasis: .subtle
                    )
                }
                .buttonStyle(BattlefieldActionButtonStyle(accent: Arcane.etherBlue, emphasis: .subtle))
                .frame(minHeight: 34)
                .accessibilityLabel("Take priority")
                .accessibilityHint("Starts \(player.name)'s clock while acting on another player's turn.")
                .accessibilityIdentifier("take-priority-button-\(player.seat)")
            }

            if !player.isEliminated && isGameStarted {
                Button(action: onCommanderDamage) {
                    BattlefieldActionLabel(
                        glyph: .commanderDamage,
                        title: "Commander Damage",
                        accent: Arcane.bloodRose,
                        emphasis: .subtle
                    )
                }
                .buttonStyle(BattlefieldActionButtonStyle(accent: Arcane.bloodRose, emphasis: .subtle))
                .frame(minHeight: 34)
                .accessibilityLabel("Track commander damage for \(player.name)")
                .accessibilityIdentifier("commander-damage-button-\(player.seat)")
            }

            Spacer()
        }
        .rotationEffect(.degrees(edge.rotation))
    }
}

private struct BattlefieldActionLabel: View {
    let glyph: ArcaneGlyphKind
    let title: String
    let accent: Color
    var caption: String? = nil
    var emphasis: BattlefieldActionEmphasis = .standard

    var body: some View {
        HStack(spacing: emphasis == .strong ? 12 : (emphasis == .standard ? 9 : 8)) {
            ZStack {
                // Icon container shape varies by emphasis
                Group {
                    switch emphasis {
                    case .strong:
                        Circle()
                            .fill(accent.opacity(0.22))
                            .frame(width: 38, height: 38)
                            .overlay(
                                Circle()
                                    .stroke(accent.opacity(0.4), lineWidth: 1.5)
                            )
                    case .standard:
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(accent.opacity(0.16))
                            .frame(width: 30, height: 30)
                    case .subtle:
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(accent.opacity(0.1))
                            .frame(width: 24, height: 24)
                    }
                }

                ArcaneGlyph(
                    kind: glyph,
                    primary: accent,
                    secondary: Arcane.cream,
                    lineWidth: emphasis == .strong ? 1.8 : 1.4,
                    ornamentOpacity: emphasis == .strong ? 0.1 : 0.06
                )
                .frame(
                    width: emphasis == .strong ? 19 : (emphasis == .standard ? 15 : 13),
                    height: emphasis == .strong ? 19 : (emphasis == .standard ? 15 : 13)
                )
            }

            VStack(alignment: .leading, spacing: 2) {
                if let caption {
                    Text(caption.uppercased())
                        .font(.chrome(10, weight: .black))
                        .tracking(1.5)
                        .foregroundStyle(accent.opacity(0.78))
                }

                Text(title.uppercased())
                    .font(.chrome(emphasis == .strong ? 16 : (emphasis == .standard ? 13 : 12), weight: .black))
                    .tracking(emphasis == .strong ? 1.6 : (emphasis == .standard ? 1.0 : 0.9))
                    .foregroundStyle(Arcane.pureWhite.opacity(0.96))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(minWidth: emphasis == .strong ? 130 : (emphasis == .standard ? 104 : 0), alignment: .leading)
        }
        .padding(.horizontal, emphasis == .strong ? 18 : (emphasis == .standard ? 13 : 10))
        .padding(.vertical, emphasis == .strong ? 14 : (emphasis == .standard ? 9 : 6))
    }
}

private enum BattlefieldActionEmphasis {
    case subtle
    case standard
    case strong
}

private struct BattlefieldActionButtonStyle: ButtonStyle {
    let accent: Color
    let emphasis: BattlefieldActionEmphasis

    private var accentStrength: CGFloat {
        switch emphasis {
        case .subtle:   return 0.12
        case .standard: return 0.2
        case .strong:   return 0.34
        }
    }

    private var cornerRadius: CGFloat {
        switch emphasis {
        case .subtle:   return 10
        case .standard: return 16
        case .strong:   return 20
        }
    }

    private var borderWidth: CGFloat {
        switch emphasis {
        case .subtle:   return 1
        case .standard: return 1
        case .strong:   return 1.5
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        configuration.label
            .background(
                ZStack {
                    shape
                        .fill(
                            LinearGradient(
                                colors: [
                                    Arcane.obsidian.opacity(pressed ? 0.98 : 0.94),
                                    Arcane.void.opacity(pressed ? 0.96 : 0.88)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    // Accent fill — stronger for .strong emphasis
                    shape
                        .fill(accent.opacity((pressed ? 0.22 : 0.1) + accentStrength * 0.5))

                    // Top accent bar
                    VStack {
                        Capsule()
                            .fill(accent.opacity(pressed ? 0.7 : 0.42 + accentStrength))
                            .frame(
                                width: emphasis == .strong ? 96 : (emphasis == .standard ? 70 : 56),
                                height: emphasis == .strong ? 2.5 : 2
                            )
                            .blur(radius: 0.4)
                        Spacer(minLength: 0)
                        Capsule()
                            .fill(accent.opacity(pressed ? 0.4 : 0.22))
                            .frame(width: emphasis == .subtle ? 92 : 112, height: emphasis == .subtle ? 2.5 : 3)
                            .blur(radius: 2.4)
                            .offset(y: 2)
                    }
                    .padding(.vertical, emphasis == .subtle ? 6 : 8)

                    // Brackets
                    HStack {
                        BattlefieldActionBracket(accent: accent, mirrored: false, active: pressed)
                        Spacer(minLength: 0)
                        BattlefieldActionBracket(accent: accent, mirrored: true, active: pressed)
                    }
                    .padding(.horizontal, emphasis == .subtle ? 6 : 8)

                    // Press flash — bright inner wash on tap
                    if pressed {
                        shape
                            .fill(accent.opacity(0.18))
                            .blendMode(.screen)
                    }

                    // Strong emphasis: inner glow orb at center
                    if emphasis == .strong {
                        RadialGradient(
                            colors: [accent.opacity(pressed ? 0.2 : 0.1), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 80
                        )
                        .clipShape(shape)
                    }
                }
            )
            .clipShape(shape)
            .overlay(
                shape
                    .stroke(
                        LinearGradient(
                            colors: [
                                accent.opacity(pressed ? 0.85 : 0.5 + accentStrength * 0.4),
                                Arcane.cream.opacity(emphasis == .subtle ? 0.06 : 0.14),
                                Arcane.void.opacity(0.8)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: borderWidth
                    )
            )
            // Strong emphasis: double border glow
            .overlay(
                emphasis == .strong
                    ? AnyView(
                        shape
                            .stroke(accent.opacity(pressed ? 0.5 : 0.25), lineWidth: 3)
                            .blur(radius: 4)
                    )
                    : AnyView(EmptyView())
            )
            .shadow(
                color: accent.opacity(pressed ? 0.35 : 0.16 + accentStrength * 0.3),
                radius: pressed ? 6 : (emphasis == .strong ? 16 : (emphasis == .standard ? 12 : 8))
            )
            // Press: slight inward movement instead of just scale
            .scaleEffect(pressed ? 0.96 : 1)
            .offset(y: pressed ? 1.5 : 0)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

private struct BattlefieldActionBracket: View {
    let accent: Color
    let mirrored: Bool
    let active: Bool

    var body: some View {
        VStack(spacing: 8) {
            Capsule()
                .fill(accent.opacity(active ? 0.58 : 0.32))
                .frame(width: 12, height: 2)
                .rotationEffect(.degrees(mirrored ? -28 : 28))

            Capsule()
                .fill(Arcane.cream.opacity(0.16))
                .frame(width: 14, height: 1.5)

            Capsule()
                .fill(accent.opacity(active ? 0.42 : 0.22))
                .frame(width: 10, height: 2)
                .rotationEffect(.degrees(mirrored ? 22 : -22))
        }
    }
}

struct LifeRaceBadge: View {
    let text: String
    let tone: LifeRaceBadgeTone

    private var tint: Color {
        switch tone {
        case .ahead:
            return Arcane.relicGold
        case .behind:
            return Arcane.bloodRose
        case .neutral:
            return Arcane.lavender
        }
    }

    var body: some View {
        Text(text)
            .font(.chrome(12, weight: .black))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                tint.opacity(0.2),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.42), lineWidth: 1)
            )
    }
}

struct LifeTotalReadout: View {
    let life: Int
    let status: LifeRaceStatus
    let reduceMotion: Bool

    private var textStyle: AnyShapeStyle {
        if life <= 0 {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [Color(hex: "#FFD1D7"), Arcane.bloodRose],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }

        if status.aheadIntensity > 0.22 {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Arcane.cream,
                        Arcane.relicGold.opacity(0.96),
                        Arcane.cream.opacity(0.92)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }

        if max(status.behindIntensity, status.perilIntensity) > 0.28 {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Arcane.cream.opacity(0.96),
                        Color(hex: "#F3C0C8"),
                        Arcane.bloodRose.opacity(0.9)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }

        return AnyShapeStyle(Arcane.pureWhite)
    }

    private var shadowColor: Color {
        if life <= 0 {
            return Arcane.bloodRose
        }
        if status.aheadIntensity >= status.behindIntensity {
            return Arcane.relicGold
        }
        return Arcane.bloodRose
    }

    private var shadowRadius: CGFloat {
        if life <= 0 {
            return 18
        }
        let emphasis = max(status.aheadIntensity, max(status.behindIntensity, status.perilIntensity))
        return 10 + emphasis * 14
    }

    var body: some View {
        ZStack {
            LifeTotalBackdrop(status: status)

            Text("\(life)")
                .font(Font.georgia(92, bold: true))
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .foregroundStyle(textStyle)
                .shadow(
                    color: shadowColor.opacity(
                        0.2 + max(status.aheadIntensity, max(status.behindIntensity, status.perilIntensity)) * 0.4
                    ),
                    radius: shadowRadius
                )
                .contentTransition(reduceMotion ? .identity : .numericText())
                .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: life)
        }
        .frame(minWidth: 88, minHeight: 88)
    }
}

struct LifeTotalBackdrop: View {
    let status: LifeRaceStatus

    var body: some View {
        let ahead = status.aheadIntensity
        let pressure = max(status.behindIntensity, status.perilIntensity)

        ZStack {
            if pressure > 0.04 {
                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [
                                Arcane.bloodRose.opacity(0.05 + pressure * 0.12),
                                Arcane.void.opacity(0.08 + pressure * 0.16),
                                .clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 96
                        )
                    )
                    .scaleEffect(x: 1.24, y: 0.82 + pressure * 0.06)
                    .offset(y: 12 + pressure * 6)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                .clear,
                                Arcane.bloodRose.opacity(0.08 + pressure * 0.18),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 126 + pressure * 28, height: 16 + pressure * 8)
                    .blur(radius: 8)
                    .offset(y: 28 + pressure * 6)

                HStack(spacing: 94) {
                    LifePressureMark(color: Arcane.bloodRose.opacity(0.24 + pressure * 0.18), mirrored: false)
                    LifePressureMark(color: Arcane.bloodRose.opacity(0.24 + pressure * 0.18), mirrored: true)
                }
                .offset(y: 10)
            }

            if ahead > 0.04 {
                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [
                                Arcane.relicGold.opacity(0.05 + ahead * 0.14),
                                Arcane.violet.opacity(0.03 + ahead * 0.05),
                                .clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 88 + ahead * 22
                        )
                    )
                    .scaleEffect(x: 1.18 + ahead * 0.14, y: 0.78 + ahead * 0.04)
                    .offset(y: 4 - ahead * 3)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                .clear,
                                Arcane.relicGold.opacity(0.12 + ahead * 0.22),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 112 + ahead * 34, height: 6 + ahead * 2)
                    .blur(radius: 2)
                    .offset(y: 34)

                HStack(spacing: 96) {
                    LifeLeadMark(color: Arcane.relicGold.opacity(0.24 + ahead * 0.2), mirrored: false)
                    LifeLeadMark(color: Arcane.relicGold.opacity(0.24 + ahead * 0.2), mirrored: true)
                }
                .offset(y: -10)
            }
        }
        .allowsHitTesting(false)
    }
}

struct LifeLeadMark: View {
    let color: Color
    let mirrored: Bool

    var body: some View {
        ZStack {
            Capsule()
                .fill(color)
                .frame(width: 22, height: 2.5)
                .rotationEffect(.degrees(mirrored ? -28 : 28))
            Capsule()
                .fill(color.opacity(0.8))
                .frame(width: 14, height: 2.5)
                .offset(x: mirrored ? -4 : 4, y: 7)
                .rotationEffect(.degrees(mirrored ? 18 : -18))
        }
        .blur(radius: 0.2)
    }
}

struct LifePressureMark: View {
    let color: Color
    let mirrored: Bool

    var body: some View {
        ZStack {
            Capsule()
                .fill(color)
                .frame(width: 18, height: 2.5)
                .rotationEffect(.degrees(mirrored ? 52 : -52))
            Capsule()
                .fill(color.opacity(0.72))
                .frame(width: 14, height: 2.5)
                .offset(x: mirrored ? -3 : 3, y: 7)
                .rotationEffect(.degrees(mirrored ? 18 : -18))
        }
        .blur(radius: 0.3)
    }
}

// MARK: - LifeAdjustButton

struct LifeAdjustButton: View {
    let symbol: String
    let accessibilityLabel: String
    let accessibilityHint: String
    let action: () -> Void
    let onLongPress: () -> Void

    @State private var didLongPress = false
    private var accent: Color {
        symbol == "plus" ? Arcane.etherBlue : Arcane.bloodRose
    }

    var body: some View {
        Button {
            if didLongPress {
                didLongPress = false
            } else {
                action()
            }
        } label: {
            ArcaneGlyph(
                kind: symbol == "plus" ? .lifeGain : .lifeLoss,
                primary: accent,
                secondary: Arcane.cream,
                lineWidth: 1.9,
                ornamentOpacity: 0.12
            )
            .frame(width: 28, height: 28)
            .frame(width: 64, height: 64)
        }
        .buttonStyle(LifeAdjustButtonStyle(accent: accent))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(accessibilityHint)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                didLongPress = true
                onLongPress()
            }
        )
    }
}

struct LifeAdjustButtonStyle: ButtonStyle {
    let accent: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Arcane.obsidian.opacity(configuration.isPressed ? 0.96 : 0.88),
                                Arcane.void.opacity(configuration.isPressed ? 0.94 : 0.84)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                accent.opacity(configuration.isPressed ? 0.65 : 0.28),
                                Color.white.opacity(configuration.isPressed ? 0.18 : 0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(accent.opacity(configuration.isPressed ? 0.24 : 0.06))
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .shadow(color: accent.opacity(configuration.isPressed ? 0.32 : 0.12), radius: configuration.isPressed ? 10 : 5)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
