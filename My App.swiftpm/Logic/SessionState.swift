import Foundation

/// Where a session is (engineering-spec 4.4). `listening` comes with flashcards, in module 6.
enum SessionPhase {
    case idle, askingScope, question, option, window, confirming, feedback, paused, finished
    case permissionBox  // iOS asks something. Everything waits, and it is no pause
}

/// Why the session is paused (engineering-spec 3.5).
enum PauseCause {
    case button, back, stemPress, airPodOut, headphonesLost, leftApp, interruption, noAnswer, inputLost
    case voiceCut  // iOS stopped the voice and nobody said why yet
}

/// Everything a screen shows, and what the movement source must look for. Only the engine changes it.
struct SessionState {
    var phase = SessionPhase.idle
    var name = ""                  // of the set

    // The card
    var card: Card?
    var isPractice = false
    var answers: [String] = []     // as shown: "True" and "False", or left and right for this or that
    var litOption: Int?            // multiple choice: being read, or read last
    var toConfirm: Int?            // the answer to ask about: "Did you mean true?"
    var picked: (answer: Int, isRight: Bool)?

    // The round
    var roundKind: RoundKind?      // nil until it starts. On the exit card a picked round has other words
    var number = 0                 // question `number` of `total`. Practice does not count. 0 while no card was asked
    var total = 0
    var bar: [Result?] = []        // a piece for each question, nil while it has no answer
    var missedCount = 0            // "You missed 3 last time"
    var score: Score?              // only when finished

    // Paused
    var pauseCause: PauseCause?
    var showsExitCard = false

    // For the movement source
    var question = UUID()          // new each time a question is presented. Movements with another id are dropped
    var nodGoesAgain = false       // finished, in pocket mode

    /// How a source must read sideways. The question about the scope works like true or false.
    var kind: CardKind { card?.kind ?? .trueFalse }

    /// The head movements that count right now. Empty: none.
    var head: Set<Gesture> {
        switch phase {
        case .option, .window: cardMovements
        case .askingScope, .confirming: [.nod, .shake]
        case .finished: nodGoesAgain ? [.nod] : []
        case .idle, .question, .feedback, .paused, .permissionBox: []
        }
    }
    /// The same for a finger or a key: always on purpose, so it also counts while the question is read.
    var finger: Set<Gesture> {
        switch phase {
        case .question, .option, .window: cardMovements
        default: []
        }
    }
    /// If a movement means something now. One for an older question never does.
    func counts(_ event: GestureEvent) -> Bool {
        event.question == question && (event.fromTouch ? finger : head).contains(event.gesture)
    }
    private var cardMovements: Set<Gesture> {
        switch kind {
        case .thisOrThat: kind.counting.union([.turnLeft])  // a finger cannot turn on this or that, but a head can
        case .multipleChoice where litOption == nil: kind.counting.subtracting([.nod])  // nothing to pick yet
        default: kind.counting
        }
    }
}
