import Foundation

/// Looks for a term and its meaning in one sentence.
struct SentenceReader {
    let settings: QuestionMakerSettings
    // Patterns are kept: building one takes longer than using it.
    // A dash that touches the word before it is no link in front of "is" or another dash: "Cl- is", "Cl- - chloride".
    private let links = #/\s+(?:is|are|was|were)\s+(?:also\s+|often\s+|sometimes\s+|usually\s+)?called\s+|\s+(?:is|are|was|were|means)(?:\s+that)?\s+|\s*[:：]+(?:[-–—](?!\p{Sc}?\.?\d))?\s*|\s+[-–—]{1,2}\s+|[-–—]{1,2}\s+(?!(?:is|are|was|were|means)\s|[-–—]\s)/#
        .ignoresCase()
    private let commaInside = #/,(?!\s*\d)/#

    init(settings: QuestionMakerSettings) { self.settings = settings }

    /// The first place in the sentence where a link has a good term and a good meaning beside it.
    func fact(in sentence: String, line: String) -> Fact? {
        for match in sentence.matches(of: links) {
            let before = String(sentence[..<match.range.lowerBound]), after = String(sentence[match.range.upperBound...])
            let words = match.output.lowercased().trimmed
            if words.saysSomething {
                let link: Fact.Link = words.hasSuffix("called") ? .called(words) : .verb(words)
                if let fact = sentenceFact(before, link, after, line: line) { return fact }
            } else if isLabelMark(String(match.output), before: before, after: after) {
                // "Note: enzymes are proteins". The word in front is about the notes. What comes behind can still be a fact.
                if NoteWords.asides.contains(NoteWords.key(before)) { return fact(in: after, line: line) }
                if let fact = labelFact(before, after, line: line) { return fact }
            }
        }
        return nil
    }

    /// Osmosis: movement of water.
    func labelFact(_ term: String, _ meaning: String, line: String) -> Fact? {
        let term = term.withoutEndMarks, meaning = meaning.withoutEndMarks
        return isTerm(term) && isMeaning(meaning) ? Fact(term: term, link: .label, meaning: meaning, line: line) : nil
    }

    /// The question is what is known, its answer is what the cards ask for.
    func questionFact(_ question: String, _ answer: String, line: String) -> Fact? {
        let answer = answer.withoutEndMarks
        return isMeaning(question) && isMeaning(answer) ? Fact(term: answer, link: .question, meaning: question, line: line) : nil
    }

    /// Osmosis is the movement of water. The movement of water is called osmosis.
    private func sentenceFact(_ before: String, _ link: Fact.Link, _ after: String, line: String) -> Fact? {
        let words = NoteWords.plain(before)
        guard let first = words.first, let last = words.last, !NoteWords.pointing.contains(first), !NoteWords.opening.contains(first),
              !NoteWords.unfinished.contains(last), !NoteWords.asides.contains(NoteWords.key(before)) else { return nil }
        let before = before.withoutEndMarks, after = after.withoutEndMarks
        if case .called = link {
            return isTerm(after) && isMeaning(before) ? Fact(term: after, link: link, meaning: before, line: line) : nil
        }
        // A second verb in the term: "The dog that is big is ...".
        guard NoteWords.verbs.isDisjoint(with: words) else { return nil }
        return isTerm(before) && isMeaning(after) ? Fact(term: before, link: link, meaning: after, line: line) : nil
    }

    /// Short, whole, and not a word that points at something else. "IT" in capitals is a term.
    func isTerm(_ text: String) -> Bool {
        let words = NoteWords.plain(text)
        guard let first = words.first, text.saysSomething, words.count <= settings.termWords, text.count <= settings.termLetters else { return false }
        let isShortForm = text.prefix(first.count).allSatisfy(\.isUppercase)
        return (isShortForm || !NoteWords.pointing.contains(first)) && !NoteWords.asides.contains(NoteWords.key(text))
            && text.firstMatch(of: commaInside) == nil  // "July 4, 1776" is one term, "After the war, two things" is not
            && text.hasWholeBrackets && !isAddress(text)
    }

    func isMeaning(_ text: String) -> Bool {
        text.saysSomething && NoteWords.plain(text).count <= settings.meaningWords && text.count <= settings.meaningLetters && !isAddress(text)
    }

    /// Not the colon of 10:30 or of a web address, not the dash of 1914 - 1918 or of "pre- and post-war".
    /// Nor a dash that can be a sign: "Absolute zero :- 273 °C", "Cl- chloride ion".
    private func isLabelMark(_ mark: String, before: String, after: String) -> Bool {
        guard before.hasWholeBrackets, let left = before.last, let right = after.first else { return false }
        let isColon = mark.contains { ":：".contains($0) }
        if isColon, mark.contains(where: NoteSigns.dashes.contains), NoteSigns.startsWithAmount(after) { return false }
        if isColon { return !(mark.count == 1 && (left.isNumber && right.isNumber || "/)(".contains(right))) }
        let wordBefore = before.split(separator: " ").last ?? "", wordAfter = NoteWords.plain(after).first ?? ""
        let number = wordBefore.drop(while: NoteSigns.isSign), isSigned = number.count < wordBefore.count
        if number.allSatisfy(\.isNumber), right.isNumber || isSigned && after.drop(while: NoteSigns.isSign).first?.isNumber == true { return false }
        if mark.first?.isWhitespace == false, NoteSigns.looksLikeIon(before) { return false }
        return mark.first?.isWhitespace == true || !NoteWords.joining.contains(wordAfter)
    }

    private func isAddress(_ text: String) -> Bool { text.contains("://") || text.contains("www.") }
}
