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
                               "what", "who", "which", "where", "why", "how", "not", "one", "some", "many", "most", "other", "others", "both",
                               "no", "few", "all", "every", "each", "any", "another", "only", "several"]
    /// The term is cut off when it ends with one of these: "Mitochondria that | are found in cells".
    static let unfinished: Set = ["which", "that", "who", "and", "or", "but", "of", "it", "they", "he", "she", "this", "these", "those", "there",
                                  "what", "where", "when", "not", "if", "because", "as", "you", "we", "i"]
    static let verbs: Set = ["is", "are", "was", "were", "means"]
    /// No sentence ends with one of these.
    static let goingOn = verbs.union(articles).union(["which", "that", "who", "whose", "and", "or", "but", "of", "because", "to", "into", "from", "with",
                                                      "by", "for", "in", "on", "at", "as", "during", "than", "between", "through", "their", "its", "called"])
    static let joining: Set = ["and", "or", "to"]
    static let negative: Set = ["not", "no", "never", "cannot", "none", "nothing", "nobody", "nowhere", "lack", "lacks"]
    static func isNegative(_ words: some Sequence<String>) -> Bool { words.contains { negative.contains($0) || $0.hasSuffix("n't") || $0.hasSuffix("n’t") } }
    /// Every question word, and the one it counts as: their answers can stand against each other.
    private static let questionWords = ["who": "who", "whom": "who", "whose": "who", "what": "what", "which": "what",
                                        "where": "where", "when": "when", "why": "why", "how": "how"]
    /// Behind "how" they ask for something else than the way it goes.
    private static let amounts: Set = ["many", "much", "long", "old", "far", "often", "big", "large", "tall", "high", "deep", "fast", "heavy", "hot"]
    static let articles: Set = ["a", "an", "the"]
    /// Words of one or two letters that are no symbols when text stands behind them. Any other, such as "kg", is taken for one.
    static let short: Set = ["a", "am", "an", "as", "at", "be", "by", "do", "go", "he", "i", "if", "im", "in", "is", "it", "me", "my", "no", "of", "on",
                             "op", "or", "ox", "so", "to", "up", "us", "we"]

    /// They get a capital in front of a name, "dr Smith". Elsewhere they can be symbols: "dr over dt", "ms per beat".
    static let titles: Set = ["dr", "mr", "ms", "mt", "st"]
    /// Terms that are the same with a capital. Of other short ones nobody can tell: "Mg" and "mg", "Ab" and "ab" are two things [P].
    private static let sameWithCapital: Set = ["ax", "go", "ox", "pi"]
    /// The key of a term, the same for "Ox" and "ox".
    static func withoutCapital(_ key: String) -> String {
        let small = key.lowercased()
        return sameWithCapital.contains(small) && key.dropFirst() == small.dropFirst() ? small : key
    }

    /// "Note: ...", "Homework: ...": words about the notes, not terms.
    static let asides = keys("note", "nb", "n.b", "don't forget", "don’t forget", "remember", "important", "tip", "reminder", "example", "for example", "homework", "source",
                             "exam", "test", "quiz", "date", "name", "teacher", "due", "to do", "todo", "definition", "hint", "warning", "see",
                             "fact", "fun fact", "key point", "summary", "answer", "e.g", "the exam", "the test", "the quiz")
    /// The first row of a table.
    static let columnNames = termNames.union(meaningNames)
    static let termNames = keys("term", "word", "name", "concept", "question", "key term", "vocabulary")
    static let meaningNames = keys("definition", "meaning", "description", "explanation", "translation", "answer", "what it means")

    static let settings = NoteTextSettings()
    private static let numbers = ["one": "1", "two": "2", "three": "3", "four": "4", "five": "5",
                                  "six": "6", "seven": "7", "eight": "8", "nine": "9", "ten": "10"]

    /// The words as they are, in small letters, without the marks around them.
    static func plain(_ text: String) -> [String] {
        text.lowercased().split(whereSeparator: \.isWhitespace)
            .map { word in
                guard let first = word.first, let last = word.last, marks.contains(first) || marks.contains(last) else { return String(word) }
                let front = word.drop(while: marks.contains)
                guard let end = front.lastIndex(where: { !marks.contains($0) }) else { return "" }
                return (first == "." && front.first?.isNumber == true ? "." : "") + front[...end]  // ".5"
            }.filter { !$0.isEmpty }
    }

    /// The words for comparing: no article in front, no plural s, one way to write a sign and a number.
    /// With `keepsSymbols`, "Tt" and "TT" stay different.
    /// `swapsSeparators` gives the other reading of "1,000" and "1.000".
    static func compared(_ text: String, keepsSymbols: Bool = false, swapsSeparators: Bool = false) -> [String] {
        if keepsSymbols, text.isShortSymbol, text.allSatisfy(\.isLetter) { return [text] }
        let words = withOneDegree(plain(NoteSigns.sameWay(text)).flatMap { sameNumber($0, swapsSeparators: swapsSeparators) })
        let bare = words.first.map(articles.contains) == true && words.count > 1 ? Array(words.dropFirst()) : words
        return bare.map { $0.count > settings.pluralLetters && $0.hasSuffix("s") ? String($0.dropLast()) : $0 }
    }

    /// "100 degrees Celsius" and "100 ° C" as "100 °C".
    private static func withOneDegree(_ words: [String]) -> [String] {
        guard words.contains(where: ["degrees", "degree", "°"].contains) else { return words }
        var same: [String] = []
        for word in words {
            if let last = same.last, ["degrees", "degree", "°"].contains(last), let scale = scales[word] { same[same.count - 1] = scale } else { same.append(word) }
        }
        return same
    }
    private static let scales = ["celsius": "°c", "c": "°c", "fahrenheit": "°f", "f": "°f"]

    /// "1+" is "1", "2-" is "-2", "two" is "2", "1,000" is "1000", "3,14" is "3.14", "5.0" is "5", and "100°c" is "100" and "°c".
    static func sameNumber(_ word: String, swapsSeparators: Bool = false) -> [String] {
        if let number = numbers[word] { return [number] }
        guard word.hasNumber else { return [word] }
        let sign = String(word.prefix { NoteSigns.isSign($0) }), digits = word.dropFirst(sign.count).prefix { $0.isNumber || ".,".contains($0) }
        guard digits.first?.isNumber == true || (digits.first == "." && digits.dropFirst().first?.isNumber == true) else { return [word] }
        let number = sign + plainNumber(digits, swapsSeparators: swapsSeparators), unit = String(word.dropFirst(sign.count + digits.count))
        if sign.isEmpty, unit == "+" || unit == "-" { return [unit == "-" ? "-" + number : number] }
        return unit.first.map { $0.isLetter || "°%".contains($0) } == true ? [number, unit] : [number + unit]
    }

    private static func plainNumber(_ digits: Substring, swapsSeparators: Bool) -> String {
        let marks = digits.filter { !$0.isNumber }
        guard let last = marks.last else { return String(digits) }
        let parts = digits.split(omittingEmptySubsequences: false) { !$0.isNumber }
        let isGrouped = (1...3).contains(parts[0].count) && parts[0] != "0" && parts.dropFirst().allSatisfy { $0.count == 3 }
        if marks.count > 1 {
            if marks.allSatisfy({ $0 == last }) { return isGrouped ? parts.joined() : String(digits) }  // else a date
            return marks.dropLast().contains(last) ? String(digits) : decimal(parts.dropLast().joined(), parts[parts.count - 1])  // 1,234.5
        }
        // One mark and three digits can be a thousand or a decimal. A comma is mostly the first, a point the second.
        return isGrouped && (last == ",") != swapsSeparators ? parts.joined() : decimal(String(parts[0]), parts[1])
    }

    private static func decimal(_ whole: String, _ behind: Substring) -> String {
        let digits = behind.reversed().drop { $0 == "0" }.reversed()
        return (whole.isEmpty ? "0" : whole) + (digits.isEmpty ? "" : "." + String(digits))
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
    private static let marks = Set(".,;:!?()[]{}\"'“”‘’«»。，；：！？؟،")
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    /// "$", "°", "+". Not "?" or "-": they stand for a meaning that is still to come.
    var isOneSign: Bool { count == 1 && !saysSomething && !"?？؟._…-–—*".contains(self) && !allSatisfy(\.isWhitespace) }
    /// "kg", "Tt", "n"
    var isShortSymbol: Bool { count <= NoteWords.settings.symbolLetters }
    /// The same for two answers that are one: "Paris" and "paris", but not "TT" and "Tt".
    var asChoice: String { isShortSymbol ? self : lowercased() }
    var endsWithQuestionMark: Bool { last.map("?？؟".contains) == true }

    /// Without the marks at the end of a sentence, and without loose separators at both ends. The last point of "U.S." belongs
    /// to it, and so does a dash that touches the text ("-5", "-ase", "Cl-") or stands beside a number or an ion: "- 273", "2 -".
    var withoutEndMarks: String {
        func isLooseDash(_ sign: Character?, beside: Character?) -> Bool { sign.map("-–—".contains) == true && beside?.isWhitespace != false }
        func endsWithValue(_ text: Substring) -> Bool { text.last?.isNumber == true || NoteSigns.looksLikeIon(text) }
        var text = Substring(trimmed)
        // The [2] of a source, not the index of "a[1]".
        // Building the pattern takes longer than all the rest, so only for a text that can have one.
        while text.contains("["), let source = text.firstMatch(of: #/\[\d+\][.\s]*$/#), text[..<source.range.lowerBound].saysSomething,
              !String(text[..<source.range.lowerBound].split(separator: " ").last ?? "").isShortSymbol { text = text[..<source.range.lowerBound].trimmedEnd }
        while let first = text.first, first.isWhitespace || ",;:：".contains(first) || isLooseDash(first, beside: text.dropFirst().first) {
            if isLooseDash(first, beside: text.dropFirst().first), NoteSigns.startsWithAmount(text.dropFirst()) || NoteSigns.startsWithVariable(text.dropFirst()) { break }
            text = text.dropFirst()
        }
        while let last = text.last, last.isWhitespace || ".!;,:：。！；，।".contains(last) || isLooseDash(last, beside: text.dropLast().last) {
            if isLooseDash(last, beside: text.dropLast().last), endsWithValue(text.dropLast().trimmedEnd) { break }
            let word = text.dropLast().split(separator: " ").last ?? ""
            // "5!" and "n!" are numbers.
            if last == "!", text.dropLast().last?.isNumber == true || (word.count == 1 && word.first?.isLetter == true) { break }
            if last == ".", word.contains("."), word.last != ".", !word.contains(where: \.isNumber) { break }
            text = text.dropLast()
        }
        return String(text).trimmed
    }
}

private extension Substring {
    var trimmedEnd: Substring { self[..<(lastIndex { !$0.isWhitespace }.map(index(after:)) ?? startIndex)] }
}

extension StringProtocol {
    var saysSomething: Bool { contains { $0.isLetter || $0.isNumber } }
    var hasNumber: Bool { contains(where: \.isNumber) }
    var hasWholeBrackets: Bool { filter { $0 == "(" }.count == filter { $0 == ")" }.count }
}
