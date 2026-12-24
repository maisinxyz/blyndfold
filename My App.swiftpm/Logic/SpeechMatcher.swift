import Foundation

/// Every tunable number and word list of the matching (engineering-spec 3.3, [P]). All words are lower case.
struct SpeechMatcherSettings {
    var neededShare = 0.6         // of the key words of the card
    var synonymDistance = 0.8     // must be under this
    var spellingDistance = 2
    var shortTerm = 4             // letters. Up to here only shortSpellingDistance is allowed
    var shortSpellingDistance = 1

    /// Said without meaning anything. Alone they are silence.
    var fillers: Set = ["um", "umm", "uh", "uhh", "uhm", "er", "erm", "ah", "oh", "eh", "hm", "hmm", "mm", "mhm", "like", "well", "so", "okay", "ok",
                        "yeah", "basically", "actually"]
    var articles: Set = ["the", "a", "an"]
    /// Words around a term, as in "I think it's". Only the spelling distance leaves them out.
    var leadIns: Set = ["the", "a", "an", "i", "think", "guess", "mean", "say", "you", "know", "it", "its", "is", "that", "this", "they", "are", "be",
                        "would", "must", "maybe", "probably", "called", "answer", "one"]
    /// These all count as "not", and so does every word that ends in "n't". The last ones are for cards typed without the apostrophe.
    var nots: Set = ["not", "cannot", "never", "no", "without", "none", "neither", "nor", "dont", "doesnt", "didnt", "isnt", "arent", "cant", "wont"]
    /// "one" before these is not a number: "the one that".
    var afterLooseOne: Set = ["of", "that", "who", "which", "where", "whose"]
    /// This number may be heard without being on the card: "one cell", "first the water". Also for World War I, because a single I is no number here.
    var looseNumber = "1"
    /// Signs that are said as words.
    var signs: [Character: String] = ["%": "percent", "°": "degrees", "+": "plus", "=": "equals", "&": "and", "$": "dollars", "²": "squared", "³": "cubed"]
    /// As in World War II. No single letters, because those are often something else, and no xx, which is also a pair of chromosomes.
    var romanNumbers = ["ii": "2", "iii": "3", "iv": "4", "vi": "6", "vii": "7", "viii": "8", "ix": "9", "xi": "11", "xii": "12", "xiii": "13",
                        "xiv": "14", "xv": "15", "xvi": "16", "xvii": "17", "xviii": "18", "xix": "19"]
}

/// Decides if what was said means the same as the side of the card (engineering-spec 3.3). It is loose on purpose: the key words are enough.
struct SpeechMatcher: SpeechMatching {
    let knowledge: any WordKnowledge
    var settings = SpeechMatcherSettings()

    /// One word, or all the words of one number.
    private struct Word {
        var shown: [String]  // as heard
        var text: String     // lower case. A number in digits, and "not" for everything that means not
        var stem: String
        var kind: WordKind
        var isNumber = false
        var isNot = false

        func isSame(as other: Word) -> Bool {
            isNumber == other.isNumber && (text == other.text || stem == other.stem || text == other.stem || stem == other.text)
        }
    }

    func match(_ heard: String, with expected: String, isTerm: Bool) -> SpeechMatch {
        let card = read(expected), heard = read(heard)
        // Positions in `heard`, because the screen shows the filler words too.
        let said = heard.indices.filter { place in !settings.fillers.contains(heard[place].text) || card.contains { $0.isSame(as: heard[place]) } }
        var matching: Set<Int> = []
        var isRight = false

        if !card.isEmpty, !said.isEmpty {
            let keys = keyWords(of: card)
            var found = 0
            for key in keys {
                var places = said.filter { heard[$0].isSame(as: key) }
                if places.isEmpty { places = said.filter { isSynonym(heard[$0], key) } }
                if !places.isEmpty { found += 1 }
                matching.formUnion(places)
            }
            let words = said.map { heard[$0] }
            isRight = Double(found) / Double(keys.count) >= settings.neededShare && numbersAgree(card, words)
            if isTerm, !isRight, let places = spelledLike(card, heard, said) {
                isRight = true
                matching = places
            }
            if card.contains(where: \.isNot) != words.contains(where: \.isNot) { isRight = false }
        }
        return SpeechMatch(isRight: isRight, saysSomething: !said.isEmpty, words: heard.enumerated().flatMap { place, word in
            word.shown.map { HeardWord(text: $0, matches: matching.contains(place)) }
        })
    }

    // MARK: The rules

    /// The different nouns, verbs, adjectives and numbers, or all words if there are none. A word with a digit, such as B12, counts as a number here.
    /// "Not" has its own rule.
    private func keyWords(of card: [Word]) -> [Word] {
        let keys = card.filter { !$0.isNot && ($0.kind != .other || $0.text.contains(where: \.isNumber)) }
        return (keys.isEmpty ? card : keys).reduce(into: []) { different, word in
            if !different.contains(where: word.isSame) { different.append(word) }
        }
    }

