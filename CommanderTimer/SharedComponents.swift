import AVFoundation
import SwiftUI
import UIKit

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
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        try? engine.start()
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
            try? engine.start()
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
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Arcane.faded)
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
            Text(value)
                .font(.georgia(20))
                .monospacedDigit()
                .foregroundStyle(Arcane.cream)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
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
