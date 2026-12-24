/// What the session engine says to the voice, the sounds and the vibration (engineering-spec 4.2).
/// Protocols, so a fake can stand in during tests. None of them decides when to play.

@MainActor
protocol Speaking: AnyObject {
    var speed: VoiceSpeed { get set }  // counts from the next text on
    /// A new text stops the one before it.
    /// `whenDone` is always called once, and never before this returns. It hears true if the voice was cut off: by stop(),
    /// by a new text, or by iOS (a call, Siri, headphones lost, the app left). Without any voice it hears false at once.
    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void)
    func stop()
}

@MainActor
protocol SoundPlaying: AnyObject {
    /// A new sound takes the place of the one that plays.
    func play(_ sound: Sound)
    func stop()
}

@MainActor
protocol Vibrating: AnyObject {
    var isOn: Bool { get set }
    /// The first right answer is 1.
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

    /// The name of its file in Resources. Only the first right answer plays the file, the next ones are made in code.
    var file: String {
        switch self {
        case .answerNow: "answer-now"
        case .gotIt: "got-it"
        case .right: "right"
        case .wrong: "wrong"
        case .pause: "pause"
        case .playAgain: "play-again"
        case .setFinished: "set-finished"
        }
    }
}
