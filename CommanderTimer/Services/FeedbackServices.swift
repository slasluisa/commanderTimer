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
