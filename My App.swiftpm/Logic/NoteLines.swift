import Foundation

/// One line of the notes, without its bullet and markdown.
struct NoteLine: Equatable {
    var original: String
    var text: String
    var cells: [String] = []     // of a table row, else empty
    var indent = 0
    var isBulleted = false
    var startsBlock = false      // the first line, or the first after a blank line, a heading or a ruled line
}

/// Cuts notes into lines. Blank lines, headings and ruled lines are gone, but the next line knows about them.
struct NoteLines {
    let settings: QuestionMakerSettings
    // Bullets, boxes and numbers. A single letter needs a bracket, because "E. coli" is a name.
    private let bullet = #/^(?:[•‣◦▪●○■→➢✓>*+]\s*|[-–—](?!\s*\d)\s*|[-–—]\s+|\[[ xX]?\]\s+|\(?\d{1,2}[.)]\s+|\(?[a-zA-Z]\)\s+)/#

    init(settings: QuestionMakerSettings) { self.settings = settings }

    func lines(of notes: String) -> [NoteLine] {
        var lines: [NoteLine] = []
        var startsBlock = true, hadColumnNames = false  // hadColumnNames: of the table being read
        for raw in notes.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init) {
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
            var line = clean(raw)
            if line.cells.isEmpty { hadColumnNames = false }
            else if lines.last?.cells.isEmpty != false, line.cells.allSatisfy({ NoteWords.columnNames.contains(NoteWords.key($0)) }) { continue }
            line.startsBlock = startsBlock
            startsBlock = false
            lines.append(line)
        }
        return lines
    }

    private func isRule(_ raw: String) -> Bool { raw.trimmed.count > 2 && raw.allSatisfy { "|-:=+ \t".contains($0) } }

    private func clean(_ raw: String) -> NoteLine {
        let indent = raw.prefix(while: \.isWhitespace).reduce(0) { $0 + ($1 == "\t" ? 4 : 1) }
        let unmarked = withoutMarkdown(raw.trimmed)
        let text = withoutBullets(unmarked)
        var line = NoteLine(original: raw.trimmed, text: text, indent: indent, isBulleted: text != unmarked)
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
    private func withoutBullets(_ text: String) -> String {
        var rest = text
        while let mark = rest.firstMatch(of: bullet) {
            let next = String(rest[mark.range.upperBound...])
            guard next.saysSomething else { break }
            rest = next
        }
        return rest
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
