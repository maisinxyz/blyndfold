/// A term and what the notes say about it.
struct Fact: Sendable {
    /// How the notes link the two.
    enum Link: Equatable, Sendable {
        case label           // Osmosis: movement of water. Also with a dash, or in two columns
        case verb(String)    // Osmosis | is | the movement of water
        case called(String)  // The movement of water | is called | osmosis
        case question        // What is the movement of water called? Osmosis. The question is the meaning, the answer the term
    }

    let term: String
    let link: Link
    let meaning: String
    let line: String                         // as it is in the notes

    let termSide, meaningSide: Side
    let key: String                          // the same for the same fact in other capitals or with another link

    /// A term or a meaning, ready for comparing. Kept, because every fact is compared with many others.
    struct Side: Sendable {
        let text, key: String
        let words, numbers: Set<String>
        let otherWords: Set<String>          // the other reading of "1,000". Mostly the same as `words`
        let isNegative: Bool
        let length: Double

        init(_ text: String) {
            self.text = text
            let compared = NoteWords.compared(text, keepsSymbols: true)
            key = compared.joined(separator: " ")
            words = Set(compared)
            otherWords = text.hasNumber && text.contains(where: ".,".contains) ? Set(NoteWords.compared(text, swapsSeparators: true)) : words
            isNegative = NoteWords.isNegative(compared.map { $0.lowercased() })
            numbers = words.filter(\.hasNumber)
            length = Double(text.count)
        }
    }

    init(term: String, link: Link, meaning: String, line: String) {
        (self.term, self.link, self.meaning, self.line) = (term, link, meaning, line)
        (termSide, meaningSide) = (Side(term), Side(meaning))
        questionWord = link == .question ? NoteWords.questionWord(in: meaning) : nil
        key = termSide.key + "|" + meaningSide.key
    }

    let questionWord: String?                // of a question, such as "who"

    var startsWithNumber: Bool { term.first { !NoteSigns.isSign($0) && !$0.isWhitespace }?.isNumber == true }

    /// The fact as a sentence, in the words of the notes. With another meaning in it, the sentence is false.
    func statement(with meaning: String) -> String {
        let sentence = switch link {
        case .label: "\(term.withCapital): \(meaning)"
        case .verb(let verb): "\(term.withCapital) \(verb) \(meaning.withSmallArticle)"
        case .called(let verb): "\(meaning.withCapital) \(verb) \(term)"
        case .question: "\(meaning.withCapital) \(term)"
        }
        return sentence + "."
    }
}

/// What the finder read in the notes.
struct FoundFacts {
    var facts: [Fact] = []
    var open: [(known: String, line: String)] = []  // a question without an answer, or a term without a meaning
    var skipped: [String] = []
}

extension String {
    /// The first letter as a capital, unless the word has its own, like mRNA and pH, or is a symbol, like m/s and kg.
    var withCapital: String {
        guard let first, let word = split(separator: " ").first, !word.contains(where: \.isUppercase), !startsWithSymbol else { return self }
        return first.uppercased() + dropFirst()
    }

    /// "m/s", "x²", "f(x)", and a word of one or two letters: "kg", "bb x Bb", "cm, mm". Not a short word with text behind it:
    /// "a cell", "dr Smith". But "in (inch)" is a symbol. Most short foreign words stay small too: "la casa" [P].
    private var startsWithSymbol: Bool {
        let words = split(separator: " ", maxSplits: 3)
        guard let word = words.first else { return false }
        if word.contains(where: { $0.isNumber || "/*^+=<>±°%·×÷_!".contains($0) }) || word.dropFirst().contains("(") { return true }
        let letters = String(word.prefix(while: \.isLetter))
        guard letters.isShortSymbol, !word.dropFirst(letters.count).saysSomething else { return false }  // "I'm" and "x-axis" are none
        guard words.count > 1, words[1].saysSomething, !words[1].hasPrefix("("), !Self.isFormula(words.prefix(3)) else { return true }
        return !(NoteWords.short.contains(letters) || (NoteWords.titles.contains(letters) && Self.isName(words[1])))
    }

    /// Single letters, like "i x R" and "a x b". In "a T cell" and "a C" the "a" is an article.
    private static func isFormula(_ words: ArraySlice<Substring>) -> Bool {
        let letters = words.map { $0.filter(\.isLetter) }
        return letters.count > 1 && letters.prefix(2).allSatisfy { $0.count == 1 } && letters.allSatisfy { $0.count <= 1 }
            && !(letters[0] == "a" && letters[1].contains(where: \.isUppercase))
    }

    /// "Smith", "Paul's". Not "DNA".
    private static func isName(_ word: Substring) -> Bool {
        word.first?.isUppercase == true && word.dropFirst().first?.isLowercase == true
    }

    /// "The" becomes "the", for the middle of a sentence.
    fileprivate var withSmallArticle: String {
        guard let word = split(separator: " ").first, ["A", "An", "The"].contains(word) else { return self }
        return word.lowercased() + dropFirst(word.count)
    }
}
