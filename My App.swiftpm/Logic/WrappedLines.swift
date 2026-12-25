/// Text copied from a page or an email has a line break wherever the page was full, in the middle of sentences.
/// This puts those lines together again, and leaves lists alone.
struct WrappedLines {
    let reader: SentenceReader
    let language: any NoteLanguage
    let settings: QuestionMakerSettings

    func joined(_ lines: [NoteLine]) throws -> [NoteLine] {
        var joined: [NoteLine] = [], block: [NoteLine] = []
        for line in lines {
            try Task.checkCancellation()
            if line.startsBlock || line.isBulleted || !line.cells.isEmpty {
                joined += withWholeSentences(unwrapped(block))
                block = []
            }
            block.append(line)
        }
        return joined + withWholeSentences(unwrapped(block))
    }

    /// Lines that stand right below each other.
    private func unwrapped(_ block: [NoteLine]) -> [NoteLine] {
        let width = block.map(\.text.count).max() ?? 0
        guard block.count > 1, width >= settings.wrappedLetters else { return block }
        // The page was full if the first word of the next line did not fit any more.
        let isFull = zip(block, block.dropFirst()).map { line, next in
            line.cells.isEmpty && line.text.count + 1 + next.text.prefix { !$0.isWhitespace }.count > Int(Double(width) * settings.fullLine)
        }
        // Some lines of a list look full too. On a page many do, and most of those stop inside a sentence.
        let full = isFull.filter { $0 }.count
        let goingOn = zip(isFull, zip(block, block.dropFirst())).filter { $0 && breaksASentence($1.0, $1.1) }.count
        guard Double(full) >= Double(isFull.count) * settings.pageShare, Double(goingOn) > Double(full) * settings.pageShare else { return block }

        var lines = [block[0]]
        for (wasFull, next) in zip(isFull, block.dropFirst()) {
            if wasFull {
                lines[lines.count - 1].text += " " + next.text
                lines[lines.count - 1].original += " " + next.original
            } else {
                lines.append(next)
            }
        }
        return lines
    }

    /// "Napoleon was a general who" goes on in the line below. When that is likely but not sure, no card is made of half a sentence.
    private func withWholeSentences(_ block: [NoteLine]) -> [NoteLine] {
        var lines: [NoteLine] = []
        for next in block {
            guard let line = lines.last, line.cells.isEmpty, next.cells.isEmpty, !line.isUnclear, !next.isUnclear,
                  line.text.last.map(".!?:。？：".contains) == false else { lines.append(next); continue }
            let isUnfinished = line.text.last == "," || reader.isUnfinished(line.text)
            // Cheap questions first: most lines are whole.
            guard isUnfinished || next.text.contains("."), isRestOfASentence(next.text, mustEnd: !isUnfinished) else { lines.append(next); continue }
            if isUnfinished {
                lines[lines.count - 1].text += " " + next.text
                lines[lines.count - 1].original += " " + next.original
            } else {
                // The writer ends his sentences with a point, but not the first line.
                if let last = language.sentences(in: line.text).last, let fact = reader.fact(in: last, line: ""), fact.link != .label {
                    lines[lines.count - 1].isUnclear = true
                }
                lines.append(next)
            }
        }
        return lines
    }

    /// The first sentence of the line is no fact, label or question: "Bell. The radio was ...". A new sentence can start with "It".
    private func isRestOfASentence(_ text: String, mustEnd: Bool) -> Bool {
        guard let first = language.sentences(in: text).first, !first.contains(where: { ":：?？".contains($0) }), !mustEnd || first.last == "." else { return false }
        let isNew = first.first?.isUppercase == true && NoteWords.plain(first).first.map(NoteWords.pointing.contains) == true
        return !isNew && reader.fact(in: first, line: "") == nil
    }

    /// No end mark, a small letter behind it, and not two facts below each other.
    private func breaksASentence(_ line: NoteLine, _ next: NoteLine) -> Bool {
        line.text.last.map(".!?:。".contains) == false && next.text.first?.isLowercase == true
            && !(isOneFact(line) && isOneFact(next))
    }

    private func isOneFact(_ line: NoteLine) -> Bool { !line.text.contains(". ") && reader.fact(in: line.text, line: "") != nil }
}
