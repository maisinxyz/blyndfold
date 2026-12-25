import Foundation

/// The word lists and numbers of the plain language rules ([P]). All words are in lower case, without their last dot.
struct PlainNoteLanguageSettings {
    /// A dot after these never ends a sentence.
    var neverLast: Set<String> = ["e.g", "i.e", "dr", "mr", "mrs", "ms", "prof", "st", "mt", "gen", "gov", "sgt", "capt", "rev",
                                  "vs", "cf", "ca", "approx", "incl", "dept"]
    /// A dot after these ends a sentence only before a capital letter.
    var lastBeforeCapital: Set<String> = ["etc", "inc", "ltd", "co", "corp", "jr", "sr", "al"]
    /// A dot after these does not end a sentence before a number: "no. 5", "Dec. 7".
    var beforeNumber: Set<String> = ["no", "nr", "nos", "fig", "figs", "eq", "ch", "vol", "sec", "pp",
                                     "jan", "feb", "mar", "apr", "jun", "jul", "aug", "sep", "sept", "oct", "nov", "dec",
                                     "max", "min", "avg", "est", "temp"]
    /// After "U.S." or "vitamin C." only these words start a new sentence. Another capital can be a name: "U.S. Congress".
    var starters: Set<String> = ["the", "a", "an", "it", "its", "this", "that", "these", "those", "they", "he", "she", "we", "you", "i",
                                 "there", "in", "on", "at", "after", "before", "when", "while", "if", "but", "and", "so", "however",
                                 "then", "most", "some", "many", "all", "each", "both", "no", "not", "what", "why", "how", "who", "where"]
    /// Words that say little. They do not make two texts closer. "Not" and "no" are missing on purpose.
    var smallWords: Set<String> = ["a", "an", "the", "of", "to", "in", "on", "at", "by", "for", "from", "with", "as", "and", "or",
                                   "is", "are", "was", "were", "be", "been", "it", "its", "that", "this", "which", "s"]
    var longestListNumber = 3    // digits. "12." at the start of a line is a list number, not a sentence
    var rememberedTexts = 10_000 // texts kept ready for `distance`. More than 10,000 words of notes need
}

/// The language rules where NaturalLanguage is missing. It sees letters, not meaning: "big" and "large" share nothing,
/// and "dog bites man" is the same as "man bites dog".
struct PlainNoteLanguage: NoteLanguage {
    private let settings: PlainNoteLanguageSettings
    private let memory: Memory

    init(settings: PlainNoteLanguageSettings = PlainNoteLanguageSettings()) {
        self.settings = settings
        memory = Memory(limit: settings.rememberedTexts)
    }

    // MARK: Sentences

    private static let endsBeforeSpace: Set<Character> = [".", "!", "?", "…", "։"]
    /// These alphabets often have no space after a sentence, and never use the mark inside a word.
    private static let endsAlways: Set<Character> = ["。", "！", "？", "｡", "؟", "۔", "।", "॥", "።"]
    /// They still belong to the sentence that ended.
    private static let closers: Set<Character> = ["\"", "'", "”", "’", "»", ")", "]", "」", "』", "）", "*", "_"]

    func sentences(in line: String) -> [String] {
        let text = Array(line)
        var found: [String] = [], start = 0, place = 0
        while place < text.count {
            let mark = place
            while place < text.count, Self.endsBeforeSpace.contains(text[place]) || Self.endsAlways.contains(text[place]) { place += 1 }
            guard place > mark else { place += 1; continue }
            let marks = text[mark..<place]
            let plain = place
            while place < text.count, Self.closers.contains(text[place]) { place += 1 }
            var next = place
            while next < text.count, text[next].isWhitespace { next += 1 }

            let always = marks.contains(where: Self.endsAlways.contains)
            guard next < text.count, always || next > place else { continue }  // the end of the line, or "3.5"
            if text[next].isLowercase, place > plain || marks.last == "…" || (marks.count > 1 && marks.allSatisfy { $0 == "." }) {
                continue  // "Why?" she asked. Wait... then go.
            }
            if marks.count == 1, marks.first == "!", !text[next].isUppercase, isFactorial(before: mark, in: text) { continue }
            if marks.count == 1, marks.first == ".", place == plain, isShortForm(before: mark, from: start, next: next, in: text) { continue }
            found.append(String(text[start..<place]))
            start = next
            place = next
        }
        found.append(String(text[start...]))
        return found.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    /// "5! = 120", "n! is"
    private func isFactorial(before mark: Int, in text: [Character]) -> Bool {
        guard mark > 0 else { return false }
        return text[mark - 1].isNumber || (text[mark - 1].isLetter && (mark == 1 || text[mark - 2].isWhitespace))
    }

    /// Whether the dot belongs to the word before it. When in doubt it does: a sentence that is too long
    /// is skipped later, half a sentence would become a wrong card.
    private func isShortForm(before dot: Int, from start: Int, next: Int, in text: [Character]) -> Bool {
        var first = dot
        while first > start, !text[first - 1].isWhitespace { first -= 1 }
        while first < dot, !text[first].isLetter, !text[first].isNumber { first += 1 }  // "(approx."
        let word = String(text[first..<dot]).lowercased()
        let isOneLetter = word.count == 1 && word.allSatisfy(\.isLetter)

        if first > start, text[first - 1] == "°", isOneLetter { return !text[next].isUppercase }  // "It is 5 °C. Then ..."
        if text[start..<first].allSatisfy(\.isWhitespace) {  // "1. Osmosis", "a. Osmosis"
            if isOneLetter || (word.count <= settings.longestListNumber && word.allSatisfy(\.isNumber)) { return true }
        }
        if settings.neverLast.contains(word) { return true }
        if settings.lastBeforeCapital.contains(word) { return !text[next].isUppercase }
        if settings.beforeNumber.contains(word) { return text[next].isNumber }
        guard isOneLetter || (word.contains(".") && word.allSatisfy { $0.isLetter || $0 == "." }) else { return false }
        let nextWord = String(text[next...].prefix { $0.isLetter })
        return !(text[next].isUppercase && settings.starters.contains(nextWord.lowercased()))
    }

    // MARK: Distance

    /// From the words both have, or the groups of three letters, whichever is closer. Letters see "cell" in "cells".
    func distance(_ a: String, _ b: String) -> Double {
        if a == b { return 0 }
        let (a, b) = memory.traits(of: a, b) { Traits($0, smallWords: settings.smallWords) }
        if a.text == b.text { return 0 }
        return 2 * (1 - max(Self.shared(a.words, b.words), Self.shared(a.letters, b.letters)))
    }

    /// How much two sorted lists share: 0 nothing, 1 everything.
    private static func shared(_ a: [UInt64], _ b: [UInt64]) -> Double {
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        // Buffers, because this runs very often and plain arrays are several times slower in a debug build.
        let both = a.withUnsafeBufferPointer { a in
            b.withUnsafeBufferPointer { b in
                var i = 0, j = 0, both = 0
                while i < a.count, j < b.count {
                    let left = a[i], right = b[j]
                    if left == right { both += 1; i += 1; j += 1 } else if left < right { i += 1 } else { j += 1 }
                }
                return both
            }
        }
        return 2 * Double(both) / Double(a.count + b.count)
    }
}

/// What `distance` compares, made once for each text.
private struct Traits {
    var text: String       // lower case
    var words: [UInt64]    // sorted, each once, as numbers because those compare fast
    var letters: [UInt64]  // groups of three, with the start and end of a word as a letter

