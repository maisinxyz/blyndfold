/// The voice of a study session: Phonon's, and Apple's for every text that Phonon cannot read, such as while it
/// still loads. When other headphones cut Phonon off, it first tries once more itself. Keeps the promises of `Speaking`.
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
        if !now.isIdle { stop() }  // between two texts it would throw the prepared one away
        let reading = Reading()
        now.start(reading, whenDone: whenDone)
        begin(text, in: ear, for: reading, mayReadAgain: true)
    }

    private func begin(_ text: String, in ear: Ear, for reading: Reading, mayReadAgain: Bool) {
        phonon.speak(text, in: ear) { [self] wasStopped in
            guard now.isReading(reading) else { return }  // stopped, or a new text began
            guard phonon.couldNotRead else {
                now.end(wasStopped: wasStopped)
                return
            }
            // Only once, or headphones that keep changing would make it begin again and again.
            if phonon.canReadAgain, mayReadAgain { return begin(text, in: ear, for: reading, mayReadAgain: false) }
            // From the start too. In a call Apple's voice cannot start either, so that still counts as cut off.
            apple.speak(text, in: ear) { [self] in
                if now.isReading(reading) { now.end(wasStopped: $0) }
            }
        }
    }

    /// While Apple's voice reads, Phonon reads nothing and ignores it.
    func prepare(_ text: String, pause: Double) { phonon.prepare(text, pause: pause) }

    func stop() {
        now.end(wasStopped: true)
        // Also when nothing is read: Phonon can have the next text prepared.
        phonon.stop()
        apple.stop()
    }
}
