import Foundation

/// Cuts a line into the columns of a table, and picks the term and the meaning.
struct NoteColumns {
    let settings: QuestionMakerSettings
    // Patterns are kept: building one takes longer than using it. A dash between two numbers is a range.
    private let link = #/\s(?:is|are|was|were|means)(?:\s|$)|[:：](?:\s|$)|\D\s+[-–—=]+(?:\s|$)/#.ignoresCase()

    init(settings: QuestionMakerSettings) { self.settings = settings }

    /// "| Osmosis | movement of water |", or columns with a tab or a wide gap between them.
    /// `isAlone`: no line right above or below has a "|".
    func cells(of text: String, isAlone: Bool) -> [String] {
        var parts: [String]
        if text.contains("|") {
            guard !isInFormula(text, isAlone: isAlone) else { return [] }
            parts = text.components(separatedBy: "|").map(\.trimmed)
            if text.hasPrefix("|") { parts.removeFirst() }
            if text.hasSuffix("|"), parts.count > 2 { parts.removeLast() }
        } else {
            guard text.contains("\t") || text.contains("  ") else { return [] }
            let gap = String(repeating: " ", count: settings.columnSpaces)
            parts = text.replacingOccurrences(of: "\t", with: gap).components(separatedBy: gap).map(\.trimmed).filter(\.saysSomething)
            if !text.contains("\t"), let first = parts.first, isPartOfASentence(first) { return [] }
        }
        return parts.count > 1 ? parts : []
    }

    /// The lines of "|x|", "P(A|B)", "a || b", and of the command "ls | wc" in a sentence.
    private func isInFormula(_ text: String, isAlone: Bool) -> Bool {
        if text.hasPrefix("||") { return true }
        let parts = text.components(separatedBy: "|")
        if !parts.allSatisfy(\.hasWholeBrackets) || parts.dropFirst().contains(where: { $0.trimmed.hasPrefix(":") && $0.saysSomething }) { return true }
        guard !text.hasPrefix("|") else { return false }
        let touches = zip(parts, parts.dropFirst()).contains { $0.last?.isWhitespace == false || $1.first?.isWhitespace == false }
        return text.contains("||") || (isAlone && (touches || text.hasSuffix("."))) || (touches && parts[0].firstMatch(of: link) != nil)
    }

    /// Text from a PDF has wide gaps inside its sentences.
    private func isPartOfASentence(_ text: String) -> Bool {
        let words = NoteWords.plain(text)
        return text.last.map(".!?".contains) == true || text.firstMatch(of: link) != nil
            || (words.count > 1 && words.last.map { NoteWords.unfinished.contains($0) || NoteWords.goingOn.contains($0) } == true)
            || (words.count > 1 && words.first.map { NoteWords.opening.contains($0) || NoteWords.negative.contains($0) } == true)
    }

    /// The first row of a table: "Word | Type | Meaning".
    func areNames(_ cells: [String]) -> Bool {
        let keys = cells.map(NoteWords.key)
        return keys.allSatisfy(NoteWords.columnNames.contains) || places(keys) != nil
    }

    /// The term and its meaning. nil when nothing says which columns they are.
    /// Under a row of names that do not tell, such as "Organ | Function | Location", the first two.
    func pair(_ cells: [String], names: [String]) -> [String]? {
        if names.count == cells.count, let places = places(names.map(NoteWords.key)) { return [cells[places.term], cells[places.meaning]] }
        var cells = cells
        while cells.count > 2, cells.last?.saysSomething == false { cells.removeLast() }
        if cells.count > 2, let first = cells.first, first.hasNumber, first.allSatisfy({ $0.isNumber || ".)".contains($0) }) { cells.removeFirst() }
        return cells.count == 2 || !names.isEmpty ? Array(cells.prefix(2)) : nil
    }

    private func places(_ keys: [String]) -> (term: Int, meaning: Int)? {
        guard let term = keys.firstIndex(where: NoteWords.termNames.contains), let meaning = keys.firstIndex(where: NoteWords.meaningNames.contains)
        else { return nil }
        return (term, meaning)
    }
}
