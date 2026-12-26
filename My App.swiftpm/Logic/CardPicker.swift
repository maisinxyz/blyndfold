import Foundation

/// The numbers of card order and practice (engineering-spec 3.3, 3.4, [P]).
struct CardPickerSettings {
    var hardOver = 0.6         // a card is hard above this difficulty
    var difficultyStart = DifficultySettings().start  // for a card that was never answered
    var hardInARow = 2
    var practiceAfter = 3...5  // other cards before a missed card comes back
    var practiceTurns = 2      // for each card in one round
    var options = 3...4        // answers of a multiple choice card
}

/// Decides the order of the cards and of their answers.
struct CardPicker: CardPicking {
    /// True or false always has this order: true is the nod, false the shake.
    static let trueFalseAnswers = ["true", "false"]

    private var random: AnyRandom
    private let settings: CardPickerSettings

    /// Tests pass a random source that repeats.
    init(random: any RandomNumberGenerator = SystemRandomNumberGenerator(), settings: CardPickerSettings = CardPickerSettings()) {
        self.random = AnyRandom(source: random)
        self.settings = settings
    }

    // MARK: A new round

    mutating func queue(for cards: [Card], inSetOrder: Bool, difficulty: [UUID: Double], optionCount: Int) -> [QueuedCard] {
        var seen = Set<UUID>()
        var order = cards.filter { seen.insert($0.id).inserted }
        if !inSetOrder { order.shuffle(using: &random) }
        let queue = order.map { card in
            QueuedCard(card: card.id, isPractice: false, shownAnswers: shownAnswers(of: card, optionCount: optionCount),
                       termFirst: Bool.random(using: &random))
        }
        return inSetOrder ? queue : spaced(queue, difficulty: difficulty)
    }

    // MARK: Hard cards

    private func isHard(_ turn: QueuedCard, _ difficulty: [UUID: Double]) -> Bool {
        difficulty[turn.card, default: settings.difficultyStart] > settings.hardOver
    }

    /// Fills the queue place by place. Practice keeps its place. Every other place gets the next new card, or the next easier one
    /// if a hard card would make a run of more than two there. A queue that is fine comes back as it was.
    private func spaced(_ waiting: [QueuedCard], after played: [QueuedCard] = [], difficulty: [UUID: Double]) -> [QueuedCard] {
        var new = waiting.filter { !$0.isPractice }, order = waiting
        var run = played.reversed().prefix { isHard($0, difficulty) }.count
        for place in waiting.indices {
            if !waiting[place].isPractice {
                // Hard practice right behind this place belongs to the same run.
                let behind = waiting[(place + 1)...].prefix { $0.isPractice && isHard($0, difficulty) }.count
                let easier = run + 1 + behind > settings.hardInARow ? new.firstIndex { !isHard($0, difficulty) } : nil
                order[place] = new.remove(at: easier ?? 0)
            }
            run = isHard(order[place], difficulty) ? run + 1 : 0
        }
        return order
    }

    /// How often a hard card would play after two others while an easier one still waits.
    private func hardRuleBreaks(in waiting: [QueuedCard], after played: [QueuedCard], difficulty: [UUID: Double]) -> Int {
        guard let lastEasier = waiting.lastIndex(where: { !isHard($0, difficulty) }) else { return 0 }
        var run = played.reversed().prefix { isHard($0, difficulty) }.count, breaks = 0
        for turn in waiting[...lastEasier] {
            run = isHard(turn, difficulty) ? run + 1 : 0
            if run > settings.hardInARow { breaks += 1 }
        }
        return breaks
    }

    // MARK: Shown answers

    private mutating func shownAnswers(of card: Card, optionCount: Int) -> [String] {
        switch card.kind {
        case .multipleChoice:
            let count = min(settings.options.upperBound, max(settings.options.lowerBound, optionCount))
            let wrong = card.wrong.shuffled(using: &random).prefix(count - 1)
            return ([card.answer] + wrong).shuffled(using: &random)
        case .thisOrThat: return ([card.answer] + card.wrong.prefix(1)).shuffled(using: &random)
        case .trueFalse: return Self.trueFalseAnswers
        case .flashcard: return []
        }
    }

    // MARK: Practice

