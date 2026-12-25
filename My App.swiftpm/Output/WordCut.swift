/// Finds the word in the sound of "The answer is: Iron." In doubt there is no cut, because half a word is worse than none.
enum WordCut {
    /// The sound from the middle of the quiet before the word, so a soft first sound that counts as quiet stays. Nil if no cut is safe.
    static func word(in samples: [Float], isOneWord: Bool, _ settings: PhononSettings) -> [Float]? {
        let count = { (seconds: Double) in Int((seconds * settings.sampleRate).rounded()) }
        let shortest = count(settings.cutQuiet), leadIn = count(settings.leadInLasts.lowerBound)...count(settings.leadInLasts.upperBound)
        var first: Int?, last = 0  // speech
        var pauses: [Range<Int>] = []  // quiet that comes when the lead-in can be over
        for (index, sample) in samples.enumerated() where abs(sample) > settings.cutBelow {
            let start = first ?? index
            if first != nil, index - last - 1 >= shortest, leadIn ~= last + 1 - start { pauses.append(last + 1..<index) }
            first = start
            last = index
        }
        // One word: the last pause, because one before it is in the lead-in. More words: a second pause can be between them.
        guard let pause = pauses.last, isOneWord || pauses.count == 1,
              last + 1 - pause.upperBound >= count(settings.shortestWord) else { return nil }
        return Array(samples[(pause.lowerBound + pause.count / 2)...])
    }
}
