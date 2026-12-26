import Foundation

/// Every tunable number of the microphone and speech to text ([P]). Guesses, until they are tried on the iPhone.
struct ListeningSettings {
    // Joining texts
    var restartPause = 0.5        // seconds without a change. A text with other words after that is a new piece, before it a correction
    var differentLetters = 0.25   // of the shorter text. Up to here two texts have the same start: "sell" and "cell wall", not "the cell" and "the wall"
    var smallestPart = 0.5        // of the letters. A text that suddenly has less than this did not shrink, it started again
    // Speech to text that ends by itself
    var quickFailure = 1.0        // seconds. Ending sooner without a word is a failure, later it only gave up in silence
    var mostFailures = 3          // quick ones in a row, then listening does not work
    var retryWait = 0.2           // seconds after a quick failure
    // The microphone
    var ownChange = 1.0           // seconds after opening it. Until then a new sound route is our own doing, not iOS taking it away
    var bufferSize: UInt32 = 1024 // samples in one piece of sound. iOS may take another size
}

/// Everything heard since the microphone opened. Apple sends its whole text again with every new word, and corrects old words.
/// But after a short silence it can start with an empty text, and what was said before would be lost. So the pieces are joined here.
/// In doubt a piece is kept: a word too much hardly ever makes an answer wrong, a lost one does.
struct HeardText {
    private let settings = ListeningSettings()
    private var before = ""  // the pieces that are over
    private var piece = ""   // the one that still changes
    private var lastChange = -Double.infinity
    private var mayBeOver = false

    var text: String { before.isEmpty || piece.isEmpty ? before + piece : before + " " + piece }

    /// True if `text` is another one now. A new text without a letter or number never counts.
    mutating func hear(_ new: String, at time: Double) -> Bool {
        let new = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard new != piece, new.contains(where: { $0.isLetter || $0.isNumber }) else { return false }
        if startsAgain(with: new, at: time) { pieceIsOver() }
        piece = new
        lastChange = time
        mayBeOver = false
        return true
    }

    /// Apple marks the end of a sentence, but can still go on with the same text.
    mutating func pieceMayBeOver() { mayBeOver = true }

    /// Speech to text ended. What comes next is always new.
    mutating func pieceIsOver() {
        before = text
        piece = ""
    }

    private func startsAgain(with new: String, at time: Double) -> Bool {
        let old = letters(piece), next = letters(new)
        if old.isEmpty || isLongerNumber(new) { return false }
        let isMuchShorter = Double(next.count) < Double(old.count) * settings.smallestPart
        if !isMuchShorter, haveSameStart(old, next) { return false }
        if mayBeOver || time - lastChange >= settings.restartPause { return true }
        return isMuchShorter && !next.contains(where: \.isNumber)  // "one hundred and five" shrinks to "105"
    }

    /// "Forty" becomes "47" and "one hundred and" becomes "105". They share no letters, but it is one number that grows.
    private func isLongerNumber(_ new: String) -> Bool {
        guard let old = number(piece), let next = number(new) else { return false }
        return next.count >= old.count
    }

    /// In digits. nil if the text is more than one number, or none.
    private func number(_ text: String) -> String? {
        var words = text.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        if words.last == "and" { words.removeLast() }
        guard let number = SpokenNumber(startOf: words[...]), number.count == words.count else { return nil }
        return number.text
    }

    private func letters(_ text: String) -> [Character] { text.lowercased().filter { $0.isLetter || $0.isNumber } }

    /// If the shorter one is nearly the same as the beginning of the longer one.
    private func haveSameStart(_ one: [Character], _ other: [Character]) -> Bool {
        let (short, long) = one.count < other.count ? (one, other) : (other, one)
        var row = Array(0...long.count)  // how many letters differ between `short` so far and every start of `long`
        for letter in short {
            var diagonal = row[0]
            row[0] += 1
            for column in long.indices {
                let changed = diagonal + (letter == long[column] ? 0 : 1)
                diagonal = row[column + 1]
                row[column + 1] = min(changed, diagonal + 1, row[column] + 1)
            }
        }
        return Double(row.min() ?? 0) <= Double(short.count) * settings.differentLetters
    }
}

/// Speech to text often ends by itself, such as in silence, and is started again. But not forever when it does not work at all.
struct SpeechRestarts {
    private let settings = ListeningSettings()
    private var failures = 0  // quick ones in a row

    /// Seconds to wait before starting again, or nil to give up. `lasted`: how long this run was.
    mutating func wait(afterText: Bool, lasted: Double) -> Double? {
        guard !afterText, lasted < settings.quickFailure else {
            failures = 0
            return 0
        }
        failures += 1
        return failures < settings.mostFailures ? settings.retryWait : nil
    }
}
