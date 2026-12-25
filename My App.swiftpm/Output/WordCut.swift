/// Finds the word in the sound of "The answer is: Iron." In doubt there is no cut, because half a word is worse than none.
enum WordCut {
    /// Quiet with speech on both sides. In samples.
    struct Pause {
        let start: Int, lasts: Int
        let after: Int  // since the first speech
    }

    /// The sound from the middle of the quiet before the word, so a soft first sound that counts as quiet stays. Nil if no cut is safe.
    static func word(in samples: [Float], isOneWord: Bool, _ settings: PhononSettings) -> [Float]? {
        let leadIn = count(settings.leadInLasts.lowerBound, settings)...count(settings.leadInLasts.upperBound, settings)
        let pauses = pauses(in: samples, atLeast: settings.cutQuiet, settings).filter { leadIn ~= $0.after }
        // One word: the last pause, because one before it is in the lead-in. More words: a second pause can be between them.
        guard let pause = pauses.last, isOneWord || pauses.count == 1 else { return nil }
        // What follows must be a word, not a breath.
        let before = samples[..<pause.start], word = samples[(pause.start + pause.lasts)...]
        guard let last = word.lastIndex(where: { abs($0) > settings.cutBelow }),
              last + 1 - word.startIndex >= count(settings.shortestWord, settings),
              loudest(word) >= loudest(before) * settings.softestWord else { return nil }
        return Array(samples[(pause.start + pause.lasts / 2)...])
    }

    static func pauses(in samples: [Float], atLeast seconds: Double, _ settings: PhononSettings) -> [Pause] {
        let shortest = count(seconds, settings)
        var pauses: [Pause] = []
        var first: Int?, end = 0  // of the speech so far
        for (index, sample) in samples.enumerated() where abs(sample) > settings.cutBelow {
            if let first, index - end >= shortest { pauses.append(Pause(start: end, lasts: index - end, after: end - first)) }
            first = first ?? index
            end = index + 1
        }
        return pauses
    }

    private static func loudest(_ samples: ArraySlice<Float>) -> Float { samples.reduce(0) { max($0, abs($1)) } }

    private static func count(_ seconds: Double, _ settings: PhononSettings) -> Int { Int((seconds * settings.sampleRate).rounded()) }
}
