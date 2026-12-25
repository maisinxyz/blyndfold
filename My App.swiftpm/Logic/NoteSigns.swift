/// Signs that belong to a number or an ion: -273, ±5, < 7, Cl-. Losing one makes a card teach a wrong answer.
enum NoteSigns {
    static let dashes: Set<Character> = ["-", "‐", "‑", "–", "—", "−", "﹣", "－"]
    private static let nearly: Set<Character> = ["+", "~", "≈"]  // +5 and ~5 are no other answer than 5
    private static let others: Set<Character> = ["±", "<", ">", "≤", "≥"]
    private static let beforeValue = NoteWords.verbs.union(["about", "around", "than"])

    static func isSign(_ sign: Character) -> Bool { dashes.contains(sign) || nearly.contains(sign) || others.contains(sign) }

    /// "273 °C", " 5", "$5", ".5", "√2"
    static func startsWithAmount(_ text: some StringProtocol) -> Bool {
        var rest = text.drop(while: \.isWhitespace)
        if rest.first?.isCurrencySymbol == true { rest = rest.dropFirst().drop(while: \.isWhitespace) }
        if rest.first == "." { rest = rest.dropFirst() }
        return rest.first.map { $0.isNumber || "√∞".contains($0) } == true
    }

    /// "x", "y + 3". Not "a process".
    static func startsWithVariable(_ text: some StringProtocol) -> Bool {
        guard let word = text.split(separator: " ").first, let letter = word.first else { return false }
        return word.count == 1 && letter.isLowercase && letter != "a"
    }

    /// "Cl", "OH", "NO3", "SO4 2", "e": a dash that touches it can be its charge. "DNA" and "The" are none.
    static func looksLikeIon(_ text: some StringProtocol) -> Bool {
        String(text).wholeMatch(of: #/(?:e|(?:[A-Z][a-z]?\d*){1,2}|(?:[A-Z][a-z]?\d*)+\d)(?:\s\d)?/#) != nil
    }

    /// Every number written in one way, for comparing: "− 273" and "–273" as "-273", "1914 – 1918" as "1914-1918", "+1" as "1".
    /// A dash between a word and a number is only a sign behind "is" and the like: in "Vitamin A - 5 mg" it links the two.
    /// At the start of a line of notes it can be a bullet.
    static func sameWay(_ text: String, bulletsAtStart: Bool = false) -> String {
        guard text.contains(where: isSign) else { return text }
        let letters = Array(text)
        var same: [Character] = [], place = 0
        while place < letters.count {
            let sign = letters[place]
            let isDash = dashes.contains(sign)
            place += 1
            guard isSign(sign) else { same.append(sign); continue }
            let plain: Character = isDash ? "-" : sign
            var next = place
            while next < letters.count, letters[next].isWhitespace, !letters[next].isNewline { next += 1 }
            let isLoose = next > place
            // Currency, a point and one number: enough to know an amount.
            guard next < letters.count, startsWithAmount(String(letters[next..<min(next + 4, letters.count)])) else { same.append(plain); continue }
            let touchesWord = same.last.map { $0.isLetter || $0.isNumber } == true
            var before = same[...]
            while let last = before.last, last.isWhitespace, !last.isNewline { before.removeLast() }

            if isDash, isLoose, before.last?.isNumber == true {  // a range
                same = Array(before) + ["-"]
                place = next
            } else if touchesWord {
                same.append(plain)
            } else if others.contains(sign) || !isLoose || isValuePlace(before, atStart: !bulletsAtStart) {
                if !nearly.contains(sign) { same.append(plain) }
                place = next
            } else {
                same.append(plain)
            }
        }
        return String(same)
    }

    /// Whether a value is expected behind this text.
    private static func isValuePlace(_ before: ArraySlice<Character>, atStart: Bool) -> Bool {
        guard let last = before.last, !last.isNewline else { return atStart }
        if ":：=(<>".contains(last) { return true }
        return beforeValue.contains(String(before.suffix(while: \.isLetter)).lowercased())
    }
}

private extension BidirectionalCollection {
    /// The end of it that is all like this.
    func suffix(while fits: (Element) -> Bool) -> SubSequence {
        var start = endIndex
        while start > startIndex, fits(self[index(before: start)]) { start = index(before: start) }
        return self[start...]
    }
}
