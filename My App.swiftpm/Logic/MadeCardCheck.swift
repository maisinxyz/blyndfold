import Foundation

/// Checks the cards a model made from notes (engineering-spec 3.8). A model can make things up, so a card with an answer
/// that is not in the notes is dropped, like one that cannot be asked. It cannot see whether a true or false card is right.
struct MadeCardCheck {
    private let notes: String

    init(notes: String) { self.notes = Self.plain(NoteSigns.sameWay(notes, bulletsAtStart: true)) }

    /// The good cards in the same order, with new ids: a model may repeat an id, or use one of another set.
    func passed(_ cards: [DraftCard]) -> [DraftCard] {
        var seen = Set<[String]>()
        // The same statement as true and as false: one of them is wrong, and nothing here can tell which. Both go.
        let statements = cards.map(\.card).filter { $0.kind == .trueFalse && isGood($0) }
        let unsure = Set(statements.filter { $0.answer == "true" }.map { Self.key($0.prompt) })
            .intersection(statements.filter { $0.answer == "false" }.map { Self.key($0.prompt) })
        return cards.compactMap { made in
            var card = made.card
            guard isGood(card), !(card.kind == .trueFalse && unsure.contains(Self.key(card.prompt))), seen.insert([Self.choice(card.prompt), Self.choice(card.answer)]).inserted else { return nil }
            card.id = UUID()
            if card.kind == .flashcard || card.kind == .trueFalse { card.wrong = [] }  // these types show none
            return DraftCard(id: card.id, card: card, originalWords: made.originalWords, textAnswer: nil)
        }
    }

    private func isGood(_ card: Card) -> Bool {
        guard !Self.key(card.prompt).isEmpty else { return false }
        switch card.kind {
        case .trueFalse: return CardPicker.trueFalseAnswers.contains(card.answer)
        case .flashcard: return isInNotes(card.answer)
        case .thisOrThat: return hasDifferentAnswers(card, count: 2) && isInNotes(card.answer)
        case .multipleChoice: return hasDifferentAnswers(card, count: 4) && isInNotes(card.answer)
        }
    }

    private func hasDifferentAnswers(_ card: Card, count: Int) -> Bool {
        let answers = ([card.answer] + card.wrong).map(Self.choice)
        return answers.count == count && Set(answers).count == count && !answers.contains("")
    }

    // MARK: Finding an answer

    private func isInNotes(_ answer: String) -> Bool {
        let answer = Self.key(answer)
        guard !answer.isEmpty else { return false }
        var rest = notes.startIndex..<notes.endIndex
        while let place = notes.range(of: answer, options: .literal, range: rest) {
            if isWhole(place) { return true }
            rest = notes.unicodeScalars.index(after: place.lowerBound)..<notes.endIndex
        }
        return false
    }

    /// Whether the text at this place is not a piece of a longer word or number.
    private func isWhole(_ place: Range<String.Index>) -> Bool {
        let letters = notes.unicodeScalars
        let before = letters[..<place.lowerBound].suffix(2), after = letters[place.upperBound...].prefix(2)
        guard let first = letters[place].first, let last = letters[place].last else { return false }
        // "-5", "-$5" and "<5" are other numbers than "5". In "1914-1918" the line is no minus.
        var front = letters[..<place.lowerBound].suffix(3)
        if front.last?.isCurrency == true { front.removeLast() }
        if first.isDigit || first.isCurrency, let sign = front.popLast() {
            if "±<>≤≥".unicodeScalars.contains(sign) || (sign == "-" && front.last?.isPartOfWord != true) { return false }
        }
        if hasCharge(place, after) || isPieceOfNumber(place, after) { return false }
        return !Self.goesOn(last, Array(after)) && !Self.goesOn(first, before.reversed())
    }

