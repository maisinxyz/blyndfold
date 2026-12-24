import Foundation

/// The words the rules method looks for, and how texts are compared.
enum NoteWords {
    /// They point at something else in the notes, so the sentence says nothing alone.
    static let pointing: Set = ["it", "it's", "its", "this", "that", "these", "those", "they", "their", "he", "she", "his", "her", "him", "them",
                                "we", "our", "you", "your", "i", "my", "there", "here", "such", "see"]
    /// A sentence that starts with one of these does not start with its term.
    static let opening: Set = ["if", "when", "while", "because", "although", "though", "since", "until", "after", "before", "during", "as", "so",
                               "but", "and", "or", "then", "also", "however", "therefore", "thus", "in", "on", "at", "by", "for", "from", "with", "without", "under", "through", "between", "despite", "unlike", "to",
                               "what", "who", "which", "where", "why", "how", "not", "one", "some", "many", "most", "other", "others", "both"]
    /// The term is cut off when it ends with one of these: "Mitochondria that | are found in cells".
    static let unfinished: Set = ["which", "that", "who", "and", "or", "but", "of", "it", "they", "he", "she", "this", "these", "those", "there",
                                  "what", "where", "when", "not", "if", "because", "as", "you", "we", "i"]
    static let verbs: Set = ["is", "are", "was", "were", "means"]
    static let joining: Set = ["and", "or", "to"]
    static let negative: Set = ["not", "no", "never"]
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

    /// The words for comparing: no article in front, no plural s.
    static func compared(_ text: String) -> [String] {
        let words = plain(text)
        let bare = words.first.map(articles.contains) == true && words.count > 1 ? Array(words.dropFirst()) : words
        return bare.map { $0.count > 3 && $0.hasSuffix("s") ? String($0.dropLast()) : $0 }
    }

    static func key(_ text: String) -> String { compared(text).joined(separator: " ") }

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

    /// Without the marks at the end of a sentence or in front of it. The last point of "U.S." belongs to it.
    var withoutEndMarks: String {
        var text = Substring(trimmed).drop { ",;:：-–—".contains($0) || $0.isWhitespace }
        while let last = text.last, ".!;,。！；，।".contains(last) {
            let word = text.dropLast().split(separator: " ").last ?? ""
            if last == ".", word.contains("."), word.last != "." { break }
            text = text.dropLast()
        }
        return String(text).trimmed
    }
}
