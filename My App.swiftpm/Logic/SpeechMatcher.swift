import Foundation

/// Every tunable number and word list of the matching (engineering-spec 3.3, [P]). All words are lower case.
struct SpeechMatcherSettings {
    var neededShare = 0.6         // of the key words of the card
    var synonymDistance = 0.8     // must be under this
    var spellingDistance = 2
    var shortTerm = 4             // letters. Up to here only shortSpellingDistance is allowed
    var shortSpellingDistance = 1

    /// Sounds of thinking. They are left out before anything is read, so they may be inside a number too: "forty um six".
    var sounds: Set = ["um", "umm", "uh", "uhh", "uhm", "er", "erm", "ah", "eh", "hm", "hmm", "mhm"]
    /// Words said without meaning anything. Alone they are silence, like the sounds. "mm" is here because it can be a unit.
    var fillers: Set = ["oh", "mm", "like", "well", "so", "okay", "ok", "yeah", "basically", "actually"]
    var articles: Set = ["the", "a", "an"]
    /// Words around an answer, as in "I think it's". Alone they are silence too. The spelling distance leaves them out.
    var leadIns: Set = ["the", "a", "an", "i", "think", "guess", "mean", "say", "you", "know", "it", "its", "is", "that", "this", "they", "are", "be",
                        "would", "must", "maybe", "probably", "called", "answer", "one"]
    /// These all count as "not", and so does every word that ends in "n't". The last ones are for cards typed without the apostrophe.
    var nots: Set = ["not", "cannot", "never", "no", "nothing", "nobody", "nowhere", "unable", "without", "none", "neither", "nor", "non",
                     "dont", "doesnt", "didnt", "isnt", "arent", "cant", "wont", "wasnt", "werent", "hasnt", "havent", "hadnt", "couldnt", "wouldnt", "shouldnt"]
    /// Endings that say nothing here. Apple can cut them off as a word of their own.
    var endings = ["'s", "'m", "'re", "'ve", "'ll", "'d"]
    /// "one" before these is not a number: "the one that".
    var afterLooseOne: Set = ["of", "that", "who", "which", "where", "whose"]
    /// This number may be heard without being on the card: "one cell", "first the water".
    var looseNumber = "1"
    /// Signs that are said as words.
    var signs: [Character: String] = ["%": "percent", "°": "degrees", "+": "plus", "=": "equals", "&": "and", "$": "dollars"]
    var powers = ["²": "squared", "³": "cubed"]
    /// As in World War II. No xx, which is also a pair of chromosomes.
    var romanNumbers = ["ii": "2nd", "iii": "3rd", "iv": "4th", "vi": "6th", "vii": "7th", "viii": "8th", "ix": "9th", "xi": "11th", "xii": "12th",
                        "xiii": "13th", "xiv": "14th", "xv": "15th", "xvi": "16th", "xvii": "17th", "xviii": "18th", "xix": "19th"]
    /// Single letters are often something else. They only may be a number, and only right after a noun, as in World War I.
    var romanLetters = ["i": "1", "v": "5"]
    /// After these, "second" is always the unit of time. So it is after a number.
    var beforeUnits: Set = ["per"]
    /// What is under the line of 1/2 or 3/4. Others stay two numbers, because 9/11 and 9/12 are dates.
    var writtenParts = ["2": "half", "3": "third", "4": "quarter", "5": "fifth", "6": "sixth", "7": "seventh", "8": "eighth", "9": "ninth", "10": "tenth",
                        "100": "hundredth", "1000": "thousandth"]
    /// Right after a number these are the same: "10 kg" is "ten kilograms".
    var units = ["kilogram": ["kg", "kilograms", "kilo", "kilos"], "gram": ["g", "grams"], "milligram": ["mg", "milligrams"],
                 "kilometer": ["km", "kilometers", "kilometre", "kilometres"], "meter": ["m", "meters", "metre", "metres"],
                 "centimeter": ["cm", "centimeters", "centimetre", "centimetres"], "millimeter": ["mm", "millimeters", "millimetre", "millimetres"],
                 "second": ["s", "seconds"], "milliliter": ["ml", "milliliters", "millilitre", "millilitres"]]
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
        /// Set for a number, and for a word that may be one: "2" for II and for "the second", "1" for the I of World War I. Not for a plain 2,
        /// because that is never "second".
        var rank: String?

        /// H2O or B12. It must match as exactly as a number.
        var hasDigit: Bool { text.contains { "0"..."9" ~= $0 } }

