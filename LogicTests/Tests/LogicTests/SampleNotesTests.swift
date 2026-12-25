import Foundation
import Testing
@testable import Logic

/// The one place that makes the maker. Its arguments are adjusted here when the parts come together.
private func makeCards(_ notes: String, seed: UInt64) async throws -> MadeCards {
    try await RulesCardMaker(language: PlainNoteLanguage(), random: NoteRandom(state: seed)).cards(from: notes)
}

/// Random numbers that are the same every time (SplitMix64).
private struct NoteRandom: RandomNumberGenerator, Sendable {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Notes as students write them, and the cards the rules make of them (engineering-spec 3.8, 7).
struct SampleNotesTests {
    @Test(arguments: SampleNote.all) func theCardsFitTheNotes(_ note: SampleNote) async throws {
        let judge = NoteJudge(note)
        for seed in 1...(note.isLong ? 1 : 8) as ClosedRange<UInt64> {
            let problems = judge.problems(in: try await makeCards(note.text, seed: seed))
            // A few are enough to see what is wrong. A long note could give thousands.
            #expect(problems.isEmpty, "\(note.name), seed \(seed), \(problems.count) problems:\n\(problems.prefix(12).joined(separator: "\n"))")
            if !problems.isEmpty { return }  // the other seeds mostly say the same
        }
    }

    @Test func aSetIsMixed() async throws {
        for seed in 1...8 as ClosedRange<UInt64> {
            let kinds = Set(try await makeCards(SampleNote.colons.text, seed: seed).cards.map(\.card.kind))
            #expect(kinds == [.flashcard, .trueFalse, .thisOrThat, .multipleChoice], "seed \(seed)")
        }
    }

    @Test func aboutHalfOfTheStatementsAreFalse() async throws {
        var answers: [String] = []
        for seed in 1...60 as ClosedRange<UInt64> {
            answers += try await makeCards(SampleNote.colons.text, seed: seed).cards.map(\.card).filter { $0.kind == .trueFalse }.map(\.answer)
        }
        let share = Double(answers.filter { $0 == "false" }.count) / Double(max(answers.count, 1))
        #expect(answers.count >= 60 && (0.3...0.7).contains(share), "\(answers.count) statements, \(share) false")
    }

    @Test func theSameRandomNumbersGiveTheSameCards() async throws {
        func texts(_ made: MadeCards) -> [[String]] { made.cards.map { [$0.card.kind.rawValue, $0.card.prompt, $0.card.answer] + $0.card.wrong } }
        let first = texts(try await makeCards(SampleNote.colons.text, seed: 5))
        #expect(!first.isEmpty)
        #expect(texts(try await makeCards(SampleNote.colons.text, seed: 5)) == first)
    }

    /// The best of three tries counts, because other tests run at the same time.
    @Test(arguments: [SampleNote.longList, .longParagraph]) func tenThousandWordsTakeUnderTwoSeconds(_ note: SampleNote) async throws {
        #expect(note.text.split(whereSeparator: \.isWhitespace).count >= 10_000)
        var best = Duration.seconds(1000)
        for seed in 1...3 as ClosedRange<UInt64> where best >= .seconds(2) {
            let start = ContinuousClock.now
            let made = try await makeCards(note.text, seed: seed)
            best = min(best, ContinuousClock.now - start)
            #expect(!made.cards.isEmpty)
        }
        #expect(best < .seconds(2))
    }

