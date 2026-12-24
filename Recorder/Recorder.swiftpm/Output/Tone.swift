import AVFAudio
import Combine

/// A soft tone that goes on until it is stopped. It keeps the app playing, and in T-06 it comes from one side in spatial audio.
@MainActor
final class Tone {
    enum Place { case silent, middle, spatialLeft, spatialRight }

    var onEvent: (String) -> Void = { _ in }
    private let engine = AVAudioEngine(), player = AVAudioPlayerNode(), room = AVAudioEnvironmentNode()
    private let buffer: AVAudioPCMBuffer
    private var isOn = false
    private var watching: Set<AnyCancellable> = []

    init(hz: Double, level: Float) {
        // One second. Whole waves, so it repeats without a click. Mono, because only mono can be placed in the room.
        let rate = 48000.0
        let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
        buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate))!
        buffer.frameLength = buffer.frameCapacity
        for i in 0..<Int(rate) { buffer.floatChannelData![0][i] = level * Float(sin(2 * .pi * hz * Double(i) / rate)) }
        engine.attach(player)
        engine.attach(room)
        engine.connect(player, to: room, format: format)
        engine.connect(room, to: engine.mainMixerNode, format: AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2))

        // iOS stops the engine when the sound goes elsewhere or a call ends. The tests need it to go on.
        let changed = NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange, object: engine)
        let over = NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .filter { $0.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.ended.rawValue }
        changed.merge(with: over).receive(on: DispatchQueue.main).sink { [weak self] _ in
            MainActor.assumeIsolated { self?.goOn() }
        }.store(in: &watching)
    }

    func start(_ place: Place) throws {
        player.volume = place == .silent ? 0 : 1
        player.renderingAlgorithm = place == .spatialLeft || place == .spatialRight ? .HRTFHQ : .equalPowerPanning
        player.position = switch place {
        case .silent, .middle: AVAudio3DPoint(x: 0, y: 0, z: -1)
        case .spatialLeft: AVAudio3DPoint(x: -1, y: 0, z: 0)
        case .spatialRight: AVAudio3DPoint(x: 1, y: 0, z: 0)
        }
        isOn = true
        try play()
    }

    func stop() {
        isOn = false
        player.stop()
        engine.stop()
    }

    private func play() throws {
        if !engine.isRunning { try engine.start() }
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        player.play()
    }

    private func goOn() {
        guard isOn else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            try play()
        } catch {
            onEvent("the tone could not go on: \(error.localizedDescription)")
        }
    }
}
