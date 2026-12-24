import Observation

/// The voice of a study session: Apple's, or Phonon's while its switch is on. Keeps the promises of `Speaking`.
/// shortcut: goes or stays with the voice test page. Without it the session takes `Speaker` again.
@MainActor @Observable
final class SessionVoice: Speaking {
    private final class Reading {}

    var speed = VoiceSpeed.normal {
        didSet {
            apple.speed = speed
            phonon.speed = speed
        }
    }
    /// Until the app is closed. A change stops the text that is being read.
    var usesPhonon = false { didSet { if usesPhonon != oldValue { stop() } } }
    @ObservationIgnored private let apple: any Speaking
    @ObservationIgnored private let phonon: PhononVoice
    // Of its own, because one text can go to both voices and still reports once.
    @ObservationIgnored private let now = NowReading<Reading>()

    init(apple: any Speaking, phonon: PhononVoice) {
        self.apple = apple
        self.phonon = phonon
    }

    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void) {
        stop()
        let reading = Reading()
        now.start(reading, whenDone: whenDone)
        let readWithApple = { [self] in
            apple.speak(text, in: ear) { [self] in
                if now.isReading(reading) { now.end(wasStopped: $0) }
            }
        }
        guard usesPhonon else { return readWithApple() }
        phonon.speak(text, in: ear) { [self] wasStopped in
            guard now.isReading(reading) else { return }  // stopped, or a new text began
            // From the start again. In a call Apple's voice cannot start either, so that still counts as cut off.
            if phonon.couldNotRead { readWithApple() } else { now.end(wasStopped: wasStopped) }
        }
    }

    func stop() {
        guard now.end(wasStopped: true) else { return }
        phonon.stop()
        apple.stop()
    }
}