    @Test func makingCardsCanBeCancelled() async {
        await #expect(throws: CancellationError.self) {
            try await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                _ = try await makeCards(SampleNote.longList.text, seed: 1)
            }.value
        }
    }

    // MARK: The tests themselves

    @Test func thereAreEnoughDifferentNotes() {
        #expect(SampleNote.all.count >= 30)
        #expect(Set(SampleNote.all.map(\.name)).count == SampleNote.all.count)
    }

    /// Finds mistakes in the lists of SampleNotes.swift: something demanded that is not in the note, or forbidden too.
    @Test(arguments: SampleNote.all) func theListsAgreeWithTheNote(_ note: SampleNote) {
        let text = plain(note.text)
        for one in note.facts {
            #expect(text.contains(plain(one.term)) && text.contains(plain(one.meaning)), "\(one)")
            for side in [one.term, one.meaning] {
                #expect(!note.neverInCard.contains { side.contains($0) } && !note.neverASide.contains { plain($0) == plain(side) }, "\(one)")
            }
        }
        for line in note.skipped + note.notListed + note.help { #expect(text.contains(plain(line)), "\(line)") }
        if let cards = note.cards, note.facts.count != cards { Issue.record("\(cards) cards, \(note.facts.count) facts") }
    }

    /// The judge must see each kind of mistake, or a green test means nothing.
    @Test func theJudgeSeesMistakes() {
        let judge = NoteJudge(.threeFacts)
        let noun = draft(.flashcard, "Noun", "a word for a thing")
        let verb = draft(.thisOrThat, "a word for an action", "Verb", ["Noun"])
        let adverb = draft(.trueFalse, "Adverb: a word for a thing", "false")
        #expect(judge.problems(in: MadeCards(cards: [noun, verb, adverb], skipped: [])) == [])

        let bad: [(String, [DraftCard])] = [
            ("a fact without a card", [noun, verb]),
            ("a repeated card", [noun, verb, adverb, noun]),
            ("a false statement that is true", [noun, verb, draft(.trueFalse, "Adverb: a word that says how something happens", "false")]),
            ("a true statement that is false", [noun, verb, draft(.trueFalse, "Adverb: a word for a thing", "true")]),
            ("the wrong pair", [noun, verb, adverb, draft(.flashcard, "Noun", "a word for an action")]),
            ("an answer from outside the notes", [noun, verb, draft(.flashcard, "Adverb", "a kind of word")]),
            ("a wrong answer from outside the notes", [noun, adverb, draft(.thisOrThat, "a word for an action", "Verb", ["Pronoun"])]),
            ("the same option twice", [noun, adverb, draft(.thisOrThat, "a word for an action", "Verb", ["verb"])]),
            ("two options too many", [noun, adverb, draft(.thisOrThat, "a word for an action", "Verb", ["Noun", "Adverb"])]),
            ("multiple choice under four facts", [noun, adverb, draft(.multipleChoice, "a word for an action", "Verb", ["Noun", "Adverb", "word"])]),
            ("a blank side without a word about it", [noun, verb, adverb, draft(.flashcard, "word", "")]),
            ("help last", [noun, verb, adverb, draft(.flashcard, "word", "", help: "a word")]),
        ]
        for (name, cards) in bad {
            #expect(!judge.problems(in: MadeCards(cards: cards, skipped: [])).isEmpty, "\(name)")
        }
        #expect(!judge.problems(in: MadeCards(cards: [noun, verb, adverb], skipped: ["Something else"])).isEmpty)
        #expect(!NoteJudge(.unfinished).problems(in: MadeCards(cards: [], skipped: [])).isEmpty)
        #expect(!NoteJudge(.nothingUsable).problems(in: MadeCards(cards: [], skipped: [])).isEmpty)
    }

    private func draft(_ kind: CardKind, _ prompt: String, _ answer: String, _ wrong: [String] = [], help: String? = nil) -> DraftCard {
        let card = Card(id: UUID(), kind: kind, prompt: prompt, answer: answer, wrong: wrong)
        return DraftCard(id: card.id, card: card, originalWords: help, textAnswer: nil)
    }

    // MARK: Reading the cards

    /// Off by default. PRINT_CARDS=all prints every note but the long ones, PRINT_CARDS=table the notes with "table" in
    /// their name. PRINT_SEED picks other random numbers.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["PRINT_CARDS"] != nil))
    func printCards() async throws {
        let environment = ProcessInfo.processInfo.environment
        let wanted = (environment["PRINT_CARDS"] ?? "all").lowercased()
        let seed = environment["PRINT_SEED"].flatMap(UInt64.init) ?? 1
        for note in SampleNote.all where wanted == "all" ? !note.isLong : note.name.lowercased().contains(wanted) {
            let made = try await makeCards(note.text, seed: seed)
            var lines = ["", "=== \(note.name): \(made.cards.count) cards, \(made.skipped.count) skipped"]
            for (number, draft) in made.cards.enumerated() {
                let card = draft.card
                lines.append("\(number + 1). \(card.kind.rawValue)\(draft.originalWords.map { "  NEEDS HELP: \($0)" } ?? "")")
                lines.append("   \(card.prompt.isEmpty ? "(blank)" : card.prompt)")
                lines.append("   = \(card.answer.isEmpty ? "(blank)" : card.answer)")
                lines += card.wrong.map { "   x \($0)" }
            }
            lines += made.skipped.map { "skipped: \($0)" }
            print(lines.joined(separator: "\n"))
        }
    }
}