        func isSame(as other: Word) -> Bool {
            // "Elizabeth the second" is Elizabeth II.
            if isNumber != other.isNumber { return rank != nil && rank == other.rank }
            return text == other.text || stem == other.stem || text == other.stem || stem == other.text
        }
    }

    func match(_ heard: String, with expected: String, isTerm: Bool) -> SpeechMatch {
        let cardWords = read(knowledge.words(in: prepared(expected)))
        let allHeard = knowledge.words(in: prepared(heard))
        let sounds = settings.sounds.subtracting(cardWords.map(\.text))  // Er can be the answer
        func isSound(_ word: KnownWord) -> Bool { sounds.contains(simple(word.text)) }
        let heardWords = read(allHeard.filter { !isSound($0) })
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
            if card.contains(where: \.isNot) != words.contains(where: \.isNot) { isRight = false }
        }
        // The screen shows the sounds too, in gray and in their own place.
        var shown = heard.enumerated().flatMap { place, word in word.shown.map { HeardWord(text: $0, matches: matching.contains(place)) } }
        for (place, word) in allHeard.enumerated() where isSound(word) { shown.insert(HeardWord(text: word.text, matches: false), at: place) }
        return SpeechMatch(isRight: isRight, saysSomething: saysSomething, words: shown)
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

    /// Every number of the card is heard, also one inside a word such as B12, and no other number or rank, as in "Elizabeth the second".
    private func numbersAgree(_ card: [Word], _ heard: [Word]) -> Bool {
        card.filter(\.hasDigit).allSatisfy { number in heard.contains(where: number.isSame) }
            && heard.filter { ($0.hasDigit || $0.rank != nil) && ($0.rank ?? $0.text) != settings.looseNumber }.allSatisfy { number in card.contains(where: number.isSame) }
    }

    /// Compares the whole answer with the whole term, without spaces: "photo synthesis" is Photosynthesis. Gives the places of the words it used.
    /// Single words are never compared, because "in" is one letter from "ion".
    private func spelledLike(_ card: [Word], _ heard: [Word], _ said: [Int]) -> Set<Int>? {
        var term = card[...]
        while let first = term.first, term.count > 1, settings.articles.contains(first.text) { term.removeFirst() }
        let places = said.filter { place in
            !settings.leadIns.contains(simple(heard[place].shown.joined())) || term.contains { $0.text == heard[place].text }
        }
        guard !places.isEmpty else { return nil }

        let answer = places.map { heard[$0] }
        let one = Array(term.map(\.text).joined()), other = Array(answer.map(\.text).joined())
        let limit = one.count <= settings.shortTerm ? settings.shortSpellingDistance : settings.spellingDistance
        // A number is never a spelling mistake: H3O is not H2O, and 35 is not 3.5.
        func numbers(_ words: [Word]) -> [String] { words.filter(\.hasDigit).map { $0.isNumber ? $0.text : $0.text.filter(\.isNumber) } }
        guard numbers(Array(term)) == numbers(answer), Self.distance(one, other, limit: limit) <= limit else { return nil }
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

    private func read(_ known: [KnownWord]) -> [Word] {
        var plain = known.map { word in
            let text = simple(word.text)
            return settings.romanNumbers[text] ?? text
        }
        func isThing(_ place: Int, _ kinds: Set<WordKind> = [.noun, .adjective]) -> Bool { known.indices.contains(place) && kinds.contains(known[place].kind) }
        // "A third" is one third, but "a third planet" is number 3.
        for place in plain.indices.dropLast() where settings.articles.contains(plain[place]) && plain[place] != "the" {
            let isRank = SpokenNumber(startOf: plain[(place + 1)...])?.isOrdinal == true && isThing(place + 2, [.noun])
            if SpokenNumber.part(plain[place + 1]) != nil, !isRank { plain[place] = "one" }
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
            let isAfterNumber = words.last?.isNumber == true
            let second = text == "second" ? meaningOfSecond(after: place > 0 ? plain[place - 1] : "", isAfterNumber, isBeforeThing: isThing(place + 1)) : nil
            // "Point five" is a number only at the start of the answer, as in "I think it's point five". "At that point ten" is not.
            let isStart = words.allSatisfy { settings.fillers.contains($0.text) || settings.leadIns.contains($0.text) }
            if !isLooseOne, second == nil || second == .number, text != "point" || isStart, let number = SpokenNumber(startOf: plain[place...]) {
                words.append(Word(shown: known[place..<place + number.count].map(\.text), text: number.text, stem: number.text, kind: .number, isNumber: true,
                                  rank: number.text == "2" && !number.isOrdinal ? nil : number.text))
                place += number.count
                continue
            }
            var word = Word(shown: [known[place].text], text: text, stem: simple(known[place].stem), kind: isLooseOne ? .other : known[place].kind)
            if settings.nots.contains(text) || text.hasSuffix("n't") {
                (word.text, word.stem, word.isNot) = ("not", "not", true)
            } else if second == .either {
                word.rank = "2"
            } else if isAfterNumber, let unit = settings.units.first(where: { $0.key == text || $0.value.contains(text) }) {
                (word.stem, word.kind) = (unit.key, .noun)
            } else if isThing(place - 1, [.noun]) {
                readRomanLetter(&word)
            }
            words.append(word)
            place += 1
        }
        return words
    }

    private enum Second { case time, number, either }

    /// "Second" is the unit of time in "one second" and "per second", and the number 2 before a thing, as in "second law".
    /// "A second" is time too, as in "wait a second". Else it may be either, as in "Elizabeth the second".
    private func meaningOfSecond(after before: String, _ isAfterNumber: Bool, isBeforeThing: Bool) -> Second {
        if isAfterNumber || settings.beforeUnits.contains(before) { return .time }
        if isBeforeThing { return .number }
        return before == "a" ? .time : .either
    }

    /// For a letter after a noun. The V of Henry V must be heard, like any number. The I of World War I may be left out, like every first.
    private func readRomanLetter(_ word: inout Word) {
        word.rank = settings.romanLetters[word.text]
        if let number = word.rank, number != settings.looseNumber { word.text = number }
    }

    /// Puts words together when that makes one word of the other side: "h two o" is H2O, "non-metal" is "nonmetal" and "half-life" is "halflife".
    private func joined(_ words: [Word], like other: [Word]) -> [Word] {
        let whole = Dictionary(other.filter { !$0.isNumber && !$0.isNot }.map { ($0.text, $0) }, uniquingKeysWith: { first, _ in first })
        let longest = whole.keys.map(\.utf8.count).max() ?? 0
        var result: [Word] = []
        var place = 0
        while place < words.count {
            var word = words[place], end = place + 1
            var read = word.text, written = simple(word.shown.joined())  // "h2o" and "htwoo"
            for last in words.indices.dropFirst(place + 1) {
                read += words[last].text
                written += simple(words[last].shown.joined())
                guard min(read.utf8.count, written.utf8.count) <= longest else { break }
                guard let match = whole[read] ?? whole[written] else { continue }
                word = match
                word.shown = words[place...last].flatMap(\.shown)
                end = last + 1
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

    /// Before the words are cut: signs become words, 1/2 and ½ become "1 half", "10kg" becomes "10 kg", and a small ₂ becomes a 2.
    private func prepared(_ text: String) -> String {
        // "-" is minus in a sum, so with "=" or after a small letter, ² or ³: "x - 5". Not in "1939 - 1945", "1920s-30s" or "Henry V - 1509".
        let minus = text.contains("=") ? "-" : "(?<=(?<![A-Za-z'’]|[0-9](?=s))[a-z] ?|[²³] ?)-"
        let text = withoutRaisedDigits(text.replacingOccurrences(of: minus + " *(?=[0-9])", with: " minus ", options: .regularExpression))
            .replacingOccurrences(of: "−", with: " minus ")
            .replacingOccurrences(of: "(?<=[0-9]) ?(?=[¼-¾⅐-⅞])", with: " and ", options: .regularExpression)  // 1½
            .precomposedStringWithCompatibilityMapping
            .map { settings.signs[$0].map { " \($0) " } ?? String($0) }.joined()
        return settings.writtenParts
            .reduce(text) { text, part in
                // Only when the top is smaller than the bottom: 24/7 is two numbers.
                let top = part.key.count == 1 ? "[1-\((Int(part.key) ?? 2) - 1)]" : "[0-9]{1,\(part.key.count - 1)}"
                return text.replacingOccurrences(of: "(?<![0-9/⁄.,])(\(top))[/⁄]\(part.key)(?![0-9A-Za-z/])", with: "$1 \(part.value)", options: .regularExpression)
            }
            .replacingOccurrences(of: #"(?<![0-9A-Za-z)])-(?=[0-9])"#, with: " minus ", options: .regularExpression)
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
