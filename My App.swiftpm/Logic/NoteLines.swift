import Foundation

/// One line of the notes, without its bullet and markdown.
struct NoteLine: Equatable {
    var original: String
    var text: String
    var cells: [String] = []     // of a table row, else empty
    var indent = 0
    var isBulleted = false
    var isUnclear = false        // "- 5": a bullet or a minus
    var startsBlock = false      // the first line, or the first after a blank line, a heading or a ruled line
}

/// Cuts notes into lines. Blank lines, headings and ruled lines are gone, but the next line knows about them.
struct NoteLines {
    let settings: QuestionMakerSettings
    // Bullets, boxes and numbers. A single letter needs a bracket, because "E. coli" is a name.
    private let bullet = #/^(?:[•‣◦▪●○■→➢✓>*+–—-]\s*|\[[ xX]?\]\s+|\(?\d{1,2}[.)]\s+|\(?[a-zA-Z]\)\s+)/#
    private let listNumber = #/^\d{1,2}[.)]\s/#
    private static let signs: Set<Character> = ["-", "–", "—", "+", ">"]  // bullets that can also be the sign of a number

    init(settings: QuestionMakerSettings) { self.settings = settings }

    func lines(of notes: String) -> [NoteLine] {
        var lines: [NoteLine] = []
        let raws = notes.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)
        let bullets = surelyBullets(raws)
        var startsBlock = true, hadColumnNames = false  // hadColumnNames: of the table being read
        for raw in raws {
            guard raw.saysSomething else {
                // A ruled line under a table row or a title: that row holds the names of the columns, that title is a heading.
                if let last = lines.last, isRule(raw) {
                    let isTable = !last.cells.isEmpty && raw.contains(where: "|+".contains)
                    if isTable ? !hadColumnNames : last.cells.isEmpty && raw.contains("=") { lines.removeLast() }
                    hadColumnNames = isTable || hadColumnNames
                }
                startsBlock = true
                continue
            }
            if raw.trimmed.hasPrefix("#"), raw.trimmed.firstMatch(of: #/^#{1,6}\s/#) != nil { startsBlock = true; continue }
            var line = clean(raw, bullets)
            if line.cells.isEmpty { hadColumnNames = false }
            else if lines.last?.cells.isEmpty != false, line.cells.allSatisfy({ NoteWords.columnNames.contains(NoteWords.key($0)) }) { continue }
            line.startsBlock = startsBlock
            startsBlock = false
            lines.append(line)
        }
        return lines
    }

    private func isRule(_ raw: String) -> Bool { raw.trimmed.count > 2 && raw.allSatisfy { "|-:=+ \t".contains($0) } }

    private func clean(_ raw: String, _ bullets: Set<Character>) -> NoteLine {
        let indent = raw.prefix(while: \.isWhitespace).reduce(0) { $0 + ($1 == "\t" ? 4 : 1) }
        let unmarked = withoutMarkdown(raw.trimmed)
        let (text, isUnclear) = withoutBullets(unmarked, bullets)
        var line = NoteLine(original: raw.trimmed, text: text, indent: indent, isBulleted: text != unmarked, isUnclear: isUnclear)
        line.cells = cells(of: text)
        line.text = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return line
    }

    /// **bold**, *italic*, `code`, ==marked== and [links](address).
    private func withoutMarkdown(_ text: String) -> String {
        guard text.contains(where: { "*_`=~[".contains($0) }) else { return text }
        return text
            .replacing(#/\[([^\]]+)\]\([^)\s]+\)/#) { $0.output.1 }
            .replacing(#/\*\*|__|`|==|~~/#, with: "")
            .replacing(#/\*(\S(?:[^*]*\S)?)\*/#) { $0.output.1 }
            .replacing(#/\b_(\S(?:[^_]*\S)?)_\b/#) { $0.output.1 }
    }

    /// Bullets can stand behind each other: "> - 1. [x] ".
    /// In front of a number, a dash that touches it is a minus, and so is a second mark: "- -5", "- - 5".
    private func withoutBullets(_ text: String, _ bullets: Set<Character>) -> (text: String, isUnclear: Bool) {
        var rest = text
        while let mark = rest.firstMatch(of: bullet) {
            let next = String(rest[mark.range.upperBound...])
            guard next.saysSomething else { break }
            if let sign = rest.first, Self.signs.contains(sign) {
                let isSecond = rest != text, isTight = rest.dropFirst().first?.isWhitespace == false
                if NoteSigns.startsWithAmount(next), next.firstMatch(of: listNumber) == nil {
                    if isSecond || isTight { break }
                    if !startsWithYear(next), !bullets.contains(sign) { return (rest, true) }
                } else if isSecond, NoteSigns.dashes.contains(sign), text.first.map(NoteSigns.dashes.contains) == true, isTight {
                    break  // "- -ase"
                }
            }
            rest = next
        }
        return (rest, false)
    }

    /// The marks that stand in front of words somewhere in the notes. There "- 5" is a bullet too.
    private func surelyBullets(_ raws: [String]) -> Set<Character> {
        Set(raws.compactMap { raw in
            let line = raw.trimmed
            guard let mark = line.first, Self.signs.contains(mark), line.saysSomething, !NoteSigns.startsWithAmount(line.dropFirst()) else { return nil }
            return mark
        })
    }

    private func startsWithYear(_ text: String) -> Bool {
        let number = text.prefix(while: \.isNumber), next = text.dropFirst(number.count).prefix(2)
        guard let year = Int(number), settings.years.contains(year) else { return false }
        return !(".,".contains(next.first ?? " ") && next.last?.isNumber == true)
    }

    /// "| Osmosis | movement of water |", or two columns with a tab or a wide gap between them.
    private func cells(of text: String) -> [String] {
        var parts: [String]
        if text.contains("|") {
            parts = text.components(separatedBy: "|").map(\.trimmed)
            if text.hasPrefix("|") { parts.removeFirst() }
            if text.hasSuffix("|"), parts.count > 2 { parts.removeLast() }
        } else {
            guard text.contains("\t") || text.contains("  ") else { return [] }
            let gap = String(repeating: " ", count: settings.columnSpaces)
            parts = text.replacingOccurrences(of: "\t", with: gap).components(separatedBy: gap).map(\.trimmed).filter(\.saysSomething)
        }
        return parts.count > 1 ? parts : []
    }
}
