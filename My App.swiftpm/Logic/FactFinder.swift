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
        var rest = try WrappedLines(reader: reader, language: language, settings: settings).joined(NoteLines(reader: reader, settings: settings).lines(of: notes))[...]
        if let first = rest.first, first.cells.isEmpty, shapes.isNameOfNotes(first.text) { found.skipped.append(first.original); rest.removeFirst() }
        while let line = rest.popFirst() {
            try Task.checkCancellation()
            if line.isUnclear { found.skipped.append(line.original); continue }
            if line.cells.isEmpty, let title = shapes.chapterTitle(line.text) { try readChapter(title, line, &rest, into: &found); continue }
            if !line.cells.isEmpty { readRow(line, into: &found) }
            else if let label = shapes.openLabel(line.text) { readLabel(label, line, &rest, into: &found) }
            else { try readSentences(line, &rest, into: &found) }
        }
        return withoutRepeats(found)
    }

    // MARK: Lines

    /// "Topic 1: Osmosis is the movement of water". A short title, such as "Chapter 3: Cells", is only a heading.
    private func readChapter(_ title: String, _ line: NoteLine, _ rest: inout ArraySlice<NoteLine>, into found: inout FoundFacts) throws {
        guard title.contains("?") || reader.isHeadingWithFact(title) || NoteWords.plain(title).count > settings.titleWords else { return }
        var line = line
        line.text = title
        try readSentences(line, &rest, into: &found)
    }

    /// A row of a table: its term and meaning. The other columns are left out and NOT listed as skipped: with a card made from the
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

    private func readSentences(_ line: NoteLine, _ rest: inout ArraySlice<NoteLine>, into found: inout FoundFacts) throws {
        if let marked = shapes.markedQuestion(line.text) {
            return readQuestion(marked.question, answer: marked.answer ?? answerBelow(line, marked.question, &rest), line, into: &found)
        }
        let sentences = sentences(in: line.text)
        var waiting = sentences[...], left: [String] = []
        while let sentence = waiting.popFirst() {
            try Task.checkCancellation()  // here too, because a whole page can be one line
            let several = reader.factsBetweenSemicolons(in: sentence, line: line.original)
            if sentence.endsWithQuestionMark {
                let next = waiting.first?.endsWithQuestionMark == false ? waiting.popFirst() : nil
                readQuestion(sentence, answer: next ?? (waiting.isEmpty ? answerBelow(line, sentence, &rest) : nil), line, into: &found)
            } else if !several.isEmpty {
                found.facts += several
            } else if let fact = reader.fact(in: sentence, line: line.original) {
                found.facts.append(fact)
            } else {
                left.append(sentence)
            }
        }
        // Of a paragraph only the sentences without a fact are listed.
        if left.count < sentences.count { found.skipped += left }
        else if !(shapes.isTitle(line) && rest.first.map(isStartOfSomething) == true) { found.skipped.append(line.original) }
    }

    /// The line below a title: of the same block, and something that is read. Else the title is listed, so nothing is lost.
    private func isStartOfSomething(_ next: NoteLine) -> Bool {
        !next.startsBlock && givesSomething(next)
    }

    private func givesSomething(_ next: NoteLine) -> Bool {
        !next.isUnclear && (!shapes.isPlain(next) || sentences(in: next.text).contains { reader.fact(in: $0, line: "") != nil })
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
    private func answerBelow(_ line: NoteLine, _ question: String, _ rest: inout ArraySlice<NoteLine>) -> String? {
        guard let next = rest.first else { return nil }
        if let answer = shapes.markedAnswer(next.text) { rest.removeFirst(); return answer }
        if isAboutSomethingElse(next.text, than: question) { return nil }
        if let only = onlyPoint(under: line, rest) { rest.removeFirst(); return only.text }
        guard !next.startsBlock, !next.isBulleted, !line.isBulleted || line.isNumbered, shapes.isPlain(next) else { return nil }
        rest.removeFirst()
        return next.text
    }

    /// "Diffusion is the spreading of particles" below "What is osmosis?": a fact that shares no word with the question.
    private func isAboutSomethingElse(_ text: String, than question: String) -> Bool {
        guard let fact = reader.fact(in: text, line: ""), fact.link != .label else { return false }
        let asked = Set(NoteWords.compared(question)).subtracting(PlainNoteLanguageSettings().smallWords)
        return asked.isDisjoint(with: fact.termSide.words.union(fact.meaningSide.words))
    }

    // MARK: A term with nothing behind it

    /// The meaning can stand below. A label above a list is a heading. Else the user has to help.
    private func readLabel(_ label: String, _ line: NoteLine, _ rest: inout ArraySlice<NoteLine>, into found: inout FoundFacts) {
        if let below = onlyPoint(under: line, rest) ?? onlyPlainLine(under: line, rest),
           let fact = reader.labelFact(label, below.text, line: line.original) {
            rest.removeFirst()
            found.facts.append(fact)
        } else if isAboveList(line, rest) {
            if rest.first.map(givesSomething) == false { found.skipped.append(line.original) }  // nothing came of the list either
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
        return line.startsBlock && !next.startsBlock && !line.isBulleted && line.text.last.map(":：".contains) == true && !shapes.isPlain(next)
            && (!next.cells.isEmpty || shapes.openLabel(next.text) == nil)  // "Osmosis:" above "Diffusion:"
    }

    // MARK: What stands below a line

    private func isUnder(_ next: NoteLine, _ line: NoteLine) -> Bool {
        next.isBulleted && (!line.isBulleted || (line.isNumbered && !next.isNumbered)) || (!next.startsBlock && next.indent > line.indent)
    }

    /// A list of one point that is no fact itself. With more points, none of them is the whole answer.
    private func onlyPoint(under line: NoteLine, _ rest: ArraySlice<NoteLine>) -> NoteLine? {
        guard let next = rest.first, isUnder(next, line), shapes.isPlain(next) else { return nil }
        let second = rest.dropFirst().first
        return second.map { !$0.startsBlock && isUnder($0, line) } == true ? nil : next
    }

    private func onlyPlainLine(under line: NoteLine, _ rest: ArraySlice<NoteLine>) -> NoteLine? {
        guard let next = rest.first, !next.startsBlock, !next.isBulleted, !line.isBulleted || line.isNumbered, shapes.isPlain(next) else { return nil }
        let second = rest.dropFirst().first
        return second.map { !$0.startsBlock && shapes.isPlain($0) } == true ? nil : next
    }

    // MARK: Repeats

    /// One of each fact. A term that is explained elsewhere in the notes needs no help. "bb" is not explained by "Bb", but "ox" is by "Ox".
    private func withoutRepeats(_ found: FoundFacts) -> FoundFacts {
        var found = found, seen = Set<String>()
        found.facts = found.facts.filter { seen.insert($0.key).inserted }
        var known = Set(found.facts.map { NoteWords.withoutCapital(($0.link == .question ? $0.meaningSide : $0.termSide).key) })
        found.open = found.open.filter {
            known.insert(NoteWords.withoutCapital(NoteWords.compared($0.known, keepsSymbols: true).joined(separator: " "))).inserted
        }
        return found
    }
}
