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
    private(set) var rightInARow = 0  // of this sitting, up to the last answer. Practice counts too

    /// Not a card without a wrong answer to choose, and not a flashcard with an empty side.
    static func canBeAsked(_ card: Card) -> Bool {
        switch card.kind {
        case .multipleChoice, .thisOrThat: !card.wrong.isEmpty
        case .trueFalse: true
        case .flashcard: [card.prompt, card.answer].allSatisfy { side in side.contains { !$0.isWhitespace } }
        }
    }

    /// Entries of the queue that cannot be asked are left out, also those whose card is gone.
    init(set: UUID?, kind: RoundKind, cards: [Card], difficulty: [UUID: Double], queue: [QueuedCard], position: Int = 0, answers: [AnswerRecord] = [], seconds: Double = 0) {
        let cardOf = Dictionary(cards.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func canBeAsked(_ turn: QueuedCard) -> Bool {
            guard let card = cardOf[turn.card], Self.canBeAsked(card) else { return false }
            return card.kind == .flashcard || turn.shownAnswers.count >= 2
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
    /// that was answered before the user flipped back on Study.
    mutating func answer(_ result: Result, seconds: Double, mode: AnswerMode, picker: inout any CardPicking) -> AnswerRecord? {
        let turn = turn
        rightInARow = result == .right ? rightInARow + 1 : 0
        queue = picker.afterAnswer(result, at: position, in: queue, difficulty: difficulty)
        position += 1
        guard !turn.isPractice, !answers.contains(where: { $0.card == turn.card }) else { return nil }
        let record = AnswerRecord(card: turn.card, result: result, seconds: seconds, peeled: false, mode: mode)
        answers.append(record)
        return record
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
