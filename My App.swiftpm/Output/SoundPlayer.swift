import AVFAudio
import Combine

/// Plays the app's sounds. All of them are read when it is created, so a right answer never waits.
@MainActor
final class SoundPlayer: SoundPlaying {
    // One format for all, so any sound can follow any other without a restart.
    private static let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!  // never nil: a plain stereo format
    private let buffers: [String: AVAudioPCMBuffer]  // by the name of the file
    // Nil until the first sound, after a stop, and after iOS took the sound away. The next sound makes a new one.
    private var playing: (engine: AVAudioEngine, node: AVAudioPlayerNode)?
    private let clock = LiveClock()
    private var restTimer: (any SessionTimer)?  // after a sound, such as on the pause page
    private var watching: Set<AnyCancellable> = []

    init() {
        let sounds = [Sound.answerNow, .gotIt, .wrong, .pause, .playAgain, .setFinished] + (1...RightStep.count).map { .right(inARow: $0) }
        buffers = Dictionary(uniqueKeysWithValues: sounds.compactMap { sound in Self.read(sound.file).map { (sound.file, $0) } })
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
        guard let buffer = buffers[sound.file] else { return }  // a missing file is in the log already
        if playing?.engine.isRunning != true { startEngine() }
        guard let node = playing?.node else { return }
        node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        node.play()
        restTimer?.cancel()
        restTimer = clock.after(length(of: sound) + PhononSettings().restAfter) { [weak self] in self?.dropEngine() }
    }

    func length(of sound: Sound) -> Double {
        buffers[sound.file].map { Double($0.frameLength) / Self.format.sampleRate } ?? 0
    }

    /// An engine that is kept goes on running in silence and costs battery. The next sound makes a new one.
    /// The app's audio session stays on (D-90).
    func stop() { dropEngine() }

    private func startEngine() {
        dropEngine()
        guard AudioSession.activate() else { return }
        let engine = AVAudioEngine()
        let node = AVAudioPlayerNode()
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: Self.format)
        do {
            try engine.start()
            playing = (engine, node)
        } catch {
            AudioSession.log.error("Could not start the sounds: \(error.localizedDescription)")
        }
    }

    private func dropEngine() {
        restTimer?.cancel()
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
            guard file.processingFormat.sampleRate == format.sampleRate, file.processingFormat.channelCount <= 2,
                  let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else {
                AudioSession.log.error("\(name).wav is not mono or stereo at \(format.sampleRate) samples a second")
                return nil
            }
            try file.read(into: buffer)
            return stereo(buffer)
        } catch {
            AudioSession.log.error("Could not read \(name).wav: \(error.localizedDescription)")
            return nil
        }
    }

    /// The right answers are stereo, the other files have one channel. That one goes to both ears, as loud as in the file.
    private static func stereo(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard buffer.format.channelCount == 1 else { return buffer }
        guard let both = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: buffer.frameLength),
              let from = buffer.floatChannelData?[0], let to = both.floatChannelData else { return nil }
        for ear in 0..<2 { to[ear].update(from: from, count: Int(buffer.frameLength)) }
        both.frameLength = buffer.frameLength
        return both
    }
}
