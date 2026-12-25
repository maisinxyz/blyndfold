import Testing
@testable import Logic

struct QuietEdgesTests {
    private let settings = PhononSettings()
    private var kept: Int { Int(settings.keptQuiet * settings.sampleRate) }
    private func quiet(_ count: Int) -> [Float] { [Float](repeating: settings.quietBelow / 2, count: count) }
    private func speech(_ count: Int) -> [Float] { (0..<count).map { $0.isMultiple(of: 2) ? 0.1 : -0.1 } }

    /// All that comes out when the sound goes in in pieces of this size.
    private func cut(_ samples: [Float], by size: Int = 1920) -> (all: [Float], before: Int, after: Int) {
        var edges = QuietEdges(settings), all: [Float] = []
        for start in stride(from: 0, to: samples.count, by: size) {
            all += edges.cut(Array(samples[start..<min(start + size, samples.count)]))
        }
        return (all + edges.after, edges.before, edges.after.count)
    }

    @Test(arguments: [1, 7, 1920, 100_000]) func onlyTheEdgesAreCutWhateverTheSizeOfThePieces(size: Int) {
        let inside = speech(500) + quiet(9000) + speech(500)  // a pause between two words stays
        let result = cut(quiet(5000) + inside + quiet(5000), by: size)
        #expect(result.all == quiet(kept) + inside + quiet(kept))
        #expect(result.before == kept && result.after == kept)
    }

    @Test func quietThatIsShortAlreadyStaysAsItIs() {
        let samples = quiet(10) + speech(500) + quiet(20)
        let result = cut(samples)
        #expect(result.all == samples)
        #expect(result.before == 10 && result.after == 20)
        #expect(cut(speech(500)).all == speech(500))
    }

    @Test func aSoftSoundAtTheEdgeStays() {
        let soft = [Float](repeating: settings.quietBelow * 1.5, count: 3000)
        let word = soft + speech(500) + soft
        #expect(cut(quiet(5000) + word + quiet(5000)).all == quiet(kept) + word + quiet(kept))
    }

    @Test func onlyQuietIsNoSound() {
        #expect(cut(quiet(5000)).all == [])
        #expect(cut([]).all == [])
    }
}
