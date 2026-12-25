/// The voice of a study session: Phonon's, and Apple's for every text that Phonon cannot read, such as while it
/// still loads. Keeps the promises of `Speaking`.
@MainActor
final class SessionVoice: Speaking {
    private final class Reading {}

    var speed = VoiceSpeed.normal {
        didSet {
            apple.speed = speed
            phonon.speed = speed
        }
    }
    private let apple: any Speaking
    private let phonon: PhononVoice
    // Of its own, because one text can go to both voices and still reports once.
    private let now = NowReading<Reading>()

    init(apple: any Speaking, phonon: PhononVoice) {
        self.apple = apple
        self.phonon = phonon
    }

    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void) {
        stop()
        let reading = Reading()
        now.start(reading, whenDone: whenDone)
        phonon.speak(text, in: ear) { [self] wasStopped in
            guard now.isReading(reading) else { return }  // stopped, or a new text began
            // From the start again. In a call Apple's voice cannot start either, so that still counts as cut off.
            guard phonon.couldNotRead else {
                now.end(wasStopped: wasStopped)
                return
            }
            apple.speak(text, in: ear) { [self] in
                if now.isReading(reading) { now.end(wasStopped: $0) }
            }
        }
    }

    func stop() {
        guard now.end(wasStopped: true) else { return }
        phonon.stop()
        apple.stop()
    }
}