    mutating func afterAnswer(_ result: Result, at position: Int, in queue: [QueuedCard], difficulty: [UUID: Double]) -> [QueuedCard] {
        guard queue.indices.contains(position) else { return queue }
        let turn = queue[position]
        let played = Array(queue[...position])
        let waiting = queue[(position + 1)...].filter { !($0.isPractice && $0.card == turn.card) }

        let comesBack = result == .wrong || (result == .skipped && !turn.isPractice)
        let turns = played.filter { $0.isPractice && $0.card == turn.card }.count
        guard comesBack, turns < settings.practiceTurns, let gaps = practiceGaps(played: played, waiting: waiting) else {
            // Taking practice out can bring hard cards together.
            return played + spaced(waiting, after: played, difficulty: difficulty)
        }
        var practice = turn
        practice.isPractice = true
        practice.termFirst = Bool.random(using: &random)
        if practice.shownAnswers != Self.trueFalseAnswers { practice.shownAnswers.shuffle(using: &random) }

        let choices = gaps.map { gap in Array(waiting[..<gap]) + [practice] + waiting[gap...] }
        func breaks(_ waiting: [QueuedCard]) -> Int { hardRuleBreaks(in: waiting, after: played, difficulty: difficulty) }
        // First the places where nothing has to move. Else new cards change places, and the place with the fewest breaks wins.
        // A break can stay, near the end: coming back after 3 to 5 others goes before the hard rule.
        if let fitting = choices.filter({ breaks($0) == 0 }).randomElement(using: &random) { return played + fitting }
        let moved = choices.map { spaced($0, after: played, difficulty: difficulty) }
        let fewest = moved.map(breaks).min()
        return played + (moved.filter { breaks($0) == fewest }.randomElement(using: &random) ?? waiting)
    }

    /// How many waiting cards can play before the practice. nil if too few are left.
    /// Example: the practice of A already waits with 5 cards before it, the most allowed. One more in front of A would make it 6,
    /// so the practice of B goes behind A.
    private func practiceGaps(played: [QueuedCard], waiting: [QueuedCard]) -> ClosedRange<Int>? {
        // The round ends after the last new card, so practice must stand before it.
        guard let lastNew = waiting.lastIndex(where: { !$0.isPractice }), lastNew >= settings.practiceAfter.lowerBound else { return nil }
        let latest = min(settings.practiceAfter.upperBound, lastNew)
        let order = played + waiting
        // The last practice that already has the most cards before it.
        let full = waiting.indices.last { index in
            guard waiting[index].isPractice else { return false }
            let turn = played.count + index
            guard let before = order[..<turn].lastIndex(where: { $0.card == waiting[index].card }) else { return false }
            return turn - before - 1 >= settings.practiceAfter.upperBound
        }
        let earliest = max(settings.practiceAfter.lowerBound, full.map { $0 + 1 } ?? 0)
        return min(earliest, latest)...latest
    }

    // MARK: A saved place

    mutating func repaired(_ place: Place, cards: [Card], difficulty: [UUID: Double], optionCount: Int) -> Place {
        let cardOf = Dictionary(cards.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var place = place, queue: [QueuedCard] = [], position = 0
        var new = Set<UUID>(), answered = Set<UUID>()
        for (index, saved) in place.queue.enumerated() {
            guard let card = cardOf[saved.card], saved.isPractice || new.insert(card.id).inserted else { continue }
            var turn = saved
            if !fits(turn.shownAnswers, card) { turn.shownAnswers = shownAnswers(of: card, optionCount: optionCount) }
            queue.append(turn)
            if index < place.position { position += 1 }
        }
        // Without a new card ahead the round is over, and practice still waiting is dropped.
        if !queue[position...].contains(where: { !$0.isPractice }) { queue.removeSubrange(position...) }
        let top = place.queue.indices.contains(place.position) ? place.queue[place.position] : nil
        place.queue = spacedAgain(queue, from: position, top: top, difficulty: difficulty)
        place.position = position
        place.answers = place.answers.filter { cardOf[$0.card] != nil && answered.insert($0.card).inserted }
        place.activeSeconds = place.activeSeconds.asStudySeconds
        return place
    }

    /// A deleted card, or a difficulty that changed since, can bring hard cards together. Only the cards behind `top`, the one where
    /// the user stopped, can move: that one stays first, also as a third hard one [P]. If it is gone, all that wait can move.
    private func spacedAgain(_ queue: [QueuedCard], from position: Int, top: QueuedCard?, difficulty: [UUID: Double]) -> [QueuedCard] {
        let staysFirst = queue[position...].first.map { $0.card == top?.card && $0.isPractice == top?.isPractice } ?? false
        let fixed = Array(queue[..<(staysFirst ? position + 1 : position)])
        return fixed + spaced(Array(queue[fixed.count...]), after: fixed, difficulty: difficulty)
    }

    /// Whether answers that were shown before can still be shown for this card. How many there are is left alone.
    private func fits(_ shown: [String], _ card: Card) -> Bool {
        switch card.kind {
        case .multipleChoice:
            settings.options.contains(shown.count) && Set(shown).count == shown.count
                && shown.contains(card.answer) && Set(shown).isSubset(of: [card.answer] + card.wrong)
        case .thisOrThat: shown.sorted() == ([card.answer] + card.wrong.prefix(1)).sorted()
        case .trueFalse: shown == Self.trueFalseAnswers
        case .flashcard: shown.isEmpty
        }
    }
}

/// Holds any random source. Swift's shuffle needs one fixed type.
private struct AnyRandom: RandomNumberGenerator {
    var source: any RandomNumberGenerator
    mutating func next() -> UInt64 { source.next() }
}
