/// Everything that can be tuned about spelling abbreviations ([P]).
struct SpellingSettings {
    /// How Phonon must say each letter. The way is Vince's choice: DNA is "dee en ay".
    var names: [Character: String] = [
        "A": "ay", "B": "bee", "C": "see", "D": "dee", "E": "ee", "F": "eff", "G": "jee", "H": "aitch", "I": "eye",
        "J": "jay", "K": "kay", "L": "ell", "M": "em", "N": "en", "O": "oh", "P": "pee", "Q": "cue", "R": "ar",
        "S": "ess", "T": "tee", "U": "you", "V": "vee", "W": "double you", "X": "ex", "Y": "why", "Z": "zee",
    ]
    var capitals = 2...5   // so many capitals are an abbreviation
    var smallBefore = 2    // at most, as in mRNA and mtDNA
    var wordLetters = 4    // so many capitals with a vowel may be a word, such as HEART. HTML has no vowel
    var vowels = "AEIOU"
    var alsoSpelled: Set = ["pH", "pKa", "USSR", "ADHD", "NADH", "NADPH", "ACTH", "OECD", "NAACP", "LEDC", "JPEG"]
    // Short words that a question shouts, as in "Which is NOT a mammal?", and abbreviations that are words.
    // The longer ones are here so that they do not make a row shouted: "ONLY DNA", "HIV-AIDS".
    var saidAsWords: Set = ["THE", "AND", "OR", "NOT", "NO", "YES", "ALL", "IS", "HE", "SHE", "WE", "BE", "TO", "IN", "ON",
                            "TRUE", "FALSE", "ONLY", "RAM", "ROM", "WWI", "NASA", "NATO", "AIDS"]
    // Capital words in a row are shouted if one of them is this long, or if there are this many. "DNA RNA" is neither.
    var shoutedLetters = 4
    var shoutedWords = 3
}

/// Phonon reads "DNA" as one word, so it gets the names of the letters. In doubt a text stays as it is written.
enum Spelling {
    private static let settings = SpellingSettings()

    static func forVoice(_ text: String) -> String {
        // Words, and what stands between them. An address stays in one part, so nothing in it is a word.
        let parts = split(text[...], by: \.isWhitespace).flatMap { isAddress($0) ? [$0] : split($0, by: \.isLetter) }
        let shouted = shoutedParts(of: parts)
        return parts.indices.map { index in
            // The last character before the word and the first one after it: "(" and "," for DNA in "(DNA, RNA)".
            let around = parts[..<index].suffix(1).compactMap(\.last) + parts[(index + 1)...].prefix(1).compactMap(\.first)
            if shouted.contains(index) || around.contains(where: isFormulaSign) { return String(parts[index]) }
            return spelled(parts[index]) ?? String(parts[index])
        }.joined()
    }

    /// The letters of one word by name, or nil if it is no abbreviation.
    private static func spelled(_ word: Substring) -> String? {
        if settings.alsoSpelled.contains(String(word)) { return names(of: word) }
        let small = word.prefix(while: \.isLowercase)
        let capitals = word.dropFirst(small.count).prefix(while: \.isUppercase)
        let ending = word.dropFirst(small.count + capitals.count)
        guard word.allSatisfy(\.isASCII), small.count <= settings.smallBefore, settings.capitals.contains(capitals.count),
              ending == "" || ending == "s", !isNoAbbreviation(capitals), !mayBeWord(capitals) else { return nil }
        return names(of: small + capitals) + ending  // DNAs: "dee en ays"
    }

    private static func names(of letters: Substring) -> String {
        letters.uppercased().compactMap { settings.names[$0] }.joined(separator: " ")
    }

    private static func isNoAbbreviation(_ capitals: Substring) -> Bool {
        let isRoman = capitals.allSatisfy { "IVX".contains($0) }  // not L, C, D and M, or CD and MD would be numbers
        let letters = Array(capitals)
        let isAllPairs = letters.count.isMultiple(of: 2)          // genotypes: TT, AABB. WWII too
            && stride(from: 0, to: letters.count, by: 2).allSatisfy { letters[$0] == letters[$0 + 1] }
        return settings.saidAsWords.contains(String(capitals)) || isRoman || isAllPairs
    }

    /// HEART, CERN. Not part of isNoAbbreviation: COLD must still make COLD WAR shouted.
    private static func mayBeWord(_ capitals: Substring) -> Bool {
        capitals.count >= settings.wordLetters && capitals.contains(where: settings.vowels.contains)
            && !settings.alsoSpelled.contains(String(capitals))
    }

    /// CO2, NH4+, PV=nRT.
    private static func isFormulaSign(_ sign: Character) -> Bool { sign.isNumber || "+=−⁺⁻".contains(sign) }

    /// example.com, https://localhost and me@example.com. Dotted forms too: U.S.
    private static func isAddress(_ part: Substring) -> Bool {
        part.contains("@") || part.contains("://") || part.split(separator: ".").filter { $0.contains(where: \.isLetter) }.count > 1
    }

    // MARK: Shouting

    /// Where the words are that stand in a shouted row. Only spaces and hyphens keep a row together:
    /// "DNA, RNA, ATP" is a list, and so are words on lines of their own.
    private static func shoutedParts(of parts: [Substring]) -> Set<Int> {
        let rows = parts.indices.split { index in
            !parts[index].allSatisfy { $0.isUppercase || ($0.isWhitespace && !$0.isNewline) || $0 == "-" }
        }
        return Set(rows.filter { row in isShouted(row.map { parts[$0] }) }.joined())
    }

    private static func isShouted(_ row: [Substring]) -> Bool {
        let words = row.filter { $0.allSatisfy(\.isUppercase) }
        // Not known as a word, a number or a genotype, so shouted or an abbreviation: only DNA and RNA in "DNA OR RNA".
        let unknown = words.filter { $0.count > 1 && !isNoAbbreviation($0) }
        return words.count > 1 && (unknown.count >= settings.shoutedWords || unknown.contains { $0.count >= settings.shoutedLetters })
    }

    /// Cuts where the answer changes. Nothing gets lost: all parts together are the text again.
    private static func split(_ text: Substring, by isKind: (Character) -> Bool) -> [Substring] {
        var parts: [Substring] = [], rest = text
        while let first = rest.first {
            let part = rest.prefix { isKind($0) == isKind(first) }
            parts.append(part)
            rest = rest.dropFirst(part.count)
        }
        return parts
    }
}