    private func isSynonym(_ one: Word, _ other: Word) -> Bool {
        guard one.kind != .number, other.kind != .number, !one.isNot, !other.isNot else { return false }
        return knowledge.distance(one.stem, other.stem).map { $0 < settings.synonymDistance } ?? false
    }

    /// Every number of the card is heard, and no other one.
    private func numbersAgree(_ card: [Word], _ heard: [Word]) -> Bool {
        let expected = Set(card.filter(\.isNumber).map(\.text))
        let extra = heard.filter { $0.isNumber && !expected.contains($0.text) && $0.text != settings.looseNumber }
        return extra.isEmpty && expected.isSubset(of: heard.filter(\.isNumber).map(\.text))
    }

    /// Compares the whole answer with the whole term, without spaces: "photo synthesis" is Photosynthesis. Gives the places of the words it used.
    /// Single words are never compared, because "in" is one letter from "ion".
    private func spelledLike(_ card: [Word], _ heard: [Word], _ said: [Int]) -> Set<Int>? {
        var term = card.map(\.text)[...]
        while term.count > 1, settings.articles.contains(term[term.startIndex]) { term.removeFirst() }
        let places = said.filter { !settings.leadIns.contains(simple(heard[$0].shown[0])) || term.contains(heard[$0].text) }
        guard !places.isEmpty else { return nil }

        let one = Array(term.joined()), other = Array(places.map { heard[$0].text }.joined())
        let limit = one.count <= settings.shortTerm ? settings.shortSpellingDistance : settings.spellingDistance
        // A digit is never a spelling mistake: H3O is not H2O.
        guard one.filter(\.isNumber) == other.filter(\.isNumber), Self.distance(one, other, limit: limit) <= limit else { return nil }
        return Set(places)
    }

    /// How many letters must be added, removed or changed. Stops early when the lengths alone are more than `limit` apart.
    private static func distance(_ one: [Character], _ other: [Character], limit: Int) -> Int {
        guard abs(one.count - other.count) <= limit else { return limit + 1 }
        var row = Array(0...other.count)  // the distances from the letters of `one` so far to every start of `other`
        for (line, letter) in one.enumerated() {
            var diagonal = row[0]
            row[0] = line + 1
            for column in other.indices {
                let changed = diagonal + (letter == other[column] ? 0 : 1)
                diagonal = row[column + 1]
                row[column + 1] = min(changed, diagonal + 1, row[column] + 1)
            }
        }
        return row[other.count]
    }

    // MARK: Reading a text

    private func read(_ text: String) -> [Word] {
        let known = knowledge.words(in: prepared(text))
        let plain = known.map { word in
            let text = simple(word.text)
            return settings.romanNumbers[text] ?? text
        }
        var words: [Word] = []
        var place = 0
        while place < known.count {
            let text = plain[place], next = place + 1 < plain.count ? plain[place + 1] : ""
            let isLooseOne = text == "one" && settings.afterLooseOne.contains(next)
            if !isLooseOne, let number = SpokenNumber(startOf: plain[place...]) {
                words.append(Word(shown: known[place..<place + number.count].map(\.text), text: number.text, stem: number.text, kind: .number, isNumber: true))
                place += number.count
                continue
            }
            let isNot = settings.nots.contains(text) || text.hasSuffix("n't")
            words.append(Word(shown: [known[place].text], text: isNot ? "not" : text, stem: isNot ? "not" : simple(known[place].stem),
                              kind: isLooseOne ? .other : known[place].kind, isNot: isNot))
            place += 1
        }
        return words
    }

    /// Before the words are cut: signs become words, "10kg" becomes "10 kg", and a small ₂ becomes a 2.
    private func prepared(_ text: String) -> String {
        text.map { settings.signs[$0].map { " \($0) " } ?? String($0) }.joined()
            .precomposedStringWithCompatibilityMapping
            .replacingOccurrences(of: #"(?<![0-9A-Za-z)])[-−](?=[0-9])"#, with: " minus ", options: .regularExpression)
            .replacingOccurrences(of: #"(?<![0-9A-Za-z.,])([0-9][0-9.,]*)(?!(?:st|nd|rd|th|s)\b)(?=[A-Za-z])"#, with: "$1 ", options: .regularExpression)
    }

    /// Lower case, without 's and without the accents of Latin letters. In other scripts a mark can make another letter, so it stays.
    private func simple(_ word: String) -> String {
        let plain = String(word.lowercased().map { letter -> Character in
            if "’‘ʼ".contains(letter) { return "'" }
            guard let first = String(letter).decomposedStringWithCanonicalMapping.unicodeScalars.first, "a"..."z" ~= first else { return letter }
            return Character(first)
        })
        return plain.hasSuffix("'s") && plain.count > 2 ? String(plain.dropLast(2)) : plain
    }
}
