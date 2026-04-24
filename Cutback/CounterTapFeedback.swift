import AVFoundation
import UIKit

@MainActor
final class CounterTapFeedback {
    static let shared = CounterTapFeedback()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private let impactGenerator = UIImpactFeedbackGenerator(style: .light)
    private lazy var toneBuffer = Self.makeToneBuffer(format: format)

    private init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.55
        configureAudioSession()
        startEngineIfNeeded()
        impactGenerator.prepare()
    }

    func play() {
        impactGenerator.impactOccurred(intensity: 0.9)
        impactGenerator.prepare()

        startEngineIfNeeded()
        player.stop()
        player.scheduleBuffer(toneBuffer, at: nil, options: .interrupts)
        player.play()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true, options: [])
    }

    private func startEngineIfNeeded() {
        guard !engine.isRunning else { return }
        try? engine.start()
    }

    private static func makeToneBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sampleRate = format.sampleRate
        let duration = 0.065
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let samples = buffer.floatChannelData![0]
        let frequency = 1_280.0

        for frame in 0..<Int(frameCount) {
            let time = Double(frame) / sampleRate
            let progress = Double(frame) / Double(max(Int(frameCount) - 1, 1))
            let envelope = sin(.pi * progress)
            let sample = sin(2 * .pi * frequency * time) * envelope * 0.18
            samples[frame] = Float(sample)
        }

        return buffer
    }
}
