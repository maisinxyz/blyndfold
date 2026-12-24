import Foundation

// What a study session makes and saves (engineering-spec 4.3).
// Our own Result and Progress hide the ones of Swift and Foundation. Write Swift.Result or Foundation.Progress for those.

/// How one card went. Missed means wrong or skipped, everywhere (engineering-spec 3.4).
enum Result: String, Codable { case right, wrong, skipped }

enum AnswerMode: String, Codable { case airPods, camera, manual }

/// The first try of one card. Practice is never one of these.
struct AnswerRecord: Codable {
    var card: UUID
    var result: Result
    var seconds: Double   // from the first moment a movement could count to the end of the movement
    var peeled: Bool      // the tape was taken off
    var corrected: Bool   // replaced by a new answer after Previous question
    var mode: AnswerMode
}

enum RoundKind: String, Codable { case wholeSet, missedOnly, picked, flipping }

struct SessionRecord: Codable, Identifiable {
    var id: UUID
    var set: UUID?            // nil when picked cards come from several sets
    var kind: RoundKind
    var start, end: Date
    var day: String           // the local date it started, such as "2026-12-23"
    var activeSeconds: Double // without pauses
    var answers: [AnswerRecord]
    var finished: Bool        // a round ended in it, for the streak
}

/// One turn in a round: a new card, or practice of a missed one.
struct QueuedCard: Codable {
    var card: UUID
    var isPractice: Bool
    var shownAnswers: [String]  // in the order they are shown
    var termFirst: Bool         // flashcard: the side that shows first
    var usedPrevious: Bool      // Previous question is used up here
    var isCorrecting = false    // Previous question went back to this one, so its answer replaces the first try
}

/// Where the user is in a round that is not finished.
struct Place: Codable {
    var set: UUID
    var kind: RoundKind
    var queue: [QueuedCard]
    var position: Int          // index in queue of the card to ask next
    var answers: [AnswerRecord]
    var activeSeconds: Double  // of the whole round
    var saved: Date
}

/// How much each first try changes a card's difficulty (engineering-spec 3.4 Card order, [P]).
struct DifficultySettings {
    var start = 0.5
    var right = -0.15
    var wrong = 0.25
    var skipped = 0.1
}

struct CardProgress: Codable {
    var difficulty = DifficultySettings().start  // 0 easy, 1 hard
    var missed = false
}

struct Progress: Codable {
    var places: [Place] = []
    var cards: [UUID: CardProgress] = [:]  // only cards that were answered

    /// Counts first tries into the difficulty and the missed list. Call it once for each round that ends, with its final
    /// answers: counting the same answers again would move the difficulty twice.
    mutating func count(_ answers: [AnswerRecord], settings: DifficultySettings = DifficultySettings()) {
        for answer in answers {
            var card = cards[answer.card] ?? CardProgress(difficulty: settings.start)
            let change = switch answer.result {
            case .right: settings.right
            case .wrong: settings.wrong
            case .skipped: settings.skipped
            }
            card.difficulty = min(1, max(0, card.difficulty + change))
            card.missed = answer.result != .right
            cards[answer.card] = card
        }
    }
}
