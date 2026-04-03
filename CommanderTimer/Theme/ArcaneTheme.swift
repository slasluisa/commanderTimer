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
    static let pureWhite = Color(hex: "#F5F5F5")
    static let lavender = Color(hex: "#C4B5FD")
    static let mist = Color.white.opacity(0.5)
    static let faded = Color.white.opacity(0.50)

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

    /// Display serif for dramatic headings — Georgia Bold with extra tracking.
    static func displaySerif(_ size: CGFloat, bold: Bool = false) -> Font {
        bold ? .custom("Georgia-Bold", size: size) : .custom("Georgia", size: size)
    }

    /// Flavor text serif — Georgia italic for subtitles and secondary prose.
    static func palatino(_ size: CGFloat, italic: Bool = false) -> Font {
        italic ? .custom("Georgia-BoldItalic", size: size) : .custom("Georgia", size: size)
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
            .font(.chrome(13, weight: .black))
            .foregroundStyle(Arcane.cream)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Arcane.obsidian.opacity(configuration.isPressed ? 0.96 : 0.9),
                                    Arcane.void.opacity(configuration.isPressed ? 0.94 : 0.86)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Arcane.violet.opacity(configuration.isPressed ? 0.26 : 0.16))

                    VStack {
                        Capsule()
                            .fill(Arcane.relicGold.opacity(configuration.isPressed ? 0.6 : 0.42))
                            .frame(width: 74, height: 2)
                        Spacer(minLength: 0)
                        Capsule()
                            .fill(Arcane.violet.opacity(configuration.isPressed ? 0.44 : 0.28))
                            .frame(width: 112, height: 3)
                            .blur(radius: 2)
                    }
                    .padding(.vertical, 8)
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Arcane.relicGold.opacity(configuration.isPressed ? 0.48 : 0.3),
                                Arcane.violet.opacity(configuration.isPressed ? 0.55 : 0.38),
                                Color.white.opacity(0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Arcane.violet.opacity(configuration.isPressed ? 0.2 : 0.1), radius: configuration.isPressed ? 6 : 10)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.chrome(13, weight: .black))
            .foregroundStyle(Arcane.cream.opacity(0.8))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Arcane.obsidian.opacity(configuration.isPressed ? 0.9 : 0.82),
                                Arcane.void.opacity(configuration.isPressed ? 0.88 : 0.78)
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
                                Arcane.relicGold.opacity(0.18),
                                Color.white.opacity(configuration.isPressed ? 0.2 : 0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct DestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.chrome(13, weight: .black))
            .foregroundStyle(Arcane.cream)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Arcane.obsidian.opacity(configuration.isPressed ? 0.95 : 0.88),
                                    Arcane.void.opacity(configuration.isPressed ? 0.92 : 0.84)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Arcane.bloodRose.opacity(configuration.isPressed ? 0.26 : 0.15))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Arcane.bloodRose.opacity(configuration.isPressed ? 0.7 : 0.48),
                                Color.white.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Arcane.bloodRose.opacity(configuration.isPressed ? 0.18 : 0.1), radius: configuration.isPressed ? 6 : 10)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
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
    case lifeGain
    case lifeLoss
    case roll
    case warning
    case error
    case tick
    case doom
    case startSigil
    case undoStep
    case turnSweep      // harmonic handoff between tiles
    case heavyImpact    // massive damage (10+)
    case priorityGrab   // sharp percussive hit
    case priorityRelease
    case victoryChord   // rising harmonic
    case commandOpen
    case commandClose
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
        case .lifeGain:
            haptics.light()
            soundPlayer.play("lifeGain")
        case .lifeLoss:
            haptics.medium()
            soundPlayer.play("lifeLoss")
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
        case .startSigil:
            haptics.success()
            soundPlayer.play("startSigil")
        case .undoStep:
            haptics.tick()
            soundPlayer.play("undoStep")
        case .turnSweep:
            haptics.light()
            soundPlayer.play("turnSweep")
        case .heavyImpact:
            haptics.heavy()
            soundPlayer.play("heavyImpact")
        case .priorityGrab:
            haptics.medium()
            soundPlayer.play("priorityGrab")
        case .priorityRelease:
            haptics.light()
            soundPlayer.play("priorityRelease")
        case .victoryChord:
            haptics.success()
            soundPlayer.play("victoryChord")
        case .commandOpen:
            haptics.light()
            soundPlayer.play("commandOpen")
        case .commandClose:
            haptics.tick()
            soundPlayer.play("commandClose")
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
