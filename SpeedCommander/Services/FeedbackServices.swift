import AVFoundation
import SwiftUI
import UIKit

// MARK: - HapticsProviding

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

// MARK: - SoundPlaying

@MainActor
protocol SoundPlaying: AnyObject {
    var isEnabled: Bool { get set }
    func play(_ name: String)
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

// MARK: - LiveHapticsProvider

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

// MARK: - SoundManager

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
        engine.mainMixerNode.outputVolume = 0.44
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        } catch {
            AppLogger.media.error("Failed to configure audio session: \(String(describing: error), privacy: .public)")
            DiagnosticsCenter.shared.recordFailure(
                category: "audio_session", message: String(describing: error))
        }
        do {
            try engine.start()
        } catch {
            AppLogger.media.error("Failed to start audio engine: \(String(describing: error), privacy: .public)")
            DiagnosticsCenter.shared.recordFailure(
                category: "audio_engine_start", message: String(describing: error))
        }
        playerNode.play()

        buffers["tick"] = tone(freq: 2400, dur: 0.012, vol: 0.15, fmt: fmt)
        buffers["tap"] = tone(freq: 800, dur: 0.04, vol: 0.12, fmt: fmt)
        buffers["thud"] = tone(freq: 250, dur: 0.10, vol: 0.18, fmt: fmt)
        buffers["chime"] = chime(fmt: fmt)
        buffers["alert"] = tone(freq: 350, dur: 0.15, vol: 0.20, fmt: fmt)
        buffers["roll"] = rattle(fmt: fmt)
        buffers["warning"] = tone(freq: 1000, dur: 0.06, vol: 0.18, fmt: fmt)
        buffers["doom"] = tone(freq: 150, dur: 0.20, vol: 0.22, fmt: fmt)
        buffers["turnSweep"] = sweep(fmt: fmt)
        buffers["heavyImpact"] = impact(fmt: fmt)
        buffers["priorityGrab"] = snap(fmt: fmt)
        buffers["victoryChord"] = chord(fmt: fmt)
        buffers["lifeGain"] = lifeGain(fmt: fmt)
        buffers["lifeLoss"] = lifeLoss(fmt: fmt)
        buffers["priorityRelease"] = priorityRelease(fmt: fmt)
        buffers["startSigil"] = startSigil(fmt: fmt)
        buffers["undoStep"] = undoStep(fmt: fmt)
        buffers["commandOpen"] = commandOpen(fmt: fmt)
        buffers["commandClose"] = commandClose(fmt: fmt)
    }

    func play(_ name: String) {
        guard isEnabled, let buffer = buffers[name] else { return }
        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                AppLogger.media.error(
                    "Failed to restart audio engine for sound \(name, privacy: .public): \(String(describing: error), privacy: .public)"
                )
                DiagnosticsCenter.shared.recordFailure(
                    category: "audio_engine_restart",
                    message: String(describing: error),
                    metadata: ["sound": name]
                )
                return
            }
            playerNode.play()
        }
        playerNode.scheduleBuffer(buffer)
    }

    private func renderBuffer(duration: Double, fmt: AVAudioFormat, generator: (Double, Double) -> Double) -> AVAudioPCMBuffer {
        let frames = Int(rate * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buffer.frameLength = AVAudioFrameCount(frames)
        let data = buffer.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / duration
            data[i] = softClip(generator(t, progress))
        }
        return buffer
    }

    private func sine(_ freq: Double, _ time: Double) -> Double {
        Foundation.sin(2.0 * .pi * freq * time)
    }

    private func tri(_ freq: Double, _ time: Double) -> Double {
        (2.0 / .pi) * asin(sine(freq, time))
    }

    private func noise(_ time: Double, seed: Double = 0) -> Double {
        let value = Foundation.sin((time + seed) * 12873.371 + seed * 91.7) * 43758.5453
        return (value - floor(value)) * 2.0 - 1.0
    }

    private func strikeEnvelope(_ time: Double, attack: Double = 0.002, decay: Double = 18.0) -> Double {
        let attackPortion = attack > 0 ? min(time / attack, 1.0) : 1.0
        return attackPortion * Foundation.exp(-time * decay)
    }

    private func tailEnvelope(_ progress: Double, sharpness: Double = 2.0) -> Double {
        pow(max(0, 1.0 - progress), sharpness)
    }

    private func softClip(_ sample: Double) -> Float {
        Float(Foundation.tanh(sample * 1.45) * 0.92)
    }

    private func shimmer(_ base: Double, _ time: Double, amount: Double = 0.006) -> Double {
        let detune = 1.0 + amount * Foundation.sin(time * 7.0)
        return sine(base, time) * 0.7 + sine(base * detune, time) * 0.3
    }

    private func tone(freq: Double, dur: Double, vol: Float, fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: dur, fmt: fmt) { t, p in
            let body = tri(freq * (1.0 - 0.04 * p), t) * 0.55 + sine(freq * 2.02, t) * 0.18
            let click = noise(t, seed: freq * 0.001) * strikeEnvelope(t, attack: 0.001, decay: 34.0) * 0.22
            return (body * tailEnvelope(p, sharpness: 1.8) + click) * Double(vol)
        }
    }

    private func chime(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.34, fmt: fmt) { t, p in
            let bloom = min(p / 0.18, 1.0)
            let low = shimmer(520.0 + 60.0 * p, t, amount: 0.004) * 0.08
            let mid = shimmer(780.0 + 90.0 * p, t, amount: 0.006) * 0.09
            let high = sine(1160.0 + 140.0 * p, t) * 0.04
            let air = noise(t, seed: 0.71) * strikeEnvelope(t, attack: 0.002, decay: 20.0) * 0.05
            return (low + mid + high) * bloom * tailEnvelope(p, sharpness: 1.6) + air
        }
    }

    private func rattle(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.13, fmt: fmt) { t, p in
            let burst = noise(t, seed: 0.21) * (0.16 + 0.08 * Foundation.sin(t * 180.0)) * tailEnvelope(p, sharpness: 1.2)
            let shell = sine(740.0 + 360.0 * Foundation.sin(t * 38.0), t) * 0.07 * Foundation.exp(-t * 14.0)
            let clickTrain = noise(t, seed: 1.2) * max(0, Foundation.sin(t * 420.0)) * 0.05 * Foundation.exp(-t * 22.0)
            return burst + shell + clickTrain
        }
    }

    private func sweep(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.42, fmt: fmt) { t, p in
            let dip = p < 0.42 ? (1.0 - p / 0.42) : ((p - 0.42) / 0.58)
            let lowFreq = p < 0.42 ? 220.0 - 60.0 * (p / 0.42) : 160.0 + 120.0 * dip
            let midFreq = p < 0.42 ? 420.0 - 110.0 * (p / 0.42) : 310.0 + 340.0 * dip
            let current = shimmer(midFreq, t, amount: 0.01) * 0.08
            let under = tri(lowFreq, t) * 0.08
            let crest = sine(980.0 + 380.0 * max(0, p - 0.36), t) * 0.03 * max(0, p - 0.2)
            let whoosh = noise(t, seed: 0.48) * 0.05 * max(0.18, 1.0 - abs(p - 0.46) * 2.0)
            return (current + under + crest) * tailEnvelope(p, sharpness: 1.1) + whoosh * 0.7
        }
    }

    private func impact(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.3, fmt: fmt) { t, p in
            let sub = sine(68.0 + 18.0 * Foundation.exp(-t * 10.0), t) * Foundation.exp(-t * 7.0) * 0.2
            let body = tri(132.0 - 14.0 * p, t) * Foundation.exp(-t * 11.0) * 0.09
            let crack = noise(t, seed: 0.9) * strikeEnvelope(t, attack: 0.0007, decay: 38.0) * 0.18
            let ring = sine(420.0, t) * Foundation.exp(-t * 18.0) * 0.03
            return sub + body + crack + ring
        }
    }

    private func snap(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.11, fmt: fmt) { t, p in
            let transient = noise(t, seed: 0.34) * strikeEnvelope(t, attack: 0.0006, decay: 48.0) * 0.24
            let blade = sine(1850.0 * Foundation.exp(-t * 6.0), t) * Foundation.exp(-t * 24.0) * 0.12
            let metal = sine(2640.0, t) * Foundation.exp(-t * 28.0) * 0.05
            return transient + blade + metal * tailEnvelope(p, sharpness: 1.6)
        }
    }

    private func chord(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.78, fmt: fmt) { t, p in
            let lift = min(p / 0.22, 1.0)
            let root = 300.0 + 110.0 * p
            let third = root * 1.25
            let fifth = root * 1.5
            let octave = root * 2.0
            let sample = shimmer(root, t, amount: 0.004) * 0.09
                + shimmer(third, t, amount: 0.005) * 0.07
                + sine(fifth, t) * 0.06
                + sine(octave, t) * 0.03
            let halo = noise(t, seed: 0.62) * 0.02 * tailEnvelope(p, sharpness: 0.9)
            return sample * lift * tailEnvelope(p, sharpness: 1.15) + halo
        }
    }

    private func lifeGain(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.26, fmt: fmt) { t, p in
            let rise = 540.0 + 520.0 * p
            let body = shimmer(rise, t, amount: 0.01) * 0.08
            let sparkle = sine(rise * 1.98, t) * 0.04 * max(0, p - 0.08)
            let whisper = noise(t, seed: 0.13) * 0.03 * tailEnvelope(p, sharpness: 1.4)
            let lowBed = tri(180.0 + 24.0 * p, t) * 0.03 * Foundation.exp(-t * 10.0)
            return (body + sparkle + lowBed) * tailEnvelope(p, sharpness: 1.45) + whisper
        }
    }

    private func lifeLoss(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.19, fmt: fmt) { t, p in
            let scrape = noise(t, seed: 0.84) * (0.12 + 0.05 * Foundation.sin(t * 260.0)) * Foundation.exp(-t * 19.0)
            let body = tri(360.0 - 160.0 * p, t) * Foundation.exp(-t * 14.0) * 0.09
            let undertow = sine(120.0 - 18.0 * p, t) * Foundation.exp(-t * 9.0) * 0.05
            return scrape + body + undertow
        }
    }

    private func priorityRelease(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.16, fmt: fmt) { t, p in
            let shed = shimmer(860.0 - 260.0 * p, t, amount: 0.007) * 0.07
            let ring = sine(520.0, t) * Foundation.exp(-t * 16.0) * 0.04
            let dust = noise(t, seed: 0.44) * 0.03 * strikeEnvelope(t, attack: 0.001, decay: 24.0)
            return (shed + ring) * tailEnvelope(p, sharpness: 1.4) + dust
        }
    }

    private func startSigil(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.62, fmt: fmt) { t, p in
            let base = 140.0 + 42.0 * min(p / 0.28, 1.0)
            let mid = 320.0 + 160.0 * p
            let high = 760.0 + 260.0 * max(0, p - 0.18)
            let swell = min(p / 0.2, 1.0)
            let low = tri(base, t) * 0.08
            let voice = shimmer(mid, t, amount: 0.005) * 0.08
            let sigil = sine(high, t) * 0.035 * max(0, p - 0.1)
            let ember = noise(t, seed: 0.57) * 0.02 * tailEnvelope(p, sharpness: 1.1)
            return (low + voice + sigil) * swell * tailEnvelope(p, sharpness: 1.0) + ember
        }
    }

    private func undoStep(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.14, fmt: fmt) { t, p in
            let reverse = tri(720.0 - 240.0 * min(p / 0.55, 1.0), t) * 0.07
            let settle = sine(420.0 + 70.0 * max(0, p - 0.55), t) * 0.04
            let transient = noise(t, seed: 0.92) * strikeEnvelope(t, attack: 0.001, decay: 30.0) * 0.08
            return (reverse + settle) * tailEnvelope(p, sharpness: 1.9) + transient
        }
    }

    private func commandOpen(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.24, fmt: fmt) { t, p in
            let lock = tri(220.0 + 90.0 * p, t) * 0.06
            let lift = shimmer(420.0 + 260.0 * p, t, amount: 0.006) * 0.06
            let glint = sine(980.0 + 340.0 * p, t) * 0.025
            let scrape = noise(t, seed: 0.28) * 0.04 * strikeEnvelope(t, attack: 0.001, decay: 18.0)
            return (lock + lift + glint) * tailEnvelope(p, sharpness: 1.25) + scrape
        }
    }

    private func commandClose(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        renderBuffer(duration: 0.2, fmt: fmt) { t, p in
            let settle = tri(460.0 - 120.0 * p, t) * 0.06
            let latch = sine(290.0 - 40.0 * p, t) * Foundation.exp(-t * 12.0) * 0.05
            let dust = noise(t, seed: 0.73) * 0.035 * strikeEnvelope(t, attack: 0.001, decay: 20.0)
            return (settle + latch) * tailEnvelope(p, sharpness: 1.45) + dust
        }
    }
}

// MARK: - LiveSoundPlayer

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
