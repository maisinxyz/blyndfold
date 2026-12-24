import AVFAudio
import Combine

/// Plays the app's sounds. All of them are read or made when it is created, so a right answer never waits.
@MainActor
final class SoundPlayer: SoundPlaying {
    private let mostInARow = FeltSettings().climb.count
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    // Nil until the first sound, and after iOS took the sound away. The next sound makes a new one.
    private var playing: (engine: AVAudioEngine, node: AVAudioPlayerNode)?
    private var watching: Set<AnyCancellable> = []

    init() {
        for sound in [Sound.answerNow, .gotIt, .right(inARow: 1), .wrong, .pause, .playAgain, .setFinished] {
            buffers[sound] = Self.read(sound.file)
        }
        for n in 2...mostInARow {
            buffers[.right(inARow: n)] = Self.buffer(FeltSound.right(inARow: n))
        }
        AudioSession.losses.sink { [weak self] in self?.dropEngine() }.store(in: &watching)
        // Other headphones can want another kind of sound. The engine has stopped itself by now.
        NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange)
            .receive(on: DispatchQueue.main)  // letting go of an engine inside its own message can hang the app
            .sink { [weak self] message in
                if message.object as? AVAudioEngine === self?.playing?.engine { self?.dropEngine() }
            }
            .store(in: &watching)
    }

    func play(_ sound: Sound) {
        var sound = sound
        if case .right(let n) = sound { sound = .right(inARow: min(max(n, 1), mostInARow)) }
        guard let buffer = buffers[sound] else { return }  // a missing file is in the log already
        if playing?.engine.isRunning != true { startEngine(buffer.format) }
        guard let node = playing?.node else { return }
        node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        node.play()
    }

    func stop() { playing?.node.stop() }

    private func startEngine(_ format: AVAudioFormat) {
        dropEngine()
        guard AudioSession.activate() else { return }
        let engine = AVAudioEngine()
        let node = AVAudioPlayerNode()
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
            playing = (engine, node)
        } catch {
            AudioSession.log.error("Could not start the sounds: \(error.localizedDescription)")
        }
    }

    private func dropEngine() {
        playing?.engine.stop()
        playing = nil
    }

    private static func read(_ name: String) -> AVAudioPCMBuffer? {
        guard let url = AppFiles.url(name, ext: "wav") else {
            AudioSession.log.error("\(name).wav is missing")
            return nil
        }
        do {
            let file = try AVAudioFile(forReading: url)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else { return nil }
            try file.read(into: buffer)
            return buffer
        } catch {
            AudioSession.log.error("Could not read \(name).wav: \(error.localizedDescription)")
            return nil
        }
    }

    /// The same format as the files: one channel, 44,100 samples a second.
    private static func buffer(_ samples: [Float]) -> AVAudioPCMBuffer? {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: FeltSettings().sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        channel.update(from: samples, count: samples.count)
        buffer.frameLength = buffer.frameCapacity
        return buffer
    }
}
