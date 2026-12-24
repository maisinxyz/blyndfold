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
        if !inSetOrder { order = spaced(order.shuffled(using: &random), difficulty: difficulty) }
        return order.map { card in
            QueuedCard(card: card.id, isPractice: false, shownAnswers: shownAnswers(of: card, optionCount: optionCount),
                       termFirst: Bool.random(using: &random), usedPrevious: false)
        }
    }

    /// Takes the cards one by one. After two hard ones, the next easier one goes first, as long as there is one.
    private func spaced(_ cards: [Card], difficulty: [UUID: Double]) -> [Card] {
        func isHard(_ card: Card) -> Bool { difficulty[card.id, default: settings.difficultyStart] > settings.hardOver }
        var waiting = cards, order: [Card] = [], hardRun = 0
        while !waiting.isEmpty {
            let easier = hardRun >= settings.hardInARow ? waiting.firstIndex { !isHard($0) } : nil
            let next = waiting.remove(at: easier ?? 0)
            hardRun = isHard(next) ? hardRun + 1 : 0
            order.append(next)
        }
        return order
    }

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

    mutating func afterAnswer(_ result: Result, at position: Int, in queue: [QueuedCard]) -> [QueuedCard] {
        guard queue.indices.contains(position) else { return queue }
        let turn = queue[position]
        let played = queue[...position]
        var waiting = queue[(position + 1)...].filter { !($0.isPractice && $0.card == turn.card) }

        let comesBack = result == .wrong || (result == .skipped && !turn.isPractice)
        let turns = played.filter { $0.isPractice && $0.card == turn.card }.count
        if comesBack, turns < settings.practiceTurns, let gap = practiceGap(played: played, waiting: waiting) {
            var practice = turn
            practice.isPractice = true
            practice.usedPrevious = false
            practice.termFirst = Bool.random(using: &random)
            if practice.shownAnswers != Self.trueFalseAnswers { practice.shownAnswers.shuffle(using: &random) }
            waiting.insert(practice, at: gap)
        }
        return played + waiting
    }

    /// How many waiting cards play before the practice. nil if too few are left.
    private mutating func practiceGap(played: ArraySlice<QueuedCard>, waiting: [QueuedCard]) -> Int? {
        // The round ends after the last new card, so practice must stand before it.
        guard let lastNew = waiting.lastIndex(where: { !$0.isPractice }), lastNew >= settings.practiceAfter.lowerBound else { return nil }
        let latest = min(settings.practiceAfter.upperBound, lastNew)
        // Practice that already waits as long as it may is not pushed back further.
        let order = played + waiting
        let full = waiting.indices.last { index in
            guard waiting[index].isPractice else { return false }
            let turn = played.count + index
            guard let before = order[..<turn].lastIndex(where: { $0.card == waiting[index].card }) else { return false }
            return turn - before - 1 >= settings.practiceAfter.upperBound
        }
        let earliest = max(settings.practiceAfter.lowerBound, full.map { $0 + 1 } ?? 0)
        return Int.random(in: min(earliest, latest)...latest, using: &random)
    }

    // MARK: A saved place

    mutating func repaired(_ place: Place, cards: [Card], optionCount: Int) -> Place {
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
        place.queue = queue
        place.position = position
        place.answers = place.answers.filter { cardOf[$0.card] != nil && answered.insert($0.card).inserted }
        place.activeSeconds = max(0, place.activeSeconds)
        return place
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
