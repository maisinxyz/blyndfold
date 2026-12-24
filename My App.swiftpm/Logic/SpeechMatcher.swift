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
    /// Words around an answer, as in "I think it's". Alone they are silence too. The spelling distance leaves them out.
    var leadIns: Set = ["the", "a", "an", "i", "think", "guess", "mean", "say", "you", "know", "it", "its", "is", "that", "this", "they", "are", "be",
                        "would", "must", "maybe", "probably", "called", "answer", "one"]
    /// These all count as "not", and so does every word that ends in "n't". The last ones are for cards typed without the apostrophe.
    var nots: Set = ["not", "cannot", "never", "no", "without", "none", "neither", "nor", "non", "dont", "doesnt", "didnt", "isnt", "arent", "cant", "wont"]
    /// Endings that say nothing here. Apple can cut them off as a word of their own.
    var endings = ["'s", "'m", "'re", "'ve", "'ll", "'d"]
    /// "one" before these is not a number: "the one that".
    var afterLooseOne: Set = ["of", "that", "who", "which", "where", "whose"]
    /// This number may be heard without being on the card: "one cell", "first the water". Also for World War I, because a single I is no number here.
    var looseNumber = "1"
    /// Signs that are said as words.
    var signs: [Character: String] = ["%": "percent", "°": "degrees", "+": "plus", "=": "equals", "&": "and", "$": "dollars"]
    var powers = ["²": "squared", "³": "cubed"]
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

        /// H2O or B12. It must match as exactly as a number.
        var hasDigit: Bool { text.contains { "0"..."9" ~= $0 } }

        func isSame(as other: Word) -> Bool {
            // "Elizabeth the second" is Elizabeth II.
            if isNumber != other.isNumber { return Set([text, other.text]) == ["2", "second"] }
            return (text == other.text || stem == other.stem || text == other.stem || stem == other.text)
        }
    }

    func match(_ heard: String, with expected: String, isTerm: Bool) -> SpeechMatch {
        let cardWords = read(expected), heardWords = read(heard)
        let card = joined(cardWords, like: heardWords), heard = joined(heardWords, like: cardWords)
        // Positions in `heard`, because the screen shows the filler words too.
        let said = heard.indices.filter { place in !settings.fillers.contains(heard[place].text) || card.contains { $0.isSame(as: heard[place]) } }
        let keys = keyWords(of: card)
        // "I think it's a" is still thinking, also when the card has an "a".
        let saysSomething = said.contains { place in
            heard[place].isNumber || !settings.leadIns.contains(heard[place].text) || keys.contains { $0.isSame(as: heard[place]) }
        }
        var matching: Set<Int> = []
        var isRight = false

        if !card.isEmpty, saysSomething {
            // A heard word counts for one key word only, or "hot" would be enough for "hot and cold". So the exact words go first.
            let missing = keys.filter { key in
                let places = said.filter { !matching.contains($0) && heard[$0].isSame(as: key) }
                matching.formUnion(places)
                return places.isEmpty
            }
            var found = keys.count - missing.count
            for key in missing {
                let free = said.filter { !matching.contains($0) }
                guard let synonym = nearest(to: key, in: free.map { heard[$0] }) else { continue }
                found += 1
                matching.formUnion(free.filter { heard[$0].isSame(as: synonym) })  // saying it twice does not make it two words
            }
            let words = said.map { heard[$0] }
            isRight = Double(found) / Double(keys.count) >= settings.neededShare && numbersAgree(card, words)
            if isTerm, !isRight, let places = spelledLike(card, heard, said) {
                isRight = true
                matching = places
            }
            // "Nonmetal" and "non-metal" are the same letters, so there "not" cannot differ.
            if card.contains(where: \.isNot) != words.contains(where: \.isNot), letters(card) != letters(words) { isRight = false }
        }
        return SpeechMatch(isRight: isRight, saysSomething: saysSomething, words: heard.enumerated().flatMap { place, word in
            word.shown.map { HeardWord(text: $0, matches: matching.contains(place)) }
        })
    }

    // MARK: The rules

    /// The different nouns, verbs, adjectives and numbers, or all words if there are none. A word with a digit, such as B12, counts as a number here.
    /// "Not" has its own rule.
    private func keyWords(of card: [Word]) -> [Word] {
        let keys = card.filter { !$0.isNot && ($0.kind != .other || $0.hasDigit) }
        return (keys.isEmpty ? card : keys).reduce(into: []) { different, word in
            if !different.contains(where: word.isSame) { different.append(word) }
        }
    }

    /// The nearest synonym of a key word, if there is one. Never for a number or "not".
    private func nearest(to key: Word, in words: [Word]) -> Word? {
        func isPlain(_ word: Word) -> Bool { word.kind != .number && !word.hasDigit && !word.isNot }
        guard isPlain(key) else { return nil }
        return words.filter(isPlain)
            .compactMap { word in knowledge.distance(word.stem, key.stem).map { (word: word, distance: $0) } }
            .filter { $0.distance < settings.synonymDistance }
            .min { $0.distance < $1.distance }?.word
    }

    /// Every number of the card is heard, also one inside a word such as B12, and no other number.
    private func numbersAgree(_ card: [Word], _ heard: [Word]) -> Bool {
        card.filter { $0.isNumber || $0.hasDigit }.allSatisfy { number in heard.contains(where: number.isSame) }
            && heard.filter { $0.isNumber && $0.text != settings.looseNumber }.allSatisfy { number in card.contains(where: number.isSame) }
    }

    /// Without spaces, and with "not" as it was written.
    private func letters(_ words: [Word]) -> String {
        words.map { $0.isNot ? simple($0.shown.joined()) : $0.text }.joined()
    }

    /// Compares the whole answer with the whole term, without spaces: "photo synthesis" is Photosynthesis. Gives the places of the words it used.
    /// Single words are never compared, because "in" is one letter from "ion".
    private func spelledLike(_ card: [Word], _ heard: [Word], _ said: [Int]) -> Set<Int>? {
        var term = card[...]
        while let first = term.first, term.count > 1, settings.articles.contains(first.text) { term.removeFirst() }
        let places = said.filter { place in
            !settings.leadIns.contains(simple(heard[place].shown[0])) || term.contains { $0.text == heard[place].text }
        }
        guard !places.isEmpty else { return nil }

        let one = Array(letters(Array(term))), other = Array(letters(places.map { heard[$0] }))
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
            // Only the rest of the word before it, as in "it" + "'s".
            if settings.endings.contains(text), !words.isEmpty {
                words[words.count - 1].shown.append(known[place].text)
                place += 1
                continue
            }
            let isLooseOne = text == "one" && settings.afterLooseOne.contains(next)
            // "Second" is the number 2 before a thing, as in "second law", else the unit of time, as in "per second".
            let isTime = text == "second" && !(place + 1 < known.count && [.noun, .adjective].contains(known[place + 1].kind))
            if !isLooseOne, !isTime, let number = SpokenNumber(startOf: plain[place...]) {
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

    /// Speech can write H2O as "h two o". Puts such words together when that makes a word with a digit from the other side.
    private func joined(_ words: [Word], like other: [Word]) -> [Word] {
        let formulas = other.filter { $0.hasDigit && !$0.isNumber }
        var result: [Word] = []
        var place = 0
        while place < words.count {
            var word = words[place], end = place + 1
            for formula in formulas {
                var text = word.text, last = place + 1
                while last < words.count, text.count < formula.text.count {
                    text += words[last].text
                    last += 1
                }
                guard text == formula.text else { continue }
                word = formula
                word.shown = words[place..<last].flatMap(\.shown)
                end = last
                break
            }
            result.append(word)
            place = end
        }
        return result
    }

    /// Raised digits are not part of the number before them: 10⁵ becomes "10 to the 5", m² "m squared" and Ca²⁺ "Ca 2 +".
    private func withoutRaisedDigits(_ text: String) -> String {
        var text = text
        while let place = text.range(of: "⁻?[⁰¹²³⁴-⁹]+", options: .regularExpression) {
            let raised = String(text[place]), rest = text[place.upperBound...], isCharge = rest.hasPrefix("⁺") || rest.hasPrefix("⁻")
            let digits = raised.precomposedStringWithCompatibilityMapping
            text.replaceSubrange(place, with: isCharge ? " \(digits) " : settings.powers[raised].map { " \($0) " } ?? " to the \(digits) ")
        }
        return text
    }

    /// Before the words are cut: signs become words, "10kg" becomes "10 kg", and a small ₂ becomes a 2.
    private func prepared(_ text: String) -> String {
        withoutRaisedDigits(text).precomposedStringWithCompatibilityMapping
            .map { settings.signs[$0].map { " \($0) " } ?? String($0) }.joined()
            .replacingOccurrences(of: #"(?<![0-9A-Za-z)])[-−](?=[0-9])"#, with: " minus ", options: .regularExpression)
            .replacingOccurrences(of: #"(?<![0-9A-Za-z.,])([0-9][0-9.,]*)(?!(?:st|nd|rd|th|s)\b)(?=[A-Za-z])"#, with: "$1 ", options: .regularExpression)
    }

    /// Lower case, without endings such as 's and without the accents of Latin letters. In other scripts a mark can make another letter, so it stays.
    private func simple(_ word: String) -> String {
        let plain = String(word.lowercased().map { letter -> Character in
            if "’‘ʼ".contains(letter) { return "'" }
            guard let first = String(letter).decomposedStringWithCanonicalMapping.unicodeScalars.first, "a"..."z" ~= first else { return letter }
            return Character(first)
        })
        guard let ending = settings.endings.first(where: plain.hasSuffix), plain.count > ending.count else { return plain }
        return String(plain.dropLast(ending.count))
    }
}
