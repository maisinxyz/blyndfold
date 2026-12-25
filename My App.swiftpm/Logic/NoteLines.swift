import Foundation

/// One line of the notes, without its bullet and markdown.
struct NoteLine: Equatable {
    var original: String
    var text: String
    var cells: [String] = []     // the term and the meaning of a table row, else empty
    var indent = 0
    var isBulleted = false
    var isNumbered = false       // the bullet is a number or a letter
    var isUnclear = false        // "- 5" can be a minus, three columns have no clear term and meaning, a sentence can go on below
    var startsBlock = false      // the first line, or the first after a blank line, a heading or a ruled line
}

/// Cuts notes into lines. Blank lines, headings and ruled lines are gone, but the next line knows about them.
struct NoteLines {
    private let settings: QuestionMakerSettings
    private let reader: SentenceReader
    private let columns: NoteColumns
    // Bullets, boxes and numbers. A single letter needs a bracket, because "E. coli" is a name.
    private let bullet = #/^(?:[•‣◦▪●○■→➢✓>*+–—-]\s*|\[[ xX]?\]\s+|\(?\d{1,2}[.)]\s+|\[\d+\]\s+|\(?[a-zA-Z]\)\s+)/#
    private let listNumber = #/^\d{1,2}[.)]\s/#
    private static let signs: Set<Character> = ["-", "–", "—", "+", ">"]  // bullets that can also be the sign of a number

    /// Which signs are surely bullets in these notes.
    private struct Bullets {
        var beforeWords: Set<Character> = []    // somewhere "- word": then "- 5" is a bullet too
        var touching: [Character: Int] = [:]    // how often "-word". Once it can be "-ation"
        var endings: [Character: Int] = [:]     // how often the word is as short as in "-ase"
        var asked: Set<Int> = []                // lines below a question or a label, where "- 1" can be the answer
        var alone: Set<Int> = []                // lines with no "|" in the lines around them
        var inList: Set<Int> = []               // lines with a mark and a space, with such a line right above or below
    }

    init(reader: SentenceReader, settings: QuestionMakerSettings) {
        (self.reader, self.settings) = (reader, settings)
        columns = NoteColumns(settings: settings)
    }

    func lines(of notes: String) throws -> [NoteLine] {
        var lines: [NoteLine] = []
        let raws = notes.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)
        let bullets = bullets(in: raws)
        var startsBlock = true, names: [String]?  // names: of the columns of the table being read
        for (index, raw) in raws.enumerated() {
            try Task.checkCancellation()
            guard raw.saysSomething else {
                // A ruled line under a table row or a title: that row holds the names of the columns, that title is a heading.
                if let last = lines.last, isRule(raw) {
                    let isTable = !last.cells.isEmpty && raw.contains(where: "|+".contains)
                    if isTable {
                        if names == nil { names = last.cells; lines.removeLast() }
                    } else if last.cells.isEmpty, raw.contains("="), reader.fact(in: last.text, line: "") == nil {
                        lines.removeLast()
                    }
                }
                startsBlock = true
                continue
            }
            var raw = raw.trimmed[...], isHeading = false
            if raw.first == "#", let mark = raw.firstMatch(of: #/^#{1,6}\s+/#) { (raw, isHeading) = (raw[mark.range.upperBound...], true) }
            var line = clean(isHeading ? String(raw) : raws[index], bullets, index)
            line.original = raws[index].trimmed
            if isHeading, !line.cells.isEmpty || !reader.isHeadingWithFact(line.text) { startsBlock = true; continue }
            if line.cells.isEmpty {
                names = nil
            } else if lines.last?.cells.isEmpty != false, columns.areNames(line.cells) {
                names = line.cells
                continue
            } else if let pair = columns.pair(line.cells, names: names ?? []) {
                line.cells = pair
            } else {
                line.isUnclear = true
            }
            line.startsBlock = startsBlock || isHeading
            startsBlock = isHeading
            lines.append(line)
        }
        return lines
    }

    private func isRule(_ raw: String) -> Bool { raw.trimmed.count > 2 && raw.allSatisfy { "|-:=+ \t".contains($0) } }