    init(_ original: String, smallWords: Set<String>) {
        text = NoteSigns.sameWay(original).lowercased().precomposedStringWithCanonicalMapping
        var all: [[Unicode.Scalar]] = [], word: [Unicode.Scalar] = []
        func close() { if !word.isEmpty { all.append(word) }; word = [] }
        let signs = Array(text.unicodeScalars)
        for (place, letter) in signs.enumerated() {
            if letter.properties.isIdeographic {  // Chinese has no spaces, and each sign has a meaning
                close()
                all.append([letter])
            } else if letter.isPartOfWord || Self.isSign(signs, place) { word.append(letter) } else { close() }
        }
        close()
        let big = all.filter { !smallWords.contains(String(String.UnicodeScalarView($0))) }
        if !big.isEmpty { all = big }

        words = Set(all.map { word in
            word.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1.value)) &* 0x100_0000_01B3 }  // FNV-1a
        }).sorted()
        letters = Set(all.flatMap { word in
            let padded = [0] + word.map { UInt64($0.value) } + [0]
            return (0..<(padded.count - 2)).map { padded[$0] << 42 | padded[$0 + 1] << 21 | padded[$0 + 2] }  // a letter fits in 21 bits
        }).sorted()
    }

    /// The sign in front of a number ("-5", "<7") or behind a word ("Na+") makes it another one. The dash inside "well-known" does not.
    private static func isSign(_ letters: [Unicode.Scalar], _ place: Int) -> Bool {
        guard "-+<>±≤≥".unicodeScalars.contains(letters[place]) else { return false }
        let followsWord = place > 0 && letters[place - 1].isPartOfWord
        let next = place + 1 < letters.count ? letters[place + 1] : " "
        if followsWord { return "-+".unicodeScalars.contains(letters[place]) && !next.isPartOfWord }
        return next.properties.numericType != nil || next == "." || next.properties.generalCategory == .currencySymbol
    }
}

/// Keeps the traits, because the same texts are compared again and again. The lock makes it safe for tasks to share it.
private final class Memory: @unchecked Sendable {
    private let lock = NSLock()
    private var known: [String: Traits] = [:]
    private let limit: Int

    init(limit: Int) { self.limit = limit }

    func traits(of a: String, _ b: String, make: (String) -> Traits) -> (Traits, Traits) {
        lock.lock()
        defer { lock.unlock() }
        func traits(_ text: String) -> Traits {
            if let traits = known[text] { return traits }
            if known.count >= limit { known.removeAll() }
            let traits = make(text)
            known[text] = traits
            return traits
        }
        return (traits(a), traits(b))
    }
}

extension Unicode.Scalar {
    /// Letters, numbers, and the signs that stand on or under a letter, such as the vowels of Hindi.
    var isPartOfWord: Bool {
        if properties.isAlphabetic || properties.numericType != nil { return true }
        switch properties.generalCategory {
        case .nonspacingMark, .spacingMark, .enclosingMark: return true
        default: return false
        }
    }

    /// Chinese, Japanese, Thai, Lao, Burmese and Khmer have no spaces between words.
    var isWrittenWithoutSpaces: Bool {
        if properties.isIdeographic { return true }
        switch value {
        case 0x3040...0x30FF, 0x0E00...0x0EFF, 0x1000...0x109F, 0x1780...0x17FF: return true
        default: return false
        }
    }
}
