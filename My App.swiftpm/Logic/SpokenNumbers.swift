import Foundation

/// A number at the start of a list of words, in digits or in words: "46", "forty six", "2.3 million", "nineteen forty five", "21st", "two thirds".
struct SpokenNumber {
    var text: String  // always in digits, so the same number always gives the same text
    var count: Int    // how many words it takes
    var isOrdinal = false  // "2nd" or "second", not "2"
    var isPart = false     // "one half", less than a whole or counted in parts

    // The position in a list is the number.
    private static let small = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
                                "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
    private static let smallOrdinals = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh",
                                        "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth", "seventeenth", "eighteenth", "nineteenth"]
    private static let tens = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
    private static let tenOrdinals = ["", "", "twentieth", "thirtieth", "fortieth", "fiftieth", "sixtieth", "seventieth", "eightieth", "ninetieth"]
    private static let scales = ["thousand": 1e3, "million": 1e6, "billion": 1e9, "trillion": 1e12]

    /// `words` are lower case. nil when the first one does not start a number.
    init?(startOf words: ArraySlice<String>) {
        var rest = words
        let isNegative = rest.first == "minus" || rest.first == "negative"
        if isNegative { rest.removeFirst() }

        var total = 0.0           // the finished thousands and millions
        var group = 0.0           // what is being read, under a thousand
        var room = Double.infinity  // the next small number must be under this: after "twenty" under 10, after "five" there is no room
        var canBeYear = true
        var lastScale = Double.infinity
        let start = rest.count

        if let first = rest.first, var digits = Self.digits(first) {
            rest.removeFirst()
            // "300 000", with spaces between the thousands.
            if digits.count <= 3, digits.allSatisfy(\.isNumber) {
                while let next = rest.first, next.count == 3, next.allSatisfy({ $0.isASCII && $0.isNumber }) { digits += rest.removeFirst() }
            }
            group = Double(digits) ?? 0
            isOrdinal = first.hasSuffix("st") || first.hasSuffix("nd") || first.hasSuffix("rd") || first.hasSuffix("th")
            room = 0
            canBeYear = false
        }

        reading: while let word = rest.first {
            let isFirst = rest.count == start, next = rest.dropFirst().first
            if let (value, isRank) = Self.value(word) {
                if value < room, value > 0 || isFirst {
                    group += value
                } else if canBeYear, total == 0, 10..<100 ~= group, value >= 10 {
                    group = group * 100 + value  // "nineteen forty five"
                    canBeYear = false
                } else { break }
                room = value >= 20 ? 10 : 0
                if isRank { isOrdinal = true; rest.removeFirst(); break }
            } else if word == "hundred", group < 100 {
                group = max(group, 1) * 100
                room = 100
            } else if let scale = Self.scales[word], scale < lastScale {
                total += max(group, 1) * scale
                group = 0
                room = 1000
                lastScale = scale
            } else if word == "oh" || word == "o", canBeYear, total == 0, 10..<100 ~= group, let next, 1..<10 ~= Self.value(next)?.value ?? 0 {
                group *= 100  // "nineteen oh five"
                room = 10
                canBeYear = false
            } else if word == "and", !isFirst, room >= 100, let next, Self.value(next)?.value ?? 0 > 0 {
                // "one hundred and five"
            } else if word == "point", let decimals = Self.decimals(rest.dropFirst()), !isFirst || decimals.value > 0 {
                group += decimals.value
                rest.removeFirst(1 + decimals.count)
                room = 0
                canBeYear = false
                continue reading
            } else { break }
            rest.removeFirst()
        }

        var number = total + group
        if !isOrdinal, let part = rest.first.flatMap(Self.part) {
            number = (rest.count < start ? number : 1) * part  // "thousandth" alone is one thousandth
            isPart = true
            rest.removeFirst()
        } else if !isOrdinal, rest.count < start, rest.first == "and", let more = SpokenNumber(startOf: rest.dropFirst()), more.isPart {
            number += Double(more.text) ?? 0  // "two and one half"
            rest.removeFirst(1 + more.count)
        }

        guard rest.count < start else { return nil }
        count = words.count - rest.count
        // Rounded, because 8.2 times a million is not exactly 8200000 for a computer.
        text = String(format: "%.12g", number * (isNegative ? -1 : 1))
    }

    /// What one part is of the whole: "half", "third" or "thousandths". Not "second", which is the unit of time.
    /// "Third" is also number 3, so it is a part only after another number.
    static func part(_ word: String) -> Double? {
        let one = word.hasSuffix("s") ? String(word.dropLast()) : word
        if let whole = ["half": 2.0, "halve": 2, "quarter": 4, "hundredth": 100][one] { return 1 / whole }
        if one.hasSuffix("th"), let scale = scales[String(one.dropLast(2))] { return 1 / scale }
        guard let (value, isOrdinal) = value(one), isOrdinal, value > 2 else { return nil }
        return 1 / value
    }

    /// What comes after "point": "one four", "oh two", "fourteen" or "twenty five".
    private static func decimals(_ words: ArraySlice<String>) -> (value: Double, count: Int)? {
        var digits = words.prefix { small.prefix(10).contains($0) || $0 == "oh" || $0 == "o" }.map { String(small.firstIndex(of: $0) ?? 0) }
        if digits.isEmpty, let first = words.first, let ten = value(first), !ten.isOrdinal {
            let one = words.dropFirst().first.flatMap(small.prefix(10).firstIndex) ?? 0
            digits = ten.value >= 20 && one > 0 ? [String(Int(ten.value) + one), ""] : [String(Int(ten.value))]
        }
        return Double("0." + digits.joined()).flatMap { digits.isEmpty ? nil : ($0, digits.count) }
    }

    /// One word up to ninety, and if it is an ordinal such as "third".
    private static func value(_ word: String) -> (value: Double, isOrdinal: Bool)? {
        if let number = small.firstIndex(of: word) { return (Double(number), false) }
        let ten = word.hasSuffix("ies") ? word.dropLast(3) + "y" : word  // "the eighties"
        if let number = tens.firstIndex(of: ten), number > 0 { return (Double(number * 10), false) }
        if let number = smallOrdinals.firstIndex(of: word), number > 0 { return (Double(number), true) }
        if let number = tenOrdinals.firstIndex(of: word), number > 0 { return (Double(number * 10), true) }
        return nil
    }

    /// "1,000" is 1000, "21st" is 21 and "1940s" is 1940. nil for anything else, such as "h2o".
    private static func digits(_ word: String) -> String? {
        guard word.range(of: #"^[0-9]+(,[0-9]{3})*(\.[0-9]+)?(st|nd|rd|th|s)?$"#, options: .regularExpression) != nil else { return nil }
        return word.filter { $0.isNumber || $0 == "." }
    }
}