// MARK: The judge

/// A text without what may differ between the notes and a card: capitals, spaces, markdown marks, quotes, emoji, an
/// article in front and marks at the ends.
private func plain(_ text: String) -> String {
    var kept = ""
    for one in text.lowercased() {
        if one.isWhitespace || one == "|" { kept.append(" "); continue }
        if "*_`#\"“”„«»".contains(one) { continue }
        if let first = one.unicodeScalars.first, first.properties.isEmojiPresentation || one.unicodeScalars.contains("\u{FE0F}") { continue }
        kept.append(one)
    }
    var words = kept.split(separator: " ")
    if words.count > 1, ["a", "an", "the"].contains(words[0]) { words.removeFirst() }
    return words.joined(separator: " ").trimmingCharacters(in: NoteJudge.endMarks)
}

/// Looks at the cards made from one note and says in words what is wrong with them.
/// It does not mind which type a fact became, or which wrong answers were picked.
private struct NoteJudge {
    static let endMarks = CharacterSet(charactersIn: " .,;:!?-–—•…。？！：、؟،।")
    private static let pronouns: Set = ["it", "this", "that", "these", "those", "they"]

    /// A fact with its texts made plain once, because that is slow for a long note.
    private struct Known { var term, meaning: String; var isQuestion: Bool }

    let note: SampleNote
    private let text: String
    private let lines: [String]
    private let facts, truths: [Known]

    init(_ note: SampleNote) {
        self.note = note
        text = plain(note.text)
        lines = note.text.split(whereSeparator: \.isNewline).map { plain(String($0)) }.filter { !$0.isEmpty }
        func known(_ all: [NoteFact]) -> [Known] {
            all.map { Known(term: plain($0.term), meaning: plain($0.meaning), isQuestion: $0.isQuestion) }
        }
        facts = known(note.facts)
        truths = facts + known(note.alsoTrue)
    }

    func problems(in made: MadeCards) -> [String] {
        let full = made.cards.filter { $0.originalWords == nil }
        let help = made.cards.filter { $0.originalWords != nil }
        var problems = shape(made.cards)
        for one in full { problems += truth(one.card) }
        problems += numberOfFacts(full.map(\.card)) + missingFacts(full.map(\.card))
        problems += needsHelp(help) + forbidden(made.cards.map(\.card)) + skippedLines(made.skipped)
        if note.cards == 0, !help.isEmpty { problems.append("There is nothing to ask help for: \(help.map(\.card.prompt))") }
        return problems
    }

    // MARK: For every note

