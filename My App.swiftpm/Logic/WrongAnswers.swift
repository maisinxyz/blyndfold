import Foundation

/// Finds facts whose term or meaning can stand as a wrong answer (engineering-spec 3.8).
struct WrongAnswers {
    private let facts: [Fact]
    private let language: any NoteLanguage
    private let settings: QuestionMakerSettings
    private let sameTerm: [Set<String>: [Fact]]  // a term can have more than one meaning

    init(facts: [Fact], language: any NoteLanguage, settings: QuestionMakerSettings) {
        (self.facts, self.language, self.settings) = (facts, language, settings)
        sameTerm = Dictionary(grouping: facts, by: \.termSide.words)
    }

    /// Facts whose term is wrong for the meaning of this one. The most alike come first.
    func terms(for index: Int) -> [Fact] {
        let fact = facts[index]
        guard isSpecific(fact), !givesItselfAway(fact) else { return [] }
        var used: Set = [fact.termSide.words]
        return candidates(for: index, alike: \.termSide)
            .filter { wrong in hasFewMeanings(wrong) && meanings(of: wrong).allSatisfy { !saysTheSame($0.meaningSide, fact.meaningSide) } }
            .filter { used.insert($0.termSide.words).inserted }
    }

    /// The fact whose meaning makes the best false sentence with the term of this one.
    /// None for a question: "Who wrote Hamlet? Austen." is no statement.
    func meaning(for index: Int) -> Fact? {
        guard facts[index].link != .question, hasFewMeanings(facts[index]) else { return nil }
        return candidates(for: index, alike: \.meaningSide).first { wrong in
            // "Lipids are contains the DNA": behind "is" only what stood behind "is".
            (wrong.link == .label) == (facts[index].link == .label) && isSpecific(wrong) && meanings(of: facts[index]).allSatisfy { !saysTheSame($0.meaningSide, wrong.meaningSide) }
        }
    }

    // MARK: Which facts to compare

    /// Facts nearby in the notes with another term of the same sort. A question stands only against questions with the same question
    /// word, and years only against years: else the wrong answer stands out at once.
    private func candidates(for index: Int, alike side: KeyPath<Fact, Fact.Side>) -> [Fact] {
        let fact = facts[index]
        let start = max(0, min(index - settings.neighbours / 2, facts.count - settings.neighbours - 1))
        let nearby = facts[start...].prefix(settings.neighbours + 1).filter { other in
            (other.link == .question) == (fact.link == .question) && other.questionWord == fact.questionWord
                && other.startsWithNumber == fact.startsWithNumber && !saysTheSame(other.termSide, fact.termSide)
        }
        return nearby.map { ($0, difference($0, fact, side)) }.sorted { $0.1 < $1.1 }.map(\.0)
    }

    /// Small when two facts look and mean alike, so the wrong answer does not stand out.
    private func difference(_ a: Fact, _ b: Fact, _ side: KeyPath<Fact, Fact.Side>) -> Double {
        let (sideA, sideB) = (a[keyPath: side], b[keyPath: side])
        var difference = language.distance(a.meaning, b.meaning)
        difference += settings.lengthWeight * abs(sideA.length - sideB.length) / max(1, sideA.length, sideB.length)
        if sideA.numbers.isEmpty != sideB.numbers.isEmpty { difference += settings.numberWeight }
        if a.link != b.link { difference += settings.wordingWeight }
        return difference
    }

    // MARK: Is it fair?

    private func meanings(of fact: Fact) -> [Fact] { sameTerm[fact.termSide.words] ?? [fact] }

    private func hasFewMeanings(_ fact: Fact) -> Bool { meanings(of: fact).count <= settings.meaningsPerTerm }

    /// The same words, one text inside the other ("a gas", "a gas in the air"), or almost the same meaning.
    /// Texts with other numbers are never the same: World War 1, World War 2.
    private func saysTheSame(_ a: Fact.Side, _ b: Fact.Side) -> Bool {
        if a.isNegative && b.isNegative { return true }  // "Never", "Absolutely not"
        for (one, other) in [(a.words, b.words), (a.otherWords, b.words), (a.words, b.otherWords)]
        where one.isSubset(of: other) || other.isSubset(of: one) { return true }
        return a.numbers == b.numbers && language.distance(a.text, b.text) < settings.sameBelow
    }

    /// "Water is important" and "Enzymes are proteins" fit many things. A name, a number or some more words fit one.
    /// "Viruses: not alive" fits all that is not alive, and "a metal" every metal.
    private func isSpecific(_ fact: Fact) -> Bool {
        if fact.link == .question { return true }
        if fact.meaningSide.isNegative { return false }
        guard !namesAKind(fact) else { return false }
        guard case .verb = fact.link else { return true }
        let words = NoteWords.compared(fact.meaning)
        return words.count >= settings.specificWords || fact.meaning.contains { $0.isUppercase || $0.isNumber }
    }

    /// "Sodium is a metal", "Oxygen: a gas". Only a flashcard is fair. A longer meaning says enough to fit one thing.
    func namesAKind(_ fact: Fact) -> Bool {
        switch fact.link {
        case .label: break
        case .verb(let verb): guard ["is", "are", "was", "were"].contains(verb) else { return false }
        case .called, .question: return false
        }
        let words = NoteWords.plain(fact.meaning)
        return words.first.map(["a", "an"].contains) == true && words.count < settings.kindWords
    }

    /// "Photosynthesis: photosynthesis is how plants make food".
    private func givesItselfAway(_ fact: Fact) -> Bool { fact.link != .question && fact.termSide.words.isSubset(of: fact.meaningSide.words) }
}
