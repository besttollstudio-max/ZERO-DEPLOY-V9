import Foundation
import AVFoundation
import UIKit

final class SoundFXManager {
    static let shared = SoundFXManager()

    var isMuted: Bool = false
    private var clickPlayer: AVAudioPlayer?
    private var confirmPlayer: AVAudioPlayer?
    private var backPlayer: AVAudioPlayer?

    private init() {
        configureAudioSession()
        clickPlayer = makeTonePlayer(frequencies: [660, 880], durationPerStep: 0.032, volume: 0.25)
        confirmPlayer = makeTonePlayer(frequencies: [523, 659, 784, 1046], durationPerStep: 0.055, volume: 0.28)
        backPlayer = makeTonePlayer(frequencies: [520, 380], durationPerStep: 0.04, volume: 0.22)
    }

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Keep silent gracefully
        }
    }

    func playClick() {
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.impactOccurred()
        guard !isMuted else { return }
        clickPlayer?.currentTime = 0
        clickPlayer?.play()
    }

    func playConfirm() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        guard !isMuted else { return }
        confirmPlayer?.currentTime = 0
        confirmPlayer?.play()
    }

    func playBack() {
        let impact = UIImpactFeedbackGenerator(style: .soft)
        impact.impactOccurred()
        guard !isMuted else { return }
        backPlayer?.currentTime = 0
        backPlayer?.play()
    }

    private func makeTonePlayer(frequencies: [Double], durationPerStep: Double, volume: Float) -> AVAudioPlayer? {
        let sampleRate: Int = 22050
        let samplesPerStep = Int(Double(sampleRate) * durationPerStep)
        let totalSamples = samplesPerStep * frequencies.count
        var pcm = Data(capacity: 44 + totalSamples * 2)

        func appendUInt32(_ value: UInt32) {
            var v = value.littleEndian
            pcm.append(Data(bytes: &v, count: 4))
        }
        func appendUInt16(_ value: UInt16) {
            var v = value.littleEndian
            pcm.append(Data(bytes: &v, count: 2))
        }

        let dataSize = UInt32(totalSamples * 2)
        pcm.append("RIFF".data(using: .ascii)!)
        appendUInt32(36 + dataSize)
        pcm.append("WAVE".data(using: .ascii)!)
        pcm.append("fmt ".data(using: .ascii)!)
        appendUInt32(16)
        appendUInt16(1)
        appendUInt16(1)
        appendUInt32(UInt32(sampleRate))
        appendUInt32(UInt32(sampleRate * 2))
        appendUInt16(2)
        appendUInt16(16)
        pcm.append("data".data(using: .ascii)!)
        appendUInt32(dataSize)

        for freq in frequencies {
            for i in 0..<samplesPerStep {
                let t = Double(i) / Double(sampleRate)
                let env = min(1.0, Double(i) / 80.0) * max(0.0, 1.0 - Double(i) / Double(samplesPerStep))
                let wave = sin(2.0 * Double.pi * freq * t) * 0.65 + (sin(4.0 * Double.pi * freq * t) > 0 ? 0.25 : -0.25)
                let sample = Int16(max(-1.0, min(1.0, wave * env * 0.7)) * 32767.0)
                var s = sample.littleEndian
                pcm.append(Data(bytes: &s, count: 2))
            }
        }

        do {
            let player = try AVAudioPlayer(data: pcm)
            player.volume = volume
            player.prepareToPlay()
            return player
        } catch {
            return nil
        }
    }
}