    /// "Na" in "Na+", "Cl" in "Cl-", "SO4 2" in "SO4 2-". Not "Osmosis" in "Osmosis- movement". Capitals are gone here, so a short word can be an ion.
    private func hasCharge(_ place: Range<String.Index>, _ after: String.UnicodeScalarView.SubSequence) -> Bool {
        guard let sign = after.first, after.dropFirst().first?.isPartOfWord != true, notes[place].last?.isLetter == true || notes[place].last?.isNumber == true
        else { return false }
        if sign == "+" { return true }
        let word = notes[..<place.upperBound].split(separator: " ").last ?? ""
        return sign == "-" && (word.count <= 2 || word.last?.isNumber == true)
    }

    /// "10" in "10^3", "10 m" in "10 m/s", "5" in ".5", "5%" and "$5", "000" in "1 000".
    private func isPieceOfNumber(_ place: Range<String.Index>, _ after: String.UnicodeScalarView.SubSequence) -> Bool {
        let answer = notes[place], before = notes[..<place.lowerBound].suffix(2)
        guard answer.hasNumber else { return false }
        if let sign = after.first, "^/".unicodeScalars.contains(sign), after.dropFirst().first.map({ $0.isPartOfWord || $0 == "-" }) == true { return true }
        if answer.last?.isNumber == true, after.first.map("%°".unicodeScalars.contains) == true { return true }
        guard answer.first?.isNumber == true else { return false }
        if before.last?.isCurrencySymbol == true { return true }
        if before.last == ".", before.count < 2 || before.first?.isWhitespace == true || before.first?.isPunctuation == true || before.first == "-" { return true }
        return before.last == " " && before.first?.isNumber == true && answer.prefix(while: \.isNumber).count == 3
    }

    /// Whether the word at this edge goes on. `outside` is what stands next to it, the nearest first.
    private static func goesOn(_ edge: Unicode.Scalar, _ outside: [Unicode.Scalar]) -> Bool {
        guard edge.isPartOfWord, let near = outside.first else { return false }
        if near.isPartOfWord { return !edge.isWrittenWithoutSpaces && !near.isWrittenWithoutSpaces }
        guard outside.count > 1, outside[1].isPartOfWord else { return false }
        let areDigits = edge.isDigit && outside[1].isDigit
        if near == "'", edge == "n", outside[1] == "t" { return true }  // "isn't". "Newton's" is still Newton
        switch near {
        case "-": return !areDigits      // "non-metal" is one word, "1914-1918" is two years
        case ".", ",": return areDigits  // "3.5", "1,000"
        default: return false
        }
    }

    // MARK: What does not count

    /// Lower case, one space between words, and one kind of quote and hyphen: a model often types others than the notes.
    private static func plain(_ text: String) -> String {
        let signs: [Character: Character] = ["’": "'", "‘": "'", "“": "\"", "”": "\"", "‐": "-", "‑": "-", "–": "-", "−": "-"]
        return String(text.map { signs[$0] ?? $0 }).split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .lowercased().precomposedStringWithCanonicalMapping
    }

    /// The key, but "TT" and "Tt" are two answers, and "5 m" and "5.0m" one.
    private static func choice(_ text: String) -> String {
        let text = text.trimmed
        return text.isShortSymbol && text.allSatisfy(\.isLetter) ? text : key(text).split(separator: " ").flatMap { NoteWords.sameNumber(String($0)) }.joined(separator: " ")
    }

    /// For comparing two texts: also without the quotes around them and the marks at the end.
    private static func key(_ text: String) -> String {
        let quotes: Set<Character> = ["\"", "'", " ", "«", "»", "¿", "¡"]
        let ends = quotes.union([".", ",", ";", ":", "!", "?", "…", "。", "，", "；", "：", "！", "？", "؟", "،", "؛", "۔", "।", "॥"])
        let rest = plain(NoteSigns.sameWay(text)).drop(while: quotes.contains)
        guard let last = rest.lastIndex(where: { !ends.contains($0) }) else { return "" }
        return String(rest[...last])
    }
}

private extension Unicode.Scalar {
    var isDigit: Bool { properties.numericType == .decimal }
    var isCurrency: Bool { properties.generalCategory == .currencySymbol }
}
