import Foundation

/// How clear a movement must be (engineering-spec 4.5, [P]).
enum Strictness: String, Codable {
    case relaxed, normal, strict

    /// Every movement limit is multiplied by this.
    var limitsFactor: Double {
        switch self {
        case .relaxed: 0.8
        case .normal: 1
        case .strict: 1.25
        }
    }

    /// An answer with a confidence under this is checked first. Touch is never checked.
    var cutOff: Double {
        switch self {
        case .relaxed: 0.1
        case .normal: 0.2
        case .strict: 0.3
        }
    }
}

/// What the user chose in Settings, with the start values of engineering-spec 3.12.
struct AppSettings: Codable {
    var answerWith: AnswerMode?  // nil: best available
    var strictness = Strictness.normal
    var optionCount = 3          // answers of a multiple choice card: 3 or 4
    var voice: String?           // one of ours by name, or the id of one of Apple's. nil: Zoey
    var voiceSpeed = VoiceSpeed.normal
    var vibration = true

    /// The voices that come with the app (D-43). The first one is the default (D-44).
    static let phononVoices = ["Zoey", "Toby", "Easton"]
    var phononVoice: String { Self.phononVoices.first { $0 == voice } ?? Self.phononVoices[0] }
}

/// What the app remembers about itself (engineering-spec 4.3).
struct AppState: Codable {
    var warmUpDone = false, walkthroughDone = false, bannerShown = false
    var currentSet: UUID?
    var breakEnds: Date?           // a break that runs
    var breakLeft: TimeInterval?   // a break that is paused
    var breakTotal: TimeInterval?  // how long either of them is in all. Not in files of older apps
    var bestGameScore = 0
}
