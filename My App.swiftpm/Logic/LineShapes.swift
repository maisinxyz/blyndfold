/// Says what kind of line of the notes this is, from how it looks.
struct LineShapes {
    let reader: SentenceReader
    let settings: QuestionMakerSettings

    // Patterns are kept: building one takes longer than using it.
    private let chapter = #/(?:(?:chapter|unit|lesson|week|lecture|section|module|topic|pages?|pp?\.|ch\.)\s*|ch\s+)\d[\d.]*\s*(?:[:：–—-]\s*(.*))?/#.ignoresCase()
    private let endsWithChapter = #/.*[:：–—-]\s+(?:chapter|unit|lesson|week|lecture|section|module|topic)\s*\d+/#.ignoresCase()
    private let notesAbout = #/\w+\snotes\s*[:：–—-].*/#.ignoresCase()
    private let questionThenAnswer = #/([^?]+\?)\s*[:：–—-]+\s+(.+)/#
    private let questionMark = #/^(?:q|question)\s*\d*\s*[:：.)]\s*/#.ignoresCase()
    private let answerMark = #/^(?:a|ans|answer)\s*\d*\s*[:：.)]\s*/#.ignoresCase()
    private let answerInside = #/\s+(?:a|ans|answer)\s*\d*\s*[:：]\s*/#.ignoresCase()
    private let emptySide = #/[:：]|\s[-–—=]/#

    init(reader: SentenceReader, settings: QuestionMakerSettings) { (self.reader, self.settings) = (reader, settings) }

    // MARK: Headings

    /// What "Chapter 3: Cells" is about, or "" for "Biology - Unit 4". nil for "Chapter 7 is a kind of bankruptcy" and "CH 4: methane".
    func chapterTitle(_ text: String) -> String? {
        if !text.hasPrefix("CH "), let found = text.wholeMatch(of: chapter) { return found.output.1.map(String.init) ?? "" }
        return text.wholeMatch(of: endsWithChapter) == nil ? nil : ""
    }

    /// "History notes - the war". In the first line only: "Bank notes: paper money" looks the same.
    func isNameOfNotes(_ text: String) -> Bool { text.wholeMatch(of: notesAbout) != nil }

    /// A short line above others that says nothing alone, such as "The cell".
    func isTitle(_ line: NoteLine) -> Bool {
        line.startsBlock && !line.isBulleted && line.text.first?.isLowercase == false
            && line.text.last.map(".!?,;".contains) == false && NoteWords.plain(line.text).count <= settings.titleWords
    }

    // MARK: Questions

    /// "Q: Who wrote Hamlet? A: Shakespeare", or "Who wrote Hamlet? - Shakespeare". The answer can also stand below.
    func markedQuestion(_ text: String) -> (question: String, answer: String?)? {
        if text.contains("?"), let sides = text.wholeMatch(of: questionThenAnswer) {
            return (String(sides.output.1), String(sides.output.2))
        }
        guard text.first?.lowercased() == "q", let mark = text.firstMatch(of: questionMark) else { return nil }
        let question = String(text[mark.range.upperBound...])
        guard let middle = question.firstMatch(of: answerInside) else { return (question, nil) }
        return (String(question[..<middle.range.lowerBound]), String(question[middle.range.upperBound...]))
    }

    /// "A: Shakespeare"
    func markedAnswer(_ text: String) -> String? {
        text.firstMatch(of: answerMark).map { String(text[$0.range.upperBound...]) }
    }

    // MARK: Terms

    /// "Osmosis:", "Osmosis -", "Osmosis: ___"
    func openLabel(_ text: String) -> String? {
        let end = text.lastIndex { $0.isLetter || $0.isNumber }.map(text.index(after:)) ?? text.startIndex
        guard let mark = text[end...].firstMatch(of: emptySide) else { return nil }
        guard !String(text[mark.range.upperBound...]).trimmed.isOneSign else { return nil }  // "Dollar: $"
        let label = String(text[..<mark.range.lowerBound]).trimmed
        // "Chloride: Cl -" has a meaning already.
        if !text[mark.range].contains(where: { ":：".contains($0) }), reader.fact(in: label, line: "")?.link == .label { return nil }
        return label.saysSomething && !label.endsWithQuestionMark ? label : nil
    }

    /// No question, no table row, no "term:" and no "term: meaning". A sentence with "is" can be an answer.
    func isPlain(_ line: NoteLine) -> Bool {
        guard !line.isUnclear, line.cells.isEmpty, !line.text.contains(where: { "?？؟".contains($0) }), openLabel(line.text) == nil, markedQuestion(line.text) == nil,
              chapterTitle(line.text) == nil else { return false }
        return reader.fact(in: line.text, line: "")?.link != .label
    }
}
