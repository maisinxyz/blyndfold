/// What the session engine says to the voice, the sounds and the vibration (engineering-spec 4.2).
/// Protocols, so a fake can stand in during tests. None of them decides when to play.

@MainActor
protocol Speaking: AnyObject {
    var speed: VoiceSpeed { get set }  // counts from the next text on
    /// A new text stops the one before it.
    /// `whenDone` is always called exactly once, a moment later: never before speak() or stop() returns. So it can still
    /// come after the next question began, and the engine must ignore one that belongs to an old question.
    /// It hears true if the voice was cut off or could not start: by stop(), by a new text, or by iOS (a call, Siri,
    /// headphones lost, the app left). It hears false if the text was read, was blank, or the device has no voice.
    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void)
    /// Only a hint, right after speak(): this text probably follows the one being read, with this many seconds between
    /// the speech of the two. It is read only when speak() asks for it. stop() and any other text make it forgotten.
    func prepare(_ text: String, pause: Double)
    func stop()
}

extension Speaking {
    func prepare(_ text: String, pause: Double) {}  // a voice that needs no head start keeps its own timing
}

@MainActor
protocol SoundPlaying: AnyObject {
    /// A new sound takes the place of the one that plays.
    func play(_ sound: Sound)
    /// In seconds, such as to wait until the finale has ended. 0 if the sound is missing.
    func length(of sound: Sound) -> Double
    func stop()
}

@MainActor
protocol Vibrating: AnyObject {
    var isOn: Bool { get set }
    /// The first right answer is 1. The fifth is the finale, the sixth starts again (RightStep).
    func right(inARow: Int)
    func wrong()
    func stop()
}

enum VoiceSpeed: String, Codable {
    case slow, normal, fast
}

enum Ear {
    case left, right, both
}

/// The sounds of the core (ui-spec 6).
enum Sound: Hashable {
    case answerNow, gotIt, wrong, pause, playAgain, setFinished
    case right(inARow: Int)  // the first one is 1. The caller counts, not the player

    /// The name of its file in Resources.
    var file: String {
        switch self {
        case .answerNow: "answer-now"
        case .gotIt: "got-it"
        case .right(let inARow): "right-\(RightStep.step(inARow: inARow))"
        case .wrong: "wrong"
        case .pause: "pause"
        case .playAgain: "play-again"
        case .setFinished: "set-finished"
        }
    }
}