    private func shape(_ cards: [DraftCard]) -> [String] {
        var problems: [String] = []
        if Set(cards.map(\.id)).count != cards.count { problems.append("Two cards have the same id") }
        if cards.contains(where: { $0.id != $0.card.id }) { problems.append("A draft card has another id than its card") }
        let help = cards.map { $0.originalWords != nil }
        if help != help.filter({ $0 }) + help.filter({ !$0 }) { problems.append("The cards that need help are not first") }

        let contents = cards.map { [$0.card.kind.rawValue, plain($0.card.prompt), plain($0.card.answer)] }
        if Set(contents).count != cards.count { problems.append("The same card is there twice") }

        for one in cards {
            let card = one.card
            func blank(_ text: String) -> Bool { text.allSatisfy(\.isWhitespace) }
            if let words = one.originalWords {
                // Always half-filled, never a guess.
                if card.kind != .flashcard || !card.wrong.isEmpty || blank(card.prompt) == blank(card.answer) {
                    problems.append("Needs help, but is not a flashcard with one side: \(card)")
                }
                if blank(words) || !text.contains(plain(words)) { problems.append("The original words are not in the notes: \(words)") }
                if !text.contains(plain(card.prompt + card.answer)) { problems.append("Made up: \(card)") }
                continue
            }
            if ([card.prompt, card.answer] + card.wrong).contains(where: blank) { problems.append("Not full: \(card)") }
            let wrong = [CardKind.multipleChoice: 3, .thisOrThat: 1][card.kind] ?? 0
            if card.wrong.count != wrong { problems.append("\(card.wrong.count) wrong answers instead of \(wrong): \(card)") }
            let answers = Set(([card.answer] + card.wrong).map { $0.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) })
            if answers.count != wrong + 1 { problems.append("The same answer twice: \(card)") }
            if card.kind == .trueFalse {
                if !["true", "false"].contains(card.answer) { problems.append("Not true or false: \(card)") }
            } else {
                for answer in [card.answer] + card.wrong where !isInNotes(answer) { problems.append("Not in the notes: \"\(answer)\" in \(card)") }
            }
            if card.kind == .flashcard || card.wrong.count > 0 {
                let sides = [card.prompt, card.answer].map(plain)
                if sides.contains(where: Self.pronouns.contains) { problems.append("A term that is only it, this or that: \(card)") }
                if sides.contains(where: { $0 == "http" || $0 == "https" }) { problems.append("Split a web address: \(card)") }
            }
        }
        return problems
    }

    /// In the notes as whole words. Chinese and Japanese have no spaces, so there any place counts.
    private func isInNotes(_ answer: String) -> Bool {
        let answer = plain(answer)
        if answer.isEmpty { return true }  // only emoji: the check for blank texts is somewhere else
        func joins(_ a: Character?, _ b: Character?) -> Bool {
            guard let a, let b, a.isLetter || a.isNumber, b.isLetter || b.isNumber else { return false }
            return [a, b].allSatisfy { $0.unicodeScalars.allSatisfy { $0.value < 0x2E80 } }
        }
        var from = text.startIndex
        while let found = text.range(of: answer, range: from..<text.endIndex) {
            let before = found.lowerBound == text.startIndex ? nil : text[text.index(before: found.lowerBound)]
            let after = found.upperBound == text.endIndex ? nil : text[found.upperBound]
            if !joins(before, answer.first), !joins(answer.last, after) { return true }
            from = text.index(after: found.lowerBound)
        }
        return false
    }

    /// What the card says is what the notes say.
    private func truth(_ card: Card) -> [String] {
        let prompt = plain(card.prompt), answer = plain(card.answer)
        switch card.kind {
        case .flashcard:
            return isSaid(prompt, answer) ? [] : ["The notes do not say this: \(card)"]
        case .multipleChoice, .thisOrThat:
            var problems = isSaid(answer, prompt) ? [] : ["The notes do not say this: \(card)"]
            for wrong in card.wrong.map(plain) where truths.contains(where: { $0.term == wrong && $0.meaning == prompt }) {
                problems.append("\"\(wrong)\" is right too: \(card)")
            }
            return problems
        case .trueFalse:
            let isTrue = states(prompt)
            if card.answer == "false" { return isTrue ? ["This statement is true: \(card)"] : [] }
            let isFine = isTrue || lines.contains { $0.contains(prompt) } || isSaidInOtherWords(prompt)
            return isFine ? [] : ["The notes do not say this: \(card)"]
        }
    }

    /// The two are a fact we know, or stand together on one line or two lines after each other.
    private func isSaid(_ one: String, _ other: String) -> Bool {
        if truths.contains(where: { ($0.term == one && $0.meaning == other) || ($0.isQuestion && $0.term == other && $0.meaning == one) }) { return true }
        // A term of the lists above has its own meaning. Another one is wrong, even when the two stand together.
        if truths.contains(where: { $0.term == one }), truths.contains(where: { $0.meaning == other }) { return false }
        return lines.indices.contains { n in
            let near = lines[n] + " " + (n + 1 < lines.count ? lines[n + 1] : "")
            return near.contains(one) && near.contains(other)
        }
    }

    /// The statement joins a term to one of its own meanings. The longest term counts: "amino acid" is not "acid".
    private func states(_ statement: String) -> Bool {
        if let term = truths.map(\.term).filter(statement.hasPrefix).max(by: { $0.count < $1.count }),
           truths.contains(where: { $0.term == term && statement.hasSuffix($0.meaning) }) { return true }
        // "The study of the stars is called astronomy", and a question with its answer.
        if let term = truths.map(\.term).filter(statement.hasSuffix).max(by: { $0.count < $1.count }),
           truths.contains(where: { $0.term == term && statement.hasPrefix($0.meaning) }) { return true }
        return false
    }

    /// For a fact that is not in our lists: all its words stand on one line, apart from the word that joins them.
    private func isSaidInOtherWords(_ statement: String) -> Bool {
        func words(_ text: String) -> Set<String> { Set(text.split(separator: " ").map { plain(String($0)) }.filter { !$0.isEmpty }) }
        let said = words(statement).subtracting(["is", "are", "was", "were", "means", "called", "a", "an", "the"])
        // Not when it mixes up facts that we do know.
        if truths.contains(where: { statement.hasPrefix($0.term) }), truths.contains(where: { statement.hasSuffix($0.meaning) }) { return false }
        return lines.contains { said.isSubset(of: words($0)) }
    }

    /// Under four facts no multiple choice, with one fact only a flashcard. Every fact is one card.
    private func numberOfFacts(_ cards: [Card]) -> [String] {
        var problems: [String] = []
        if cards.count < 4, cards.contains(where: { $0.kind == .multipleChoice }) { problems.append("Multiple choice from \(cards.count) facts") }
        if cards.count == 1, cards[0].kind != .flashcard { problems.append("One fact, but no flashcard: \(cards[0])") }
        return problems
    }

    // MARK: For this note

    /// Every fact has a card of its own. A false statement could be about two facts, so the cards are handed out:
    /// when the only card for a fact is taken, the fact that has it looks for another one.
    private func missingFacts(_ cards: [Card]) -> [String] {
        var problems: [String] = []
        if let wanted = note.cards, cards.count != wanted { problems.append("\(cards.count) full cards instead of \(wanted)") }
        let sides = cards.map { (kind: $0.kind, isTrue: $0.answer == "true", prompt: plain($0.prompt), answer: plain($0.answer)) }
        let possible = facts.map { fact in
            sides.indices.filter { n in
                let card = sides[n]
                switch card.kind {
                case .flashcard:
                    return (card.prompt == fact.term && card.answer == fact.meaning)
                        || (fact.isQuestion && card.prompt == fact.meaning && card.answer == fact.term)
                case .multipleChoice, .thisOrThat:
                    return card.answer == fact.term && card.prompt.contains(fact.meaning)
                case .trueFalse:
                    let hasTerm = card.prompt.contains(fact.term), hasMeaning = card.prompt.contains(fact.meaning)
                    return card.isTrue ? hasTerm && hasMeaning : hasTerm || hasMeaning
                }
            }
        }
        var owner: [Int: Int] = [:]  // the card, and the fact that has it
        func findCard(for fact: Int, seen: inout Set<Int>) -> Bool {
            for card in possible[fact] where seen.insert(card).inserted {
                guard let other = owner[card] else { owner[card] = fact; return true }
                if findCard(for: other, seen: &seen) { owner[card] = fact; return true }
            }
            return false
        }
        for n in facts.indices {
            var seen: Set<Int> = []
            if !findCard(for: n, seen: &seen) { problems.append("No card for \"\(note.facts[n].term)\" = \"\(note.facts[n].meaning)\"") }
        }
        return problems
    }

    private func needsHelp(_ cards: [DraftCard]) -> [String] {
        note.help.filter { wanted in
            !cards.contains { plain($0.card.prompt + $0.card.answer) == plain(wanted) && plain($0.originalWords ?? "").contains(plain(wanted)) }
        }.map { "Not under Needs your help: \($0)" }
    }

    private func forbidden(_ cards: [Card]) -> [String] {
        let sides = Set(note.neverASide.map(plain))
        var problems: [String] = []
        for card in cards {
            let texts = [card.prompt, card.answer] + card.wrong
            for never in note.neverInCard where texts.contains(where: { $0.contains(never) }) { problems.append("\"\(never)\" is on a card: \(card)") }
            for side in texts where sides.contains(plain(side)) { problems.append("\"\(side)\" is a side of a card: \(card)") }
        }
        return problems
    }

    /// The list holds lines of the notes, in their order. A skipped sentence may be listed alone or with its whole line.
    private func skippedLines(_ skipped: [String]) -> [String] {
        var problems: [String] = []
        if let wanted = note.skippedCount, skipped.count != wanted { problems.append("\(skipped.count) skipped lines instead of \(wanted): \(skipped.prefix(5))") }
        let listed = skipped.map(plain)
        for line in note.skipped where !listed.contains(where: { $0.contains(plain(line)) }) { problems.append("Not listed as skipped: \(line)") }
        for line in note.notListed where listed.contains(plain(line)) { problems.append("Listed as skipped: \(line)") }
        var from = text.startIndex
        for (line, original) in zip(listed, skipped) {
            if original.allSatisfy({ $0.isWhitespace || "|:-=".contains($0) }) { problems.append("A blank or table line is listed: \"\(original)\""); continue }
            guard let found = text.range(of: line, range: from..<text.endIndex) else {
                problems.append("Skipped, but not in the notes or not in order: \(original)")
                continue
            }
            from = found.lowerBound
        }
        return problems
    }
}
