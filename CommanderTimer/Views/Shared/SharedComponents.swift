import AVFoundation
import SwiftUI
import UIKit

@MainActor
protocol HapticsProviding {
    func light()
    func medium()
    func heavy()
    func tick()
    func success()
    func warning()
    func error()
}

@MainActor
protocol SoundPlaying: AnyObject {
    var isEnabled: Bool { get set }
    func play(_ name: String)
}

protocol DateProviding {
    func now() -> Date
}

protocol Randomizing {
    func int(in range: ClosedRange<Int>) -> Int
    func bool() -> Bool
    func element<T>(from values: [T]) -> T?
}

// MARK: - Haptics

@MainActor
enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    static func tick() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}

@MainActor
final class LiveHapticsProvider: HapticsProviding {
    static let shared = LiveHapticsProvider()

    func light() { Haptics.light() }
    func medium() { Haptics.medium() }
    func heavy() { Haptics.heavy() }
    func tick() { Haptics.tick() }
    func success() { Haptics.success() }
    func warning() { Haptics.warning() }
    func error() { Haptics.error() }
}

// MARK: - Sound Manager

@MainActor
final class SoundManager {
    static let shared = SoundManager()
    var isEnabled = true

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let rate: Double = 44100
    private var buffers: [String: AVAudioPCMBuffer] = [:]

    private init() {
        let fmt = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: fmt)
        engine.mainMixerNode.outputVolume = 0.5
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        } catch {
            AppLogger.media.error("Failed to configure audio session: \(String(describing: error), privacy: .public)")
        }
        do {
            try engine.start()
        } catch {
            AppLogger.media.error("Failed to start audio engine: \(String(describing: error), privacy: .public)")
        }
        playerNode.play()

        buffers["tick"]    = tone(freq: 2400, dur: 0.012, vol: 0.15, fmt: fmt)
        buffers["tap"]     = tone(freq: 800,  dur: 0.04,  vol: 0.12, fmt: fmt)
        buffers["thud"]    = tone(freq: 250,  dur: 0.10,  vol: 0.18, fmt: fmt)
        buffers["chime"]   = chime(fmt: fmt)
        buffers["alert"]   = tone(freq: 350,  dur: 0.15,  vol: 0.20, fmt: fmt)
        buffers["roll"]    = rattle(fmt: fmt)
        buffers["warning"] = tone(freq: 1000, dur: 0.06,  vol: 0.18, fmt: fmt)
    }

    func play(_ name: String) {
        guard isEnabled, let buffer = buffers[name] else { return }
        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                AppLogger.media.error("Failed to restart audio engine for sound \(name, privacy: .public): \(String(describing: error), privacy: .public)")
                return
            }
            playerNode.play()
        }
        playerNode.scheduleBuffer(buffer)
    }

    private func tone(freq: Double, dur: Double, vol: Float, fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let n = AVAudioFrameCount(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n)!
        buf.frameLength = n
        let s = buf.floatChannelData![0]
        for i in 0..<Int(n) {
            let t = Double(i) / rate
            let env = Float(min(1, min(t / 0.002, (dur - t) / 0.002)))
            s[i] = sin(Float(2 * .pi * freq * t)) * vol * env
        }
        return buf
    }

    private func chime(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.24
        let n = AVAudioFrameCount(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n)!
        buf.frameLength = n
        let s = buf.floatChannelData![0]
        let mid = Int(n) / 2
        for i in 0..<Int(n) {
            let t = Double(i) / rate
            let freq: Double = i < mid ? 880 : 1100
            let localT = i < mid ? t : t - Double(mid) / rate
            let half = dur / 2
            let env = Float(min(1, min(localT / 0.003, (half - localT) / 0.01)))
            s[i] = sin(Float(2 * .pi * freq * t)) * 0.15 * env
        }
        return buf
    }

    private func rattle(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.08
        let n = AVAudioFrameCount(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n)!
        buf.frameLength = n
        let s = buf.floatChannelData![0]
        for i in 0..<Int(n) {
            let t = Double(i) / rate
            let env = Float(min(1, min(t / 0.002, (dur - t) / 0.002)))
            let freq = 600 + 800 * sin(t * 40)
            s[i] = sin(Float(2 * .pi * freq * t)) * 0.12 * env
        }
        return buf
    }
}

