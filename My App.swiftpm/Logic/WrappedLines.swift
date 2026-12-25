/// Text copied from a page or an email has a line break wherever the page was full, in the middle of sentences.
/// This puts those lines together again, and leaves lists alone.
struct WrappedLines {
    let reader: SentenceReader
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
                  line.text.last.map(".!?:。？：".contains) == false, next.text.first?.isLowercase == true,
                  !next.text.contains(where: { ":：?？".contains($0) }), reader.fact(in: next.text, line: "") == nil else { lines.append(next); continue }
            if isUnfinished(line.text) {
                lines[lines.count - 1].text += " " + next.text
                lines[lines.count - 1].original += " " + next.original
            } else {
                // The writer ends his sentences with a point, but not the first line.
                if next.text.last == ".", let fact = reader.fact(in: line.text, line: ""), fact.link != .label { lines[lines.count - 1].isUnclear = true }
                lines.append(next)
            }
        }
        return lines
    }

    private func isUnfinished(_ text: String) -> Bool {
        guard text.last != ",", let last = NoteWords.plain(text).last else { return text.last == "," }
        return NoteWords.goingOn.contains(last)
    }

    /// No end mark, a small letter behind it, and not two facts below each other.
    private func breaksASentence(_ line: NoteLine, _ next: NoteLine) -> Bool {
        line.text.last.map(".!?:。".contains) == false && next.text.first?.isLowercase == true
            && !(isOneFact(line) && isOneFact(next))
    }

    private func isOneFact(_ line: NoteLine) -> Bool { !line.text.contains(". ") && reader.fact(in: line.text, line: "") != nil }
}
