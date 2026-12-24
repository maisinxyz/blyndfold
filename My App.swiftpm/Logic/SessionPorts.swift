import Foundation

// What the session engine, the card picker and the saving say to each other (engineering-spec 4.2, [P]).
// Protocols, so a fake can stand in during tests.

// MARK: Time

@MainActor
protocol SessionClock: AnyObject {
    /// Seconds, on the same clock as `start` and `end` of a GestureEvent. Only differences mean something.
    var now: TimeInterval { get }
    /// Runs `action` once, on the main thread, after this many seconds. Never before after() returns, also for 0 seconds.
    /// It runs even if nobody keeps the timer. Only cancel() stops it.
    func after(_ seconds: TimeInterval, _ action: @escaping () -> Void) -> any SessionTimer
}

@MainActor
protocol SessionTimer: AnyObject {
    /// After this the action never runs. Does nothing if it already ran or was cancelled.
    func cancel()
}

// MARK: Card order

/// Decides the order of the cards and of their answers. It saves nothing. Mutating, because it holds the random source.
protocol CardPicking {
    /// The queue of a new round: every card once, no practice yet. In the order of `cards` when `inSetOrder`, else shuffled
    /// with hard cards spaced. A card that is not in `difficulty` was never answered.
    /// `optionCount` is how many answers a multiple choice card shows, 3 or 4.
    mutating func queue(for cards: [Card], inSetOrder: Bool, difficulty: [UUID: Double], optionCount: Int) -> [QueuedCard]

    /// The whole queue after the card at `position` was answered or skipped, new or practice.
    /// It first takes out practice of that card still waiting after `position`, then adds one if the result asks for it.
    /// So it can be called again when an answer is corrected. Nothing up to and including `position` changes. When the card
    /// at `position` has `isCorrecting`, the turn behind it stays there if it has `usedPrevious`: the user came from it and goes
    /// back to it. An older `usedPrevious` holds nothing in its place.
    /// `difficulty` is the one the round started with, as in `queue`. New cards still waiting can change places, so that
    /// practice makes no long run of hard cards. Pass [:] in a round in set order: then they never move.
    mutating func afterAnswer(_ result: Result, at position: Int, in queue: [QueuedCard], difficulty: [UUID: Double]) -> [QueuedCard]

    /// A saved place made to fit the cards as they are now: some can be deleted or edited, and its numbers can be broken.
    /// The queue can come back empty, when none of its cards are left.
    mutating func repaired(_ place: Place, cards: [Card], optionCount: Int) -> Place
}

// MARK: Rounds

/// What a round starts from. The saving builds it, the engine plays it.
struct RoundRequest {
    var set: UUID?                   // nil when picked cards come from several sets
    var name: String                 // for the screen
    var kind: RoundKind
    var cards: [Card]                // in the order of the set. With a place: all cards the place can need
    var missed: Set<UUID>            // the cards missed last time. The engine needs them to ask: whole set or only the missed
    var inSetOrder: Bool             // the first time through
    var difficulty: [UUID: Double]   // only cards that were answered
    var optionCount: Int
    var place: Place?                // not nil: Continue. Then the engine never asks for the scope
}

/// Everything needed to save a round. Complete every time, so the newest one is enough.
struct RoundSnapshot {
    var session: UUID                // one sitting: from start or Continue until left or finished
    var set: UUID?
    var kind: RoundKind
    var queue: [QueuedCard]
    var position: Int                // index in queue of the card to ask next, if the app closes now. Means nothing once finished
    var answers: [AnswerRecord]      // first tries of the whole round, in the order asked, also from earlier sittings
    var roundSeconds: Double         // active time of the whole round, also from earlier sittings
    var sessionSeconds: Double       // active time of this sitting only
}

/// Why a snapshot is handed over.
enum SessionEvent {
    case started                     // a new round or Continue, before the first question. Once for each sitting
    case answered(AnswerRecord)      // a first try, or a corrected one. Already in `answers`. Never practice
    case moved                       // the queue or the position changed without a new first try: practice, previous question, or a card that
                                     // keeps the answer it had before the user flipped back
    case paused
    case left                        // the user stopped before the end. Nothing follows in this sitting
    case finished                    // comes right after the last `answered` or `moved`, before its feedback plays. Nothing follows
}

@MainActor
protocol SessionKeeping: AnyObject {
    /// Saves the round as it is now. It is saved when this returns, so the app may close right after.
    func keep(_ round: RoundSnapshot, because event: SessionEvent)
    /// The round that can follow a finished one, for Study missed, Study again and the nod in pocket mode.
    /// nil if there is nothing to play, such as only the missed when nothing was missed.
    func nextRound(after round: RoundSnapshot, onlyMissed: Bool) -> RoundRequest?
}