    private func clean(_ raw: String, _ bullets: Bullets, _ index: Int) -> NoteLine {
        let indent = raw.prefix(while: \.isWhitespace).reduce(0) { $0 + ($1 == "\t" ? settings.tabSpaces : 1) }
        let unmarked = raw.trimmed.withoutMarkdown
        let (text, isNumbered, isUnclear) = withoutBullets(unmarked, bullets, index)
        var line = NoteLine(original: raw.trimmed, text: text, indent: indent, isBulleted: text != unmarked, isUnclear: isUnclear)
        line.isNumbered = isNumbered
        line.cells = columns.cells(of: text, isAlone: bullets.alone.contains(index))
        line.text = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return line
    }

    // MARK: Bullets

    /// Bullets can stand behind each other: "> - 1. [x] ".
    /// In front of a number, a dash that touches it is a minus, and so is a second mark: "- -5", "- - 5".
    private func withoutBullets(_ text: String, _ bullets: Bullets, _ index: Int) -> (text: String, isNumbered: Bool, isUnclear: Bool) {
        var rest = text, isNumbered = false
        while let mark = rest.firstMatch(of: bullet) {
            let next = String(rest[mark.range.upperBound...])
            guard next.saysSomething else { break }
            if let sign = rest.first, Self.signs.contains(sign) {
                let isSecond = rest != text, isTight = rest.dropFirst().first?.isWhitespace == false
                if NoteSigns.startsWithAmount(next), next.firstMatch(of: listNumber) == nil {
                    if isSecond || isTight { break }
                    let isAnswer = bullets.asked.contains(index) && next.split(separator: " ").count <= 2  // "- 273 °C" below "Absolute zero:"
                    let isInList = bullets.inList.contains(index) || (bullets.beforeWords.contains(sign) && !isAnswer)
                    if !isInList, !startsWithYear(next) { return (rest, isNumbered, true) }
                } else if isTight, sign != ">" {
                    // "- -ase", and "-ase", "+ve" or "-OH" without other lines like "-osmosis". An ending has no capital.
                    if isSecond, text.first.map(NoteSigns.dashes.contains) == true { break }
                    let touching = bullets.touching[sign, default: 0]
                    let isEnding = isShort(next) ? touching <= bullets.endings[sign, default: 0] : touching < 2
                    if isSymbol(next) ? touching == 0 : next.first?.isLowercase == true && isEnding { break }
                }
            }
            // "1. ", "(b) ", not "[x] "
            isNumbered = isNumbered || rest[mark.range].contains { $0.isNumber || ($0.isLetter && !rest.hasPrefix("[")) }
            rest = next
        }
        return (rest, isNumbered, false)
    }

    private func bullets(in raws: [String]) -> Bullets {
        var bullets = Bullets()
        var above: Character?  // the mark of the line above, when a space stands behind it
        for (index, raw) in raws.enumerated() {
            let line = raw.trimmed
            if index > 0, let end = raws[index - 1].trimmed.last(where: { $0 != "*" && $0 != "_" }), "?:？：".contains(end) { bullets.asked.insert(index) }
            if ![index - 1, index + 1].contains(where: { raws.indices.contains($0) && raws[$0].contains("|") }) { bullets.alone.insert(index) }
            guard let mark = line.first, Self.signs.contains(mark), line.saysSomething, let next = line.dropFirst().first else { above = nil; continue }
            if !NoteSigns.startsWithAmount(line.dropFirst()) { bullets.beforeWords.insert(mark) }
            if next.isLetter, !isSymbol(line.dropFirst()) {
                if next.isLowercase, isShort(line.dropFirst()) { bullets.endings[mark, default: 0] += 1 } else { bullets.touching[mark, default: 0] += 1 }
            }
            if next.isWhitespace, above == mark { bullets.inList.formUnion([index - 1, index]) }
            above = next.isWhitespace ? mark : nil
        }
        return bullets
    }

    private func isShort(_ text: some StringProtocol) -> Bool { text.prefix(while: \.isLetter).count <= settings.endingLetters }

    /// "OH", "COOH", "NH2", "x": with a dash in front it is a group of atoms or a negative.
    private func isSymbol(_ text: some StringProtocol) -> Bool {
        let word = text.prefix { $0.isLetter || $0.isNumber }
        return word.count == 1 || (!word.isEmpty && !word.contains(where: \.isLowercase) && word.contains(where: \.isUppercase))
    }

    private func startsWithYear(_ text: String) -> Bool {
        let number = text.prefix(while: \.isNumber), next = text.dropFirst(number.count).prefix(2)
        guard let year = Int(number), settings.years.contains(year) else { return false }
        return !(".,".contains(next.first ?? " ") && next.last?.isNumber == true)
    }
}
