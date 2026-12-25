import Foundation

/// Looks for a term and its meaning in one sentence.
struct SentenceReader {
    let settings: QuestionMakerSettings
    // Patterns are kept: building one takes longer than using it.
    // A dash that touches the word before it is no link in front of "is" or another dash: "Cl- is", "Cl- - chloride".
    private let links = #/\s+(?:is|are|was|were)\s+(?:also\s+|often\s+|sometimes\s+|usually\s+)?called\s+|\s+(?:is|are|was|were|means)(?:\s+that)?\s+|\s*[:：]+(?:[-–—](?!\p{Sc}?\.?\d))?\s*|\s+[-–—]{1,2}\s+|[-–—]{1,2}\s+(?!(?:is|are|was|were|means)\s|[-–—=]\s)|\s+=\s+|=(?=\p{L}|\d+\s\p{L})/#
        .ignoresCase()
    private let commaInside = #/,(?!\s*\d)/#
    private let secondLabel = #/[,;，；][^,;:：]+(?:[:：]|[^\d\s]\s[-–—=])\s/#  // "Freezer: -18 °C, fridge: 4 °C", "Cathode - negative, anode - positive"
    // "Paris is the capital of France, Rome is the capital of Italy"
    private let secondSentence = #/[,;]\s+(?!(?:which|who|whose|that|where|when|because|if|as|e\.g\.)\s)[^,;]+\s(?:is|are|was|were|means)\s/#.ignoresCase()

    init(settings: QuestionMakerSettings) { self.settings = settings }

    /// The first place in the sentence where a link has a good term and a good meaning beside it.
    /// Only its start is read, because what stands before a link may not be long. Else a page without full stops takes minutes.
    func fact(in sentence: String, line: String) -> Fact? {
        let far = 2 * settings.meaningLetters  // with room for spaces and marks
        let hasOneEqualsSign = sentence.count { $0 == "=" } == 1
        var equal: Fact?  // from "=", used when no "is" or colon behind it fits: "F = ma is Newton's second law"
        for match in sentence.prefix(far).matches(of: links) {
            let before = String(sentence[..<match.range.lowerBound]), rest = sentence[match.range.upperBound...]
            let words = match.output.lowercased().trimmed
            let isAside = !words.saysSomething && NoteWords.asides.contains(NoteWords.key(before))
            guard isAside || rest.index(rest.startIndex, offsetBy: far, limitedBy: rest.endIndex) == nil else { continue }
            let after = String(rest)
            if words.saysSomething {
                let link: Fact.Link = words.hasSuffix("called") ? .called(words) : .verb(words)
                if let fact = sentenceFact(before, link, after, line: line) {
                    return after.firstMatch(of: secondSentence) == nil ? fact : nil
                }
            } else if isLabelMark(String(match.output), before: before, after: after) {
                // "Note: enzymes are proteins". The word in front is about the notes. What comes behind can still be a fact.
                if isAside { return fact(in: after, line: line) }
                let isEqual = words == "="
                if isEqual, !hasOneEqualsSign { return nil }
                if equal != nil, !words.contains(where: { ":：".contains($0) }) { continue }  // the dash in "v = d - t" is a minus
                guard let fact = labelFact(before, after, line: line) else { continue }
                if fact.meaning.firstMatch(of: secondLabel) != nil { return nil }
                if !isEqual { return fact }
                equal = fact
            }
        }
        return equal
    }

    /// Osmosis: movement of water.
    func labelFact(_ term: String, _ meaning: String, line: String) -> Fact? {
        let term = term.withoutEndMarks, meaning = meaning.trimmed.isOneSign ? meaning.trimmed : meaning.withoutEndMarks
        return isTerm(term, ofLabel: true) && (isMeaning(meaning) || meaning.isOneSign) ? Fact(term: term, link: .label, meaning: meaning, line: line) : nil
    }

    /// The two facts of "Melting point: -39 °C; boiling point: 357 °C". Empty when one of the parts is something else.
    func factsBetweenSemicolons(in sentence: String, line: String) -> [Fact] {
        let parts = sentence.split(separator: ";").map { String($0).trimmed }
        guard parts.count > 1 else { return [] }
        let facts = parts.compactMap { part -> Fact? in
            guard let fact = fact(in: part, line: line), let first = NoteWords.plain(fact.term).first, !NoteWords.opening.contains(first) else { return nil }
            return fact
        }
        return facts.count == parts.count ? facts : []
    }

    /// A heading that says something: "Osmosis: movement of water". Not "Biology: cells".
    func isHeadingWithFact(_ text: String) -> Bool {
        guard let fact = fact(in: text, line: "") else { return false }
        return fact.link != .label || NoteWords.plain(fact.meaning).count >= settings.specificWords
    }

    /// The question is what is known, its answer is what the cards ask for.
    func questionFact(_ question: String, _ answer: String, line: String) -> Fact? {
        let answer = answer.withoutEndMarks
        return isMeaning(question) && isMeaning(answer) ? Fact(term: answer, link: .question, meaning: question, line: line) : nil
    }

