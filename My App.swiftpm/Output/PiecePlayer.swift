import AVFAudio
import Combine
import PhononTTS

/// Plays the pieces of the Phonon voice in one ear or both, slower or faster with the same pitch.
@MainActor
final class PiecePlayer: PiecePlaying {
    // Stereo, so an ear is chosen by leaving the other channel empty.
    private static let format = AVAudioFormat(standardFormatWithSampleRate: Phonon.sampleRate, channels: 2)!  // never nil: a plain stereo format
    var onLost: (_ isCutOff: Bool) -> Void = { _ in }
    private var ear = Ear.both
    private var hadHeadphones = false  // when the text began
    // Nil until the first text, after a rest, and after iOS took the sound away. The next text makes a new one.
    private var playing: (engine: AVAudioEngine, node: AVAudioPlayerNode, stretch: AVAudioUnitTimePitch)?
    private var watching: Set<AnyCancellable> = []

    init() {
        AudioSession.losses.sink { [weak self] in self?.lose(isCutOff: true) }.store(in: &watching)
        // Other headphones can want another kind of sound. The engine has stopped itself by now.
        NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange)
            .receive(on: DispatchQueue.main)  // letting go of an engine inside its own message can hang the app
            .sink { [weak self] message in
                guard let self, let engine = message.object as? AVAudioEngine, engine === playing?.engine else { return }
                // This can come before the news that the headphones are gone, and the voice never jumps to the speaker.
                lose(isCutOff: hadHeadphones && !AudioSession.hasHeadphones)
            }
            .store(in: &watching)
    }

    func start(in ear: Ear, rate: Float) -> Bool {
        if playing?.engine.isRunning != true { startEngine() }
        guard let playing else { return false }
        hadHeadphones = AudioSession.hasHeadphones
        self.ear = hadHeadphones ? ear : .both  // without headphones there are no ears
        playing.stretch.rate = rate
        playing.stretch.bypass = rate == 1  // the voice as it was made
        playing.node.play()
        return true
    }

    func add(_ samples: [Float], whenHeard: (@MainActor @Sendable () -> Void)?) {
        guard let node = playing?.node, let buffer = buffer(of: samples) else { return }
        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { _ in
            if let whenHeard { DispatchQueue.main.async { whenHeard() } }
        }
    }

    func stop() {
        playing?.node.stop()
        playing?.stretch.reset()  // or the bit it still holds would be heard with the next text
    }

    /// As SoundPlayer.stop(): an engine that is kept goes on running in silence and costs battery.
    func rest() { dropEngine() }

    private func buffer(of samples: [Float]) -> AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: Self.format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channels = buffer.floatChannelData else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        for (channel, other) in [(0, Ear.right), (1, Ear.left)] {
            if ear == other {
                channels[channel].update(repeating: 0, count: samples.count)
            } else {
                channels[channel].update(from: samples, count: samples.count)
            }
        }
        return buffer
    }

    private func startEngine() {
        dropEngine()
        guard AudioSession.activate() else { return }
        let engine = AVAudioEngine(), node = AVAudioPlayerNode(), stretch = AVAudioUnitTimePitch()
        stretch.overlap = PhononSettings().overlap
        engine.attach(node)
        engine.attach(stretch)
        engine.connect(node, to: stretch, format: Self.format)
        engine.connect(stretch, to: engine.mainMixerNode, format: Self.format)
        do {
            try engine.start()
            playing = (engine, node, stretch)
        } catch {
            AudioSession.log.error("Could not start the voice: \(error.localizedDescription)")
        }
    }

    private func lose(isCutOff: Bool) {
        onLost(isCutOff)
        dropEngine()
    }

    private func dropEngine() {
        playing?.engine.stop()
        playing = nil
    }
}
