/// Cuts the quiet before and after the words of the Phonon voice down to a fixed bit, piece by piece while it is made.
/// Quiet between the words stays: it is held back until more speech follows.
struct QuietEdges {
    private let quietBelow: Float, most: Int  // samples of quiet that stay at each end
    private var held: [Float] = []  // quiet since the last speech
    private var hasBegun = false
    private(set) var before = 0  // samples of quiet that stayed before the first speech

    init(_ settings: PhononSettings) {
        quietBelow = settings.quietBelow
        most = Int(settings.keptQuiet * settings.sampleRate)
    }

    /// What can be played now. Empty as long as nobody speaks.
    mutating func cut(_ piece: [Float]) -> [Float] {
        guard let first = piece.firstIndex(where: isSpeech), let last = piece.lastIndex(where: isSpeech) else {
            held += piece
            if !hasBegun { held = held.suffix(most) }
            return []
        }
        var sound = held + piece[...last]
        if !hasBegun {
            hasBegun = true
            before = min(most, held.count + first)
            sound.removeFirst(held.count + first - before)
        }
        held = Array(piece[(last + 1)...])
        return sound
    }

    /// The quiet that stays after the last speech, when all is made. Empty if nobody spoke.
    var after: [Float] { hasBegun ? Array(held.prefix(most)) : [] }

    private func isSpeech(_ sample: Float) -> Bool { abs(sample) > quietBelow }
}