    /// Osmosis is the movement of water. The movement of water is called osmosis.
    private func sentenceFact(_ before: String, _ link: Fact.Link, _ after: String, line: String) -> Fact? {
        let words = NoteWords.plain(before)
        guard let first = words.first, let last = words.last, !NoteWords.pointing.contains(first), !NoteWords.opening.contains(first) || before.trimmed.lowercased().hasPrefix("no. "),
              !NoteWords.unfinished.contains(last), !NoteWords.asides.contains(NoteWords.key(before)) else { return nil }
        let isCutOff = after.trimmed.last.map(".!".contains) == false && isUnfinished(before + " " + after)  // "openings that let air in." is whole
        let before = before.withoutEndMarks, after = after.withoutEndMarks
        if case .called = link {
            return isTerm(after) && isMeaning(before) ? Fact(term: after, link: link, meaning: before, line: line) : nil
        }
        // A second verb in the term: "The dog that is big is ...". Half a thought: "Newton said that gravity is ...".
        guard NoteWords.verbs.isDisjoint(with: words), !words.contains("that") else { return nil }
        return isTerm(before) && isMeaning(after) && !isCutOff ? Fact(term: before, link: link, meaning: after, line: line) : nil
    }

    /// Short, whole, and not a word that points at something else. "IT" in capitals is a term, and so is the whole
    /// label of "you: tú".
    func isTerm(_ text: String, ofLabel: Bool = false) -> Bool {
        let words = NoteWords.plain(text)
        guard let first = words.first, text.saysSomething, words.count <= settings.termWords, text.count <= settings.termLetters else { return false }
        let isShortForm = text.prefix(first.count).allSatisfy(\.isUppercase)
        return (isShortForm || (ofLabel && words.count == 1) || !NoteWords.pointing.contains(first)) && !NoteWords.asides.contains(NoteWords.key(text))
            && text.firstMatch(of: commaInside) == nil  // "July 4, 1776" is one term, "After the war, two things" is not
            && text.hasWholeBrackets && !isAddress(text)
    }

    func isMeaning(_ text: String) -> Bool {
        text.saysSomething && NoteWords.plain(text).count <= settings.meaningWords && text.count <= settings.meaningLetters && !isAddress(text)
    }

    /// "Designed by", "fought in the year": the rest stood on another line. "On" alone can be a meaning.
    func isUnfinished(_ text: String) -> Bool {
        let words = text.split(separator: " ")
        guard words.count > 1, let last = NoteWords.plain(String(words[words.count - 1])).last else { return false }
        return NoteWords.goingOn.contains(last) || NoteWords.plain(words.suffix(3).joined(separator: " ")) == ["in", "the", "year"]
    }

    /// Not the colon of 10:30 or of a web address, not the dash of 1914 - 1918 or of "pre- and post-war".
    /// Nor a dash that can be a sign: "Absolute zero :- 273 °C", "Cl- chloride ion".
    private func isLabelMark(_ mark: String, before: String, after: String) -> Bool {
        guard before.hasWholeBrackets, let left = before.last, let right = after.first else { return false }
        let isColon = mark.contains { ":：".contains($0) }
        if isColon, mark.contains(where: NoteSigns.dashes.contains), NoteSigns.startsWithAmount(after) { return false }
        if isColon { return !(mark.count == 1 && (left.isNumber && right.isNumber || "/)(".contains(right))) }
        if mark == "=" { return left.isLetter }  // "casa=house"
        if mark.contains("=") { return true }
        // "x - 5 = 0" is a formula, "Second law - F = ma" is a label.
        if after.contains("="), let word = before.split(separator: " ").last.map(String.init), word.isShortSymbol || word.hasNumber { return false }
        let wordBefore = before.split(separator: " ").last ?? "", wordAfter = NoteWords.plain(after).first ?? ""
        let number = wordBefore.drop(while: NoteSigns.isSign), isSigned = number.count < wordBefore.count
        if number.allSatisfy(\.isNumber), right.isNumber || isSigned && after.drop(while: NoteSigns.isSign).first?.isNumber == true { return false }
        // "10 °C - 5 °C"
        let end = NoteWords.compared(before).suffix(2), start = NoteWords.compared(after).prefix(2)
        if end.count == 2, start.count == 2, end.last == start.last, end.first?.isAmount == true, start.first?.isAmount == true { return false }
        if mark.first?.isWhitespace == false, NoteSigns.looksLikeIon(before) { return false }
        return mark.first?.isWhitespace == true || !NoteWords.joining.contains(wordAfter)
    }

    private func isAddress(_ text: String) -> Bool { text.contains("://") || text.contains("www.") }
}

private extension String {
    var isAmount: Bool { hasNumber && NoteSigns.startsWithAmount(drop(while: NoteSigns.isSign)) }
}
