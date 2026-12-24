import AVFAudio
import Combine

/// Every tunable number for the voice. 0 is the slowest iOS can do, 0.5 is Apple's normal speed, 1 the fastest ([P]).
struct SpeakerSettings {
    var slow: Float = 0.42
    var normal = AVSpeechUtteranceDefaultSpeechRate
    var fast: Float = 0.56
}

/// Reads text aloud with a voice that is on the device.
@MainActor
final class Speaker: NSObject, Speaking {
    var speed = VoiceSpeed.normal
    private let settings = SpeakerSettings()
    private var synthesizer = AVSpeechSynthesizer()
    private var voice = Speaker.findVoice()
    private let now = NowReading<AVSpeechUtterance>()
    private var watching: Set<AnyCancellable> = []

    override init() {
        super.init()
        synthesizer.delegate = self
        AudioSession.losses.sink { [weak self] in self?.startOver() }.store(in: &watching)
        NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.voice = Speaker.findVoice() }
            .store(in: &watching)
    }

    /// The name of the voice in use, or nil if the device has none.
    var voiceName: String? {
        get async { await voice.value?.name }
    }

    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void) {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = switch speed {
        case .slow: settings.slow
        case .normal: settings.normal
        case .fast: settings.fast
        }
        now.start(utterance, whenDone: whenDone)
        Task {
            let voice = await voice.value
            guard now.isReading(utterance) else { return }  // stopped while waiting
            // Nothing to say it with, or nothing to say: go on as if it was read, or the session would wait for ever.
            guard let voice, text.contains(where: { !$0.isWhitespace }) else {
                return finish(utterance, wasStopped: false)
            }
            // iOS says no, such as during a call. Nobody heard the text, so it counts as cut off.
            guard AudioSession.activate() else { return finish(utterance, wasStopped: true) }
            utterance.voice = voice
            synthesizer.outputChannels = channels(for: ear)  // after activate(): before it iOS lists no channels
            synthesizer.speak(utterance)
        }
    }

    func stop() {
        // Ended first, so what iOS says about it later is ignored.
        if now.end(wasStopped: true) { synthesizer.stopSpeaking(at: .immediate) }
    }

    /// A voice that was interrupted can stay stuck, so the next text gets a new one.
    private func startOver() {
        stop()
        synthesizer = AVSpeechSynthesizer()
        synthesizer.delegate = self
    }

    private func finish(_ utterance: AVSpeechUtterance, wasStopped: Bool) {
        if now.isReading(utterance) { now.end(wasStopped: wasStopped) }
    }

    /// Nil is both ears. Without headphones there are no ears, and with one channel there is nothing to choose.
    private func channels(for ear: Ear) -> [AVAudioSessionChannelDescription]? {
        guard ear != .both, let output = AVAudioSession.sharedInstance().currentRoute.outputs.first, output.portType != .builtInSpeaker,
              let channels = output.channels, channels.count == 2 else { return nil }
        let labels = ear == .left ? [kAudioChannelLabel_Left, kAudioChannelLabel_HeadphonesLeft]
                                  : [kAudioChannelLabel_Right, kAudioChannelLabel_HeadphonesRight]
        // Without labels: left comes first, as in nearly all stereo sound.
        return [channels.first { labels.contains($0.channelLabel) } ?? channels[ear == .left ? 0 : 1]]
    }

    /// Not on the main thread: asking iOS for its voices can take half a second.
    private static func findVoice() -> Task<AVSpeechSynthesisVoice?, Never> {
        Task.detached {
            let region = AVSpeechSynthesisVoice.currentLanguageCode()
            let usual = [region, "en-US"].compactMap { AVSpeechSynthesisVoice(language: $0)?.identifier }
            let choices = AVSpeechSynthesisVoice.speechVoices().map {
                VoiceChoice(id: $0.identifier, language: $0.language, quality: $0.quality.rawValue, isUsual: usual.contains($0.identifier),
                            isNoveltyOrPersonal: !$0.voiceTraits.isDisjoint(with: [.isNoveltyVoice, .isPersonalVoice]))
            }
            return VoiceChoice.best(of: choices, region: region).flatMap { AVSpeechSynthesisVoice(identifier: $0.id) }
        }
    }
}

extension Speaker: AVSpeechSynthesizerDelegate {
    // iOS may call these on any thread. The unsafe word is all right: the utterance is only compared, never read or changed.
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        nonisolated(unsafe) let utterance = utterance
        DispatchQueue.main.async { self.finish(utterance, wasStopped: false) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        nonisolated(unsafe) let utterance = utterance
        DispatchQueue.main.async { self.finish(utterance, wasStopped: true) }
    }
}
