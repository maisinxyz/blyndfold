import Foundation

/// Notes to cards by rules, for every phone (engineering-spec 3.8). First facts, then one card for each fact.
struct RulesCardMaker: CardMaking {
    private let language: any NoteLanguage
    private let settings: QuestionMakerSettings
    private let random: any RandomNumberGenerator & Sendable

    /// Tests pass a random source that repeats.
    init(language: any NoteLanguage, settings: QuestionMakerSettings = QuestionMakerSettings(),
         random: any RandomNumberGenerator & Sendable = SystemRandomNumberGenerator()) {
        self.language = language
        self.settings = settings
        self.random = random
    }

    func cards(from notes: String) async throws -> MadeCards {
        let found = try FactFinder(language: language, settings: settings).find(in: notes)
        return MadeCards(cards: found.open.map(cardToFill) + (try cards(from: found.facts)), skipped: found.skipped)
    }

    /// The side that is known, and a blank one. Never a guess.
    private func cardToFill(known: String, line: String) -> DraftCard {
        let card = Card(id: UUID(), kind: .flashcard, prompt: known.withCapital, answer: "", wrong: [])
        return DraftCard(id: card.id, card: card, originalWords: line, textAnswer: nil)
    }

    // MARK: Facts to cards

    /// The types take turns, so a set is mixed.
    private func cards(from facts: [Fact]) throws -> [DraftCard] {
        let wrong = WrongAnswers(facts: facts, language: language, settings: settings)
        let turns = settings.turns.filter { $0 != .multipleChoice || facts.count >= settings.factsForMultipleChoice }
        var coin = Coin(random: random)
        var turn = 0
        return try facts.indices.map { index in
            try Task.checkCancellation()
            // A fact that can only be a flashcard takes no turn, else a list of such facts would push out the other types.
            let isOnlyFlashcard = turns.isEmpty || wrong.namesAKind(facts[index])
            let kind = isOnlyFlashcard ? .flashcard : turns[turn % turns.count]
            if !isOnlyFlashcard { turn += 1 }
            let card = card(kind, facts[index], at: index, wrong, &coin)
            return DraftCard(id: card.id, card: card, originalWords: nil, textAnswer: nil)
        }
    }

    /// A type that finds no good wrong answers makes way for one that needs fewer. A flashcard needs none.
    private func card(_ kind: CardKind, _ fact: Fact, at index: Int, _ wrong: WrongAnswers, _ coin: inout Coin) -> Card {
        if kind == .multipleChoice || kind == .thisOrThat {
            let terms = wrong.terms(for: index).map(\.term.withCapital)
            if kind == .multipleChoice, terms.count >= settings.wrongAnswers {
                return choice(.multipleChoice, fact, wrong: Array(terms.prefix(settings.wrongAnswers)))
            }
            if let term = terms.first { return choice(.thisOrThat, fact, wrong: [term]) }
        }
        // Without a possible false sentence the answer would always be true.
        if kind != .flashcard, let other = wrong.meaning(for: index) {
            let isTrue = coin.isTrue()
            return Card(id: UUID(), kind: .trueFalse, prompt: fact.statement(with: isTrue ? fact.meaning : other.meaning),
                        answer: isTrue ? "true" : "false", wrong: [])
        }
        return flashcard(fact)
    }

    private func choice(_ kind: CardKind, _ fact: Fact, wrong: [String]) -> Card {
        Card(id: UUID(), kind: kind, prompt: fact.meaning.withCapital, answer: fact.term.withCapital, wrong: wrong)
    }

    /// The term, then its meaning. A question comes before its answer.
    private func flashcard(_ fact: Fact) -> Card {
        let sides = fact.link == .question ? (fact.meaning, fact.term) : (fact.term, fact.meaning)
        return Card(id: UUID(), kind: .flashcard, prompt: sides.0.withCapital, answer: sides.1.withCapital, wrong: [])
    }
}

/// True or false by chance, but never two more of one than of the other: about half of the statements must be false.
private struct Coin {
    var random: any RandomNumberGenerator & Sendable
    private var lead = 0  // how many more were true

    init(random: any RandomNumberGenerator & Sendable) { self.random = random }

    mutating func isTrue() -> Bool {
        let isTrue = lead == 0 ? random.next() % 2 == 0 : lead < 0
        lead += isTrue ? 1 : -1
        return isTrue
    }
}
