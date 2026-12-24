/// Text copied from a page or an email has a line break wherever the page was full, in the middle of sentences.
/// This puts those lines together again, and leaves lists alone.
struct WrappedLines {
    let reader: SentenceReader
    let settings: QuestionMakerSettings

    func joined(_ lines: [NoteLine]) -> [NoteLine] {
        var joined: [NoteLine] = [], block: [NoteLine] = []
        for line in lines {
            if line.startsBlock || line.isBulleted || !line.cells.isEmpty {
                joined += unwrapped(block)
                block = []
            }
            block.append(line)
        }
        return joined + unwrapped(block)
    }

    /// Lines that stand right below each other.
    private func unwrapped(_ block: [NoteLine]) -> [NoteLine] {
        let width = block.map(\.text.count).max() ?? 0
        guard block.count > 1, width >= settings.wrappedLetters else { return block }
        // The page was full if the first word of the next line did not fit any more.
        let isFull = zip(block, block.dropFirst()).map { line, next in
            line.cells.isEmpty && line.text.count + 1 + next.text.prefix { !$0.isWhitespace }.count > Int(Double(width) * settings.fullLine)
        }
        // Some lines of a list look full too. On a page at least half do, and most of those stop inside a sentence.
        let full = isFull.filter { $0 }.count
        let goingOn = zip(isFull, zip(block, block.dropFirst())).filter { $0 && breaksASentence($1.0, $1.1) }.count
        guard full * 2 >= isFull.count, goingOn * 2 > full else { return block }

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

    /// No end mark, a small letter behind it, and not two facts below each other.
    private func breaksASentence(_ line: NoteLine, _ next: NoteLine) -> Bool {
        line.text.last.map(".!?:。".contains) == false && next.text.first?.isLowercase == true
            && !(isOneFact(line) && isOneFact(next))
    }

    private func isOneFact(_ line: NoteLine) -> Bool { !line.text.contains(". ") && reader.fact(in: line.text, line: "") != nil }
}
