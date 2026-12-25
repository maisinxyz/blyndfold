import Testing
@testable import Logic

struct WordCutTests {
    private let settings = PhononSettings()
    private func count(_ seconds: Double) -> Int { Int((seconds * settings.sampleRate).rounded()) }
    private func quiet(_ seconds: Double) -> [Float] { [Float](repeating: settings.cutBelow / 2, count: count(seconds)) }
    private func speech(_ seconds: Double) -> [Float] { (0..<count(seconds)).map { $0.isMultiple(of: 2) ? 0.1 : -0.1 } }
    private func cut(_ samples: [Float], isOneWord: Bool = true) -> [Float]? {
        WordCut.word(in: samples, isOneWord: isOneWord, settings)
    }

    @Test(arguments: [true, false]) func theWordStaysWithHalfOfTheQuietBeforeItAndAllAfterIt(isOneWord: Bool) {
        let word = speech(0.4) + quiet(0.3)
        #expect(cut(quiet(0.5) + speech(0.6) + quiet(0.3) + word, isOneWord: isOneWord) == quiet(0.15) + word)
    }

    @Test func withoutQuietThatIsLongEnoughNothingIsCut() {
        #expect(cut(speech(1.2)) == nil)
        #expect(cut(speech(0.6) + quiet(0.19) + speech(0.4)) == nil)
        #expect(cut(speech(0.6) + quiet(0.2) + speech(0.4)) != nil)
        #expect(cut(speech(0.6) + quiet(1)) == nil)  // no speech after it
    }

    /// "The answer | is | iron": the last one is right. "The answer is | cell | wall": nobody knows which one.
    @Test func ofTwoQuietPartsTheLastOneCountsButOnlyForOneWord() {
        let sound = speech(0.55) + quiet(0.2) + speech(0.1) + quiet(0.2) + speech(0.4)
        #expect(cut(sound) == quiet(0.1) + speech(0.4))
        #expect(cut(sound, isOneWord: false) == nil)
    }

    @Test func thePauseInCellWallComesTooLateToBeTaken() {
        let words = speech(0.35) + quiet(0.2) + speech(0.3)
        #expect(cut(speech(0.6) + quiet(0.2) + words, isOneWord: false) == quiet(0.1) + words)
        #expect(cut(speech(0.6) + words, isOneWord: false) == nil)  // no pause before "cell"
    }

    @Test func aWordWithAPauseInItAndNoneBeforeItIsNotCut() {
        #expect(cut(speech(0.6 + 0.35) + quiet(0.2) + speech(0.3)) == nil)
    }

    @Test func aSoftFirstSoundStays() {
        let soft = [Float](repeating: settings.cutBelow * 0.9, count: count(0.08))
        #expect(cut(speech(0.6) + quiet(0.2) + soft + speech(0.4))?.suffix(count(0.48)) == (soft + speech(0.4))[...])
    }

    @Test func tooLittleAfterItIsNoWord() {
        #expect(cut(speech(0.6) + quiet(0.3) + speech(0.19)) == nil)
        #expect(cut(speech(0.6) + quiet(0.3) + speech(0.2)) != nil)
        // Also when a pause before it would do: it is not known what that is.
        #expect(cut(speech(0.55) + quiet(0.2) + speech(0.1) + quiet(0.2) + speech(0.05)) == nil)
    }

    /// "The answer is Fat" without a pause before "Fat", and a breath at the end.
    @Test(arguments: [(0.12, 1), (0.4, 0.9)]) func aBreathAfterTheWordIsNotTheWord(seconds: Double, share: Float) {
        let sound = speech(0.85) + quiet(0.25)
        #expect(cut(sound + breath(seconds, share: share)) == nil)
        #expect(cut(sound + breath(0.4, share: 1.1)) != nil)  // a word that is said softly
    }
    private func breath(_ seconds: Double, share: Float) -> [Float] {
        speech(seconds).map { $0 * settings.softestWord * share }
    }

    /// "The answer | is Iron": the pause comes too soon, and the one after "is" is short.
    @Test func aPauseInTheLeadInIsNotTaken() {
        #expect(cut(speech(0.42) + quiet(0.25) + speech(0.15) + quiet(0.15) + speech(0.4)) == nil)
    }

    @Test func thePageHearsWhereTheQuietPartsWere() {
        let sound = quiet(0.5) + speech(0.42) + quiet(0.25) + speech(0.15) + quiet(0.04) + speech(0.1) + quiet(0.05) + speech(0.4) + quiet(0.3)
        #expect(WordCut.pauses(in: sound, atLeast: settings.shownQuiet, settings).map { [$0.after, $0.lasts] }
            == [[count(0.42), count(0.25)], [count(0.96), count(0.05)]])
        #expect(WordCut.pauses(in: quiet(1), atLeast: settings.shownQuiet, settings).isEmpty)
    }

    @Test func quietOnlyHasNoWord() {
        #expect(cut(quiet(2)) == nil)
        #expect(cut([]) == nil)
    }

    /// Counted from the first speech, so the quiet before it does not matter.
    @Test(arguments: [(0.49, false), (0.51, true), (0.89, true), (0.91, false)])
    func theLeadInMustLastABelievableTime(seconds: Double, isCut: Bool) {
        #expect((cut(quiet(0.5) + speech(seconds) + quiet(0.3) + speech(0.4)) != nil) == isCut)
    }
}
