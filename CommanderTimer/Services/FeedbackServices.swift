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
        engine.mainMixerNode.outputVolume = 0.5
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

    private func tone(freq: Double, dur: Double, vol: Float, fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let frameCount = AVAudioFrameCount(rate * dur)
        let buffer = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        let samples = buffer.floatChannelData![0]
        for index in 0..<Int(frameCount) {
            let time = Double(index) / rate
            let envelope = Float(min(1, min(time / 0.002, (dur - time) / 0.002)))
            samples[index] = sin(Float(2 * .pi * freq * time)) * vol * envelope
        }
        return buffer
    }

    private func chime(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.24
        let frameCount = AVAudioFrameCount(rate * dur)
        let buffer = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        let samples = buffer.floatChannelData![0]
        let midpoint = Int(frameCount) / 2
        for index in 0..<Int(frameCount) {
            let time = Double(index) / rate
            let frequency: Double = index < midpoint ? 880 : 1100
            let localTime = index < midpoint ? time : time - Double(midpoint) / rate
            let halfDuration = dur / 2
            let envelope = Float(min(1, min(localTime / 0.003, (halfDuration - localTime) / 0.01)))
            samples[index] = sin(Float(2 * .pi * frequency * time)) * 0.15 * envelope
        }
        return buffer
    }

    private func rattle(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.08
        let frameCount = AVAudioFrameCount(rate * dur)
        let buffer = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        let samples = buffer.floatChannelData![0]
        for index in 0..<Int(frameCount) {
            let time = Double(index) / rate
            let envelope = Float(min(1, min(time / 0.002, (dur - time) / 0.002)))
            let frequency = 600 + 800 * sin(time * 40)
            samples[index] = sin(Float(2 * .pi * frequency * time)) * 0.12 * envelope
        }
        return buffer
    }

    /// Frequency sweep: descending then ascending tone for turn handoff.
    private func sweep(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.35
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let freq: Double
            if progress < 0.4 {
                freq = 600 - 300 * (progress / 0.4)
            } else {
                freq = 300 + 600 * ((progress - 0.4) / 0.6)
            }
            let envelope = Float(min(t / 0.005, max(0, 1 - (t - dur + 0.02) / 0.02)))
            data[i] = sin(Float(2.0 * .pi * freq * t)) * 0.12 * envelope
        }
        return buf
    }

    /// Low-frequency impact with resonance for massive damage.
    private func impact(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.25
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let freq = 80.0 + 40.0 * exp(-t * 8.0)
            let envelope = Float(exp(-t * 6.0))
            data[i] = sin(Float(2.0 * .pi * freq * t)) * 0.22 * envelope
        }
        return buf
    }

    /// Sharp percussive snap for priority grab.
    private func snap(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.08
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let freq = 1800.0 * exp(-t * 20.0)
            let envelope = Float(exp(-t * 30.0))
            data[i] = sin(Float(2.0 * .pi * freq * t)) * 0.18 * envelope
        }
        return buf
    }

    /// Rising harmonic chord for victory.
    private func chord(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.6
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let base = 440.0 + 220.0 * progress
            let third = base * 1.25
            let fifth = base * 1.5
            let attack = Float(min(t / 0.01, 1.0))
            let release = Float(max(0, 1.0 - (t - dur + 0.1) / 0.1))
            let envelope = attack * release
            let sample = sin(Float(2.0 * .pi * base * t)) * 0.08
                       + sin(Float(2.0 * .pi * third * t)) * 0.06
                       + sin(Float(2.0 * .pi * fifth * t)) * 0.05
            data[i] = sample * envelope
        }
        return buf
    }

    private func lifeGain(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.22
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let base = 760.0 + 420.0 * progress
            let shimmer = base * 1.5
            let attack = Float(min(t / 0.008, 1.0))
            let release = Float(max(0, 1.0 - progress))
            let envelope = attack * release
            let sample = sin(Float(2.0 * .pi * base * t)) * 0.10
                + sin(Float(2.0 * .pi * shimmer * t)) * 0.05
            data[i] = sample * envelope
        }
        return buf
    }

    private func lifeLoss(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.16
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let base = 520.0 - 260.0 * progress
            let grit = 0.6 + 0.4 * sin(t * 120.0)
            let envelope = Float(exp(-t * 16.0))
            let sample = sin(Float(2.0 * .pi * base * t)) * 0.13
                + sin(Float(2.0 * .pi * base * 0.5 * t)) * 0.05 * Float(grit)
            data[i] = sample * envelope
        }
        return buf
    }

    private func priorityRelease(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.12
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let base = 950.0 - 360.0 * progress
            let envelope = Float(exp(-t * 20.0))
            let sample = sin(Float(2.0 * .pi * base * t)) * 0.10
                + sin(Float(2.0 * .pi * base * 1.33 * t)) * 0.04
            data[i] = sample * envelope
        }
        return buf
    }

    private func startSigil(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.52
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let low = 180.0 + 60.0 * min(progress / 0.25, 1.0)
            let mid = 420.0 + 120.0 * progress
            let high = 760.0 + 240.0 * max(0, (progress - 0.2) / 0.8)
            let attack = Float(min(t / 0.02, 1.0))
            let release = Float(max(0, 1.0 - max(0, t - dur + 0.14) / 0.14))
            let envelope = attack * release
            let sample = sin(Float(2.0 * .pi * low * t)) * 0.08
                + sin(Float(2.0 * .pi * mid * t)) * 0.07
                + sin(Float(2.0 * .pi * high * t)) * 0.04
            data[i] = sample * envelope
        }
        return buf
    }

    private func undoStep(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.11
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let base = progress < 0.5 ? 780.0 - 260.0 * (progress / 0.5) : 520.0 + 90.0 * ((progress - 0.5) / 0.5)
            let envelope = Float(exp(-t * 22.0))
            data[i] = sin(Float(2.0 * .pi * base * t)) * 0.11 * envelope
        }
        return buf
    }

    private func commandOpen(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.2
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let base = 340.0 + 280.0 * progress
            let overtone = base * 1.5
            let envelope = Float(min(t / 0.01, max(0, 1.0 - (t - dur + 0.04) / 0.04)))
            let sample = sin(Float(2.0 * .pi * base * t)) * 0.08
                + sin(Float(2.0 * .pi * overtone * t)) * 0.05
            data[i] = sample * envelope
        }
        return buf
    }

    private func commandClose(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.16
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            let base = 620.0 - 220.0 * progress
            let envelope = Float(exp(-t * 18.0))
            let sample = sin(Float(2.0 * .pi * base * t)) * 0.09
                + sin(Float(2.0 * .pi * base * 0.5 * t)) * 0.04
            data[i] = sample * envelope
        }
        return buf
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