@MainActor
final class LiveSoundPlayer: SoundPlaying {
    static let shared = LiveSoundPlayer()

    var isEnabled: Bool {
        get { SoundManager.shared.isEnabled }
        set { SoundManager.shared.isEnabled = newValue }
    }

    func play(_ name: String) {
        SoundManager.shared.play(name)
    }
}

struct SystemDateProvider: DateProviding {
    func now() -> Date {
        Date()
    }
}

struct SystemRandomizer: Randomizing {
    func int(in range: ClosedRange<Int>) -> Int {
        Int.random(in: range)
    }

    func bool() -> Bool {
        Bool.random()
    }

    func element<T>(from values: [T]) -> T? {
        values.randomElement()
    }
}

// MARK: - Shake Detection

extension Notification.Name {
    static let deviceDidShake = Notification.Name("deviceDidShake")
}

extension UIWindow {
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake {
            NotificationCenter.default.post(name: .deviceDidShake, object: nil)
        }
        super.motionEnded(motion, with: event)
    }
}

// MARK: - Section Card

struct SectionCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.georgia(15))
                    .foregroundStyle(Arcane.lavender)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Arcane.faded)
                    .fixedSize(horizontal: false, vertical: true)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Arcane.relicGold.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Metric Pill

struct MetricPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Arcane.faded)
                .tracking(1)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.georgia(20))
                .monospacedDigit()
                .foregroundStyle(Arcane.cream)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(Text(value))
    }
}

// MARK: - Adaptive Stack

struct AdaptiveStack<Content: View>: View {
    let isVertical: Bool
    var horizontalAlignment: HorizontalAlignment = .leading
    var spacing: CGFloat = 12
    @ViewBuilder let content: Content

    var body: some View {
        if isVertical {
            VStack(alignment: horizontalAlignment, spacing: spacing) {
                content
            }
        } else {
            HStack(spacing: spacing) {
                content
            }
        }
    }
}

// MARK: - Slider Row

struct ArcaneSliderRow: View {
    let label: String
    let valueText: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                Text(valueText)
                    .font(.georgia(16, bold: true))
                    .foregroundStyle(Arcane.lavender)
                    .monospacedDigit()
            }
            Slider(value: $value, in: range, step: step)
                .tint(Arcane.violet)
        }
    }
}

// MARK: - Async State Card

struct AsyncStateCard: View {
    let icon: String
    let title: String
    let message: String
    var showsProgress = false
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            if showsProgress {
                ProgressView()
                    .tint(Arcane.violet)
            } else {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Arcane.relicGold)
            }

            VStack(spacing: 6) {
                Text(title)
                    .font(.georgia(16, bold: true))
                    .foregroundStyle(Arcane.cream)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.palatino(14, italic: true))
                    .foregroundStyle(Arcane.mist)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(ArcaneButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

// MARK: - Counter Badge

struct SmallCounterBadge: View {
    let counter: CounterValue

    private var tint: Color {
        switch counter.name.lowercased() {
        case "poison": return Arcane.bloodRose
        case "energy": return Arcane.etherBlue
        default: return Arcane.mist
        }
    }

    private var textColor: Color {
        switch counter.name.lowercased() {
        case "poison": return Color(hex: "#FF8AAA")
        case "energy": return Arcane.etherBlue
        default: return Arcane.mist
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(counter.name)
                .lineLimit(1)
            Text("\(counter.value)")
                .font(.caption.monospacedDigit().weight(.bold))
        }
        .font(.caption2.weight(.black))
        .foregroundStyle(textColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(counter.name) counter")
        .accessibilityValue(Text("\(counter.value)"))
    }
}

// MARK: - Token Badge

struct TokenBadge: View {
    let icon: String
    let label: String
    let tint: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2.weight(.black))
            Text(label)
                .font(.caption2.weight(.black))
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label)
    }
}

// MARK: - Flow Layout

struct FlowLayout<Data, Content>: View where Data: RandomAccessCollection, Data.Element == (key: String, value: String), Content: View {
    let items: Data
    let itemContent: (String, String) -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, pair in
                itemContent(pair.key, pair.value)
            }
        }
    }
}

// MARK: - Formatted Duration

extension GameStore {
    func formattedDuration(_ interval: TimeInterval) -> String {
        let totalSeconds = max(0, Int(interval))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
