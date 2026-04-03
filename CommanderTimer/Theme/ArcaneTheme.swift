import SwiftUI

// MARK: - Arcane Color Palette

enum Arcane {
    // Background tiers
    static let void = Color(hex: "#0A0A12")
    static let obsidian = Color(hex: "#12101E")
    static let dusk = Color(hex: "#1E1A2E")
    static let amethyst = Color(hex: "#2D1B4E")

    // Accent colors
    static let violet = Color(hex: "#7F5AF0")
    static let etherBlue = Color(hex: "#9AE3FF")
    static let relicGold = Color(hex: "#D4AF37")
    static let bloodRose = Color(hex: "#E05577")

    // Text colors
    static let cream = Color(hex: "#E8E0F0")
    static let lavender = Color(hex: "#C4B5FD")
    static let mist = Color.white.opacity(0.5)
    static let faded = Color.white.opacity(0.35)

    // Backgrounds
    static var voidToObsidian: LinearGradient {
        LinearGradient(colors: [void, obsidian], startPoint: .top, endPoint: .bottom)
    }
}

// MARK: - Font Helpers

extension Font {
    static func georgia(_ size: CGFloat, bold: Bool = false) -> Font {
        bold ? .custom("Georgia-Bold", size: size) : .custom("Georgia", size: size)
    }

    static func palatino(_ size: CGFloat, italic: Bool = false) -> Font {
        italic ? .custom("Palatino-Italic", size: size) : .custom("Palatino-Roman", size: size)
    }

    /// Instrument font: monospaced, for clocks and timers.
    static func instrument(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    /// Chrome font: condensed for UI labels, badges, and controls.
    static func chrome(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default).width(.condensed)
    }
}

// MARK: - Button Styles

struct ArcaneButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(Arcane.lavender)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                LinearGradient(
                    colors: [Arcane.violet.opacity(0.25), Arcane.violet.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .opacity(configuration.isPressed ? 0.6 : 1),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Arcane.violet.opacity(0.3), lineWidth: 1)
            )
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.5))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Color.white.opacity(configuration.isPressed ? 0.02 : 0.04),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

struct DestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(Arcane.bloodRose)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Arcane.bloodRose.opacity(configuration.isPressed ? 0.08 : 0.15),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Arcane.bloodRose.opacity(0.3), lineWidth: 1)
            )
    }
}

// MARK: - UX Standards

enum UXCopy {
    static let commandCenterTitle = "Command Center"
    static let close = "Close"
    static let newGame = "New Game"
    static let passTurn = "Pass Turn"
    static let startGame = "Start Game"
    static let loadDeck = "Load Deck"
    static let drawCard = "Draw Card"
    static let recoveredSavedData = "Recovered Saved Data"

    static func clockAction(isRunning: Bool) -> String {
        isRunning ? "Pause Clock" : "Resume Clock"
    }

    static func gameClockAction(isRunning: Bool) -> String {
        isRunning ? "Pause Game Clock" : "Start Game Clock"
    }
}

enum UXSheetDetents {
    static let playerDetail: Set<PresentationDetent> = [.large]
    static let manualLife: Set<PresentationDetent> = [.medium]
}

enum FeedbackEvent {
    case success
    case tap
    case lightTap
    case impact
    case roll
    case warning
    case error
    case tick
    case doom
    case turnSweep      // harmonic handoff between tiles
    case heavyImpact    // massive damage (10+)
    case priorityGrab   // sharp percussive hit
    case victoryChord   // rising harmonic
}

@MainActor
extension GameStore {
    func playFeedback(_ event: FeedbackEvent) {
        switch event {
        case .success:
            haptics.success()
            soundPlayer.play("chime")
        case .tap:
            haptics.medium()
            soundPlayer.play("tap")
        case .lightTap:
            haptics.light()
            soundPlayer.play("tap")
        case .impact:
            haptics.heavy()
            soundPlayer.play("thud")
        case .roll:
            haptics.medium()
            soundPlayer.play("roll")
        case .warning:
            haptics.warning()
            soundPlayer.play("warning")
        case .error:
            haptics.error()
            soundPlayer.play("alert")
        case .tick:
            haptics.tick()
            soundPlayer.play("tick")
        case .doom:
            haptics.heavy()
            soundPlayer.play("doom")
        case .turnSweep:
            haptics.light()
            soundPlayer.play("turnSweep")
        case .heavyImpact:
            haptics.heavy()
            soundPlayer.play("heavyImpact")
        case .priorityGrab:
            haptics.medium()
            soundPlayer.play("priorityGrab")
        case .victoryChord:
            haptics.success()
            soundPlayer.play("victoryChord")
        }
    }
}

// MARK: - Saturation Scaling

extension Color {
    /// Returns a new color with its saturation multiplied by the given factor.
    /// Factor < 1.0 desaturates; > 1.0 oversaturates.
    func scaledSaturation(_ factor: CGFloat) -> Color {
        guard factor != 1.0 else { return self }
        let uiColor = UIColor(self)
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        let newS = min(1.0, max(0.0, s * factor))
        return Color(hue: h, saturation: newS, brightness: b, opacity: a)
    }
}

// MARK: - Hex Color Extension

extension Color {
    init(hex: String) {
        let sanitized = hex.replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }
}
