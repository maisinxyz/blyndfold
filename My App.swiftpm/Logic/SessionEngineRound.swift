import Foundation

/// The round that is being played: the queue, the place in it, the answers and the time. It plays nothing itself.
struct SessionRound {
    let session = UUID()
    let set: UUID?, kind: RoundKind
    let cards: [UUID: Card]
    private let difficulty: [UUID: Double]
    private(set) var queue: [QueuedCard]
    private(set) var position: Int
    private(set) var answers: [AnswerRecord]
    var time: ActiveTime
    private var results: [Int: Result] = [:]  // of this sitting, by index in queue, also practice

    /// Not a card without a wrong answer to choose, and no flashcards.
    /// MODULE 6: let flashcards through here.
    static func canBeAsked(_ card: Card) -> Bool {
        card.kind != .flashcard && (card.kind == .trueFalse || !card.wrong.isEmpty)
    }

    /// Entries of the queue that cannot be asked are left out, also those whose card is gone.
    init(set: UUID?, kind: RoundKind, cards: [Card], difficulty: [UUID: Double], queue: [QueuedCard], position: Int = 0, answers: [AnswerRecord] = [], seconds: Double = 0) {
        let cardOf = Dictionary(cards.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func canBeAsked(_ turn: QueuedCard) -> Bool {
            cardOf[turn.card].map(Self.canBeAsked) == true && turn.shownAnswers.count >= 2
        }
        self.set = set
        self.kind = kind
        self.cards = cardOf
        self.difficulty = difficulty
        self.queue = queue.filter(canBeAsked)
        self.position = queue.prefix(max(0, position)).filter(canBeAsked).count
        self.answers = answers
        time = ActiveTime(earlier: seconds)
    }

    // MARK: What is asked now

    /// The round is over when no new card is left. Practice still waiting is dropped.
    var isOver: Bool { !queue[position...].contains { !$0.isPractice } }
    /// Only while the round is not over.
    var turn: QueuedCard { queue[position] }
    /// Practice shows the number of the last new question.
    var number: Int { queue[...position].filter { !$0.isPractice }.count }
    var bar: [Result?] {
        queue.filter { !$0.isPractice }.map { turn in answers.first { $0.card == turn.card }?.result }
    }

    // MARK: Answering

    /// Goes to the next turn. Gives the record to save. nil if the first try stays as it is: after practice, and for a card
    /// that was answered before the user flipped back on Study. Only Previous question replaces an answer.
    mutating func answer(_ result: Result, seconds: Double, mode: AnswerMode, picker: inout any CardPicking) -> AnswerRecord? {
        let turn = turn, corrects = isCorrecting
        results[position] = result
        queue = picker.afterAnswer(result, at: position, in: queue, difficulty: difficulty)
        forgetOldMarks()
        position += 1
        let old = firstTry(of: turn)
        guard !turn.isPractice, old == nil || corrects else { return nil }
        let record = AnswerRecord(card: turn.card, result: result, seconds: seconds, peeled: false, corrected: old != nil, mode: mode)
        if let old { answers[old] = record } else { answers.append(record) }
        return record
    }

    /// Right answers in a row up to the last one given. Practice counts too. A correction changes it by itself.
    var rightInARow: Int {
        var first = position
        while results[first - 1] == .right { first -= 1 }
        return position - first
    }

    // MARK: Previous question

    /// Once for each question, and only to one that was answered in this round. A corrected card is marked too, so not from there.
    var canGoBack: Bool {
        guard position > 0, !turn.usedPrevious else { return false }
        let before = queue[position - 1]
        return before.isPractice || firstTry(of: before) != nil
    }
    private func firstTry(of turn: QueuedCard) -> Int? { answers.firstIndex { $0.card == turn.card } }
    /// A marked card that already has an answer. The mark is saved, so this also holds after the app closed.
    private var isCorrecting: Bool { turn.usedPrevious && firstTry(of: turn) != nil }
    /// After an answer only the next turn keeps its mark: it used up its Previous question. Not if that is a card with an answer,
    /// met again after flipping back, because then it would look like a correction. It can use Previous question once more. [P]
    private mutating func forgetOldMarks() {
        for index in queue.indices {
            let keeps = index == position + 1 && (queue[index].isPractice || firstTry(of: queue[index]) == nil)
            if !keeps { queue[index].usedPrevious = false }
        }
    }
    mutating func goBack() {
        queue[position].usedPrevious = true
        position -= 1
        queue[position].usedPrevious = true
    }

    func snapshot(at now: TimeInterval) -> RoundSnapshot {
        RoundSnapshot(session: session, set: set, kind: kind, queue: queue, position: position, answers: answers,
                      roundSeconds: time.earlier + time.seconds(at: now), sessionSeconds: time.seconds(at: now))
    }
}

/// Counts the seconds that are really played, without pauses.
struct ActiveTime {
    let earlier: Double  // from sittings before this one
    private var counted = 0.0
    private var since: TimeInterval?

    init(earlier: Double) { self.earlier = earlier }
    func seconds(at now: TimeInterval) -> Double { counted + (since.map { max(0, now - $0) } ?? 0) }
    /// Does nothing if it runs already.
    mutating func start(at now: TimeInterval) { since = since ?? now }
    mutating func stop(at now: TimeInterval) {
        counted = seconds(at: now)
        since = nil
    }
}
