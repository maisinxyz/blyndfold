import Foundation

/// The words the rules method looks for, and how texts are compared.
enum NoteWords {
    /// They point at something else in the notes, so the sentence says nothing alone.
    static let pointing: Set = ["it", "it's", "its", "this", "that", "these", "those", "they", "their", "he", "she", "his", "her", "him", "them",
                                "we", "our", "you", "your", "i", "my", "there", "here", "such", "see"]
    /// A sentence that starts with one of these does not start with its term.
    static let opening: Set = ["if", "when", "while", "because", "although", "though", "since", "until", "after", "before", "during", "as", "so",
                               "but", "and", "or", "then", "also", "however", "therefore", "thus", "in", "on", "at", "by", "for", "from", "with",
                               "without", "under", "through", "between", "despite", "unlike", "to",
                               "what", "who", "which", "where", "why", "how", "not", "one", "some", "many", "most", "other", "others", "both"]
    /// The term is cut off when it ends with one of these: "Mitochondria that | are found in cells".
    static let unfinished: Set = ["which", "that", "who", "and", "or", "but", "of", "it", "they", "he", "she", "this", "these", "those", "there",
                                  "what", "where", "when", "not", "if", "because", "as", "you", "we", "i"]
    static let verbs: Set = ["is", "are", "was", "were", "means"]
    static let joining: Set = ["and", "or", "to"]
    static let negative: Set = ["not", "no", "never"]
    /// Every question word, and the one it counts as: their answers can stand against each other.
    private static let questionWords = ["who": "who", "whom": "who", "whose": "who", "what": "what", "which": "what",
                                        "where": "where", "when": "when", "why": "why", "how": "how"]
    /// Behind "how" they ask for something else than the way it goes.
    private static let amounts: Set = ["many", "much", "long", "old", "far", "often", "big", "large", "tall", "high", "deep", "fast", "heavy", "hot"]
    private static let articles: Set = ["a", "an", "the"]

    /// "Note: ...", "Homework: ...": words about the notes, not terms.
    static let asides = keys("note", "nb", "n.b", "remember", "important", "tip", "reminder", "example", "for example", "homework", "source",
                             "exam", "test", "quiz", "date", "name", "teacher", "due", "to do", "todo", "definition", "hint", "warning", "see",
                             "fact", "fun fact", "key point", "summary", "answer", "e.g", "the exam", "the test", "the quiz")
    /// The first row of a table.
    static let columnNames = keys("term", "word", "name", "concept", "definition", "meaning", "description", "explanation", "translation",
                                  "question", "answer", "what it means", "key term", "vocabulary")

    /// The words as they are, in small letters, without the marks around them.
    static func plain(_ text: String) -> [String] {
        text.lowercased().split(whereSeparator: \.isWhitespace)
            .map { $0.trimmingCharacters(in: marks) }.filter { !$0.isEmpty }
    }

    /// The words for comparing: no article in front, no plural s, one way to write a sign.
    static func compared(_ text: String) -> [String] {
        let words = plain(NoteSigns.sameWay(text))
        let bare = words.first.map(articles.contains) == true && words.count > 1 ? Array(words.dropFirst()) : words
        return bare.map { $0.count > 3 && $0.hasSuffix("s") ? String($0.dropLast()) : $0 }
    }

    static func key(_ text: String) -> String { compared(text).joined(separator: " ") }

    /// What the question asks for: "who", "how many". nil when it has no such word, like "Is water wet?".
    static func questionWord(in question: String) -> String? {
        let words = plain(question).map { String($0.prefix { !"'’".contains($0) }) }  // who's
        guard let place = words.firstIndex(where: { questionWords[$0] != nil }), let word = questionWords[words[place]] else { return nil }
        guard word == "how", place + 1 < words.count, amounts.contains(words[place + 1]) else { return word }
        return "how " + words[place + 1]
    }

    private static func keys(_ texts: String...) -> Set<String> { Set(texts.map(key)) }

    /// Not "+" and "-": Na+ is not Na.
    private static let marks = CharacterSet(charactersIn: ".,;:!?()[]{}\"'“”‘’«»。，；：！？؟،")
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var saysSomething: Bool { contains { $0.isLetter || $0.isNumber } }
    var hasNumber: Bool { contains(where: \.isNumber) }
    var hasWholeBrackets: Bool { filter { $0 == "(" }.count == filter { $0 == ")" }.count }
    var endsWithQuestionMark: Bool { last.map("?？؟".contains) == true }

    /// Without the marks at the end of a sentence, and without loose separators at both ends. The last point of "U.S." belongs
    /// to it, and so does a dash that touches the text ("-5", "-ase", "Cl-") or stands beside a number or an ion: "- 273", "2 -".
    var withoutEndMarks: String {
        func isLooseDash(_ sign: Character?, beside: Character?) -> Bool { sign.map("-–—".contains) == true && beside?.isWhitespace != false }
        func endsWithValue(_ text: Substring) -> Bool { text.last?.isNumber == true || NoteSigns.looksLikeIon(text) }
        var text = Substring(trimmed)
        while let first = text.first, first.isWhitespace || ",;:：".contains(first) || isLooseDash(first, beside: text.dropFirst().first) {
            if isLooseDash(first, beside: text.dropFirst().first), NoteSigns.startsWithAmount(text.dropFirst()) || NoteSigns.startsWithVariable(text.dropFirst()) { break }
            text = text.dropFirst()
        }
        while let last = text.last, last.isWhitespace || ".!;,:：。！；，।".contains(last) || isLooseDash(last, beside: text.dropLast().last) {
            if isLooseDash(last, beside: text.dropLast().last), endsWithValue(text.dropLast().trimmedEnd) { break }
            let word = text.dropLast().split(separator: " ").last ?? ""
            if last == ".", word.contains("."), word.last != "." { break }
            text = text.dropLast()
        }
        return String(text).trimmed
    }
}

private extension Substring {
    var trimmedEnd: Substring { self[..<(lastIndex { !$0.isWhitespace }.map(index(after:)) ?? startIndex)] }
}
