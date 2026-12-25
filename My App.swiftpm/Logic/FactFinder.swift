import Foundation

/// The first step of the rules method (engineering-spec 3.8): notes to facts. Nothing is guessed. What does not fit is listed.
struct FactFinder {
    private let language: any NoteLanguage
    private let settings: QuestionMakerSettings
    private let reader: SentenceReader
    private let shapes: LineShapes

    init(language: any NoteLanguage, settings: QuestionMakerSettings = QuestionMakerSettings()) {
        self.language = language
        self.settings = settings
        reader = SentenceReader(settings: settings)
        shapes = LineShapes(reader: reader, settings: settings)
    }

    func find(in notes: String) throws -> FoundFacts {
        var found = FoundFacts()
        var rest = WrappedLines(reader: reader, settings: settings).joined(NoteLines(settings: settings).lines(of: notes))[...]
        while let line = rest.popFirst() {
            try Task.checkCancellation()
            if line.isUnclear { found.skipped.append(line.original); continue }
            if shapes.isChapter(line.text) { continue }
            if !line.cells.isEmpty { readRow(line, into: &found) }
            else if let label = shapes.openLabel(line.text) { readLabel(label, line, &rest, into: &found) }
            else { readSentences(line, &rest, into: &found) }
        }
        return withoutRepeats(found)
    }

    // MARK: Lines

    /// A row of a table: the first two columns. The others are left out and NOT listed as skipped: with a card made from the
    /// row, listing the row too would say that nothing came of it.
    private func readRow(_ line: NoteLine, into found: inout FoundFacts) {
        let term = line.cells[0], meaning = line.cells[1]
        if term.endsWithQuestionMark {
            readQuestion(term, answer: meaning, line, into: &found)
        } else if let fact = reader.labelFact(term, meaning, line: line.original) {
            found.facts.append(fact)
        } else if !meaning.saysSomething, reader.isTerm(term.withoutEndMarks) {
            found.open.append((term.withoutEndMarks, line.original))
        } else {
            found.skipped.append(line.original)
        }
    }

    // MARK: Sentences

    private func readSentences(_ line: NoteLine, _ rest: inout ArraySlice<NoteLine>, into found: inout FoundFacts) {
        if let marked = shapes.markedQuestion(line.text) {
            return readQuestion(marked.question, answer: marked.answer ?? answerBelow(line, &rest), line, into: &found)
        }
        let sentences = sentences(in: line.text)
        var waiting = sentences[...], left: [String] = []
        while let sentence = waiting.popFirst() {
            if sentence.endsWithQuestionMark {
                let next = waiting.first?.endsWithQuestionMark == false ? waiting.popFirst() : nil
                readQuestion(sentence, answer: next ?? (waiting.isEmpty ? answerBelow(line, &rest) : nil), line, into: &found)
            } else if let fact = reader.fact(in: sentence, line: line.original) {
                found.facts.append(fact)
            } else {
                left.append(sentence)
            }
        }
        // Of a paragraph only the sentences without a fact are listed.
        if left.count < sentences.count { found.skipped += left }
        else if !shapes.isTitle(line, hasMore: !rest.isEmpty) { found.skipped.append(line.original) }
    }

    /// A cut inside brackets, such as after "(e.g.", is no end of a sentence.
    private func sentences(in text: String) -> [String] {
        var whole: [String] = []
        for part in language.sentences(in: text).map(\.trimmed) where !part.isEmpty {
            if let last = whole.last, !last.hasWholeBrackets, text.hasWholeBrackets { whole[whole.count - 1] = last + " " + part }
            else { whole.append(part) }
        }
        return whole.filter(\.saysSomething)
    }

    // MARK: Questions

    private func readQuestion(_ question: String, answer: String?, _ line: NoteLine, into found: inout FoundFacts) {
        if let answer, let fact = reader.questionFact(question, answer, line: line.original) {
            found.facts.append(fact)
        } else {
            found.open.append((question, line.original))
            if let answer, answer.saysSomething { found.skipped.append(answer) }  // it was too long
        }
    }

    /// The answer in the next line: marked with "A:", one point below the question, or a plain line that is not the next term.
    private func answerBelow(_ line: NoteLine, _ rest: inout ArraySlice<NoteLine>) -> String? {
        guard let next = rest.first else { return nil }
        if let answer = shapes.markedAnswer(next.text) { rest.removeFirst(); return answer }
        if let only = onlyPoint(under: line, rest) { rest.removeFirst(); return only.text }
        guard !next.startsBlock, !next.isBulleted, !line.isBulleted, shapes.isPlain(next) else { return nil }
        rest.removeFirst()
        return next.text
    }

    // MARK: A term with nothing behind it

    /// The meaning can stand below. A label above a list is a heading. Else the user has to help.
    private func readLabel(_ label: String, _ line: NoteLine, _ rest: inout ArraySlice<NoteLine>, into found: inout FoundFacts) {
        if let below = onlyPoint(under: line, rest) ?? onlyPlainLine(under: line, rest),
           let fact = reader.labelFact(label, below.text, line: line.original) {
            rest.removeFirst()
            found.facts.append(fact)
        } else if isAboveList(line, rest) {
            return
        } else if reader.isTerm(label) {
            found.open.append((label, line.original))
        } else {
            found.skipped.append(line.original)
        }
    }

    private func isAboveList(_ line: NoteLine, _ rest: ArraySlice<NoteLine>) -> Bool {
        guard let next = rest.first, !next.isUnclear else { return false }
        if isUnder(next, line) { return true }
        // Without bullets "Key words:" looks like a term. At the start of a block, with a fact right below, it is a heading.
        return line.startsBlock && !next.startsBlock && !line.isBulleted && !shapes.isPlain(next)
    }

    // MARK: What stands below a line

    private func isUnder(_ next: NoteLine, _ line: NoteLine) -> Bool {
        (next.isBulleted && !line.isBulleted) || (!next.startsBlock && next.indent > line.indent)
    }

    /// A list of one point that is no fact itself. With more points, none of them is the whole answer.
    private func onlyPoint(under line: NoteLine, _ rest: ArraySlice<NoteLine>) -> NoteLine? {
        guard let next = rest.first, isUnder(next, line), shapes.isPlain(next) else { return nil }
        let second = rest.dropFirst().first
        return second.map { !$0.startsBlock && isUnder($0, line) } == true ? nil : next
    }

    private func onlyPlainLine(under line: NoteLine, _ rest: ArraySlice<NoteLine>) -> NoteLine? {
        guard let next = rest.first, !next.startsBlock, !next.isBulleted, !line.isBulleted, shapes.isPlain(next) else { return nil }
        let second = rest.dropFirst().first
        return second.map { !$0.startsBlock && shapes.isPlain($0) } == true ? nil : next
    }

    // MARK: Repeats

    /// One of each fact. A term that is explained elsewhere in the notes needs no help.
    private func withoutRepeats(_ found: FoundFacts) -> FoundFacts {
        var found = found, seen = Set<String>()
        found.facts = found.facts.filter { seen.insert($0.key).inserted }
        var known = Set(found.facts.map { NoteWords.key($0.link == .question ? $0.meaning : $0.term) })
        found.open = found.open.filter { known.insert(NoteWords.key($0.known)).inserted }
        return found
    }
}
