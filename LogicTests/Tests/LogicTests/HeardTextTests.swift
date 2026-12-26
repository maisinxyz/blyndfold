import Testing
@testable import Logic

// #expect cannot call a function that changes a struct, so these hold one.
private final class Hearing {
    private var heard = HeardText()
    var text: String { heard.text }
    func hear(_ new: String, at time: Double) -> Bool { heard.hear(new, at: time) }
    func pieceMayBeOver() { heard.pieceMayBeOver() }
    func pieceIsOver() { heard.pieceIsOver() }
}
private final class Restarting {
    private var restarts = SpeechRestarts()
    func wait(afterText: Bool, lasted: Double) -> Double? { restarts.wait(afterText: afterText, lasted: lasted) }
}

struct HeardTextTests {
    /// Hears the texts one after the other. Each comes so many seconds after the one before it.
    private func heard(_ texts: [String], every seconds: Double) -> String {
        let heard = Hearing()
        for (place, text) in texts.enumerated() { _ = heard.hear(text, at: Double(place) * seconds) }
        return heard.text
    }
    private let quick = 0.2, slow = 1.0

    // MARK: One text that changes

    @Test(arguments: [0.2, 1.0]) func aTextThatGrowsIsHeardOnce(seconds: Double) {
        let heard = Hearing()
        for (place, text) in ["the", "the power", "the powerhouse", "the powerhouse of the cell"].enumerated() {
            #expect(heard.hear(text, at: Double(place) * seconds))
            #expect(heard.text == text)
        }
    }

    /// The newer text counts, also when the user spoke slowly.
    @Test(arguments: [
        ["sell", "cell", "cell wall"], ["photo sin thesis", "photosynthesis"], ["the sell wall", "the cell wall"],
        ["the powerhouse of", "the power house"], ["forty", "47"], ["40", "47"], ["one hundred and", "105"], ["19", "1945"],
        ["2", "2,000"], ["it reacts", "it react's"], ["Energy", "energy"], ["is it water", "Is it water?"],
    ], [0.2, 1.0]) func aCorrectionReplacesTheText(texts: [String], seconds: Double) {
        #expect(heard(texts, every: seconds) == texts.last)
    }

    @Test func aQuickChangeIsACorrectionAlsoWhenNothingIsTheSame() {
        #expect(heard(["knew clear", "nuclear"], every: quick) == "nuclear")
        #expect(heard(["ate", "hate it"], every: quick) == "hate it")
        #expect(heard(["it is one hundred and five", "105"], every: quick) == "105")
    }

    // MARK: Apple starts its text again

    @Test func afterAShortSilenceTheTextsAreJoined() {
        #expect(heard(["the powerhouse", "of the cell"], every: slow) == "the powerhouse of the cell")
        #expect(heard(["mitochondria", "energy"], every: slow) == "mitochondria energy")
        #expect(heard(["the powerhouse of the cell", "it", "it makes", "it makes energy"], every: slow)
            == "the powerhouse of the cell it makes energy")
        #expect(heard(["the cell", "the wall"], every: slow) == "the cell the wall")
        #expect(heard(["one", "water", "salt"], every: slow) == "one water salt")
        #expect(heard(["one hundred and", "five"], every: slow) == "one hundred and five")
    }

    @Test func aTextThatIsSuddenlyMuchShorterStartedAgainAlsoWithoutSilence() {
        #expect(heard(["the powerhouse of the cell", "it"], every: quick) == "the powerhouse of the cell it")
        #expect(heard(["the powerhouse of the cell", "the", "the membrane"], every: quick) == "the powerhouse of the cell the membrane")
    }

    @Test func whenApplePutsAnEndBehindATextTheNextOneIsNew() {
        let heard = Hearing()
        _ = heard.hear("mitochondria", at: 0)
        heard.pieceMayBeOver()
        #expect(heard.hear("energy", at: 0.1))
        #expect(heard.text == "mitochondria energy")
        #expect(heard.hear("energies", at: 0.2))  // the end counts for one text only
        #expect(heard.text == "mitochondria energies")
    }

    @Test func anEndThatWasNoneChangesNothing() {
        let heard = Hearing()
        _ = heard.hear("the cell", at: 0)
        heard.pieceMayBeOver()
        #expect(!heard.hear("the cell", at: 0.1))
        #expect(heard.hear("the cell wall", at: 0.2))
        #expect(heard.text == "the cell wall")
    }

    /// Speech to text was started anew, so nothing it says can belong to the text before.
    @Test func afterACertainEndEvenTheSameWordIsNew() {
        let heard = Hearing()
        heard.pieceIsOver()
        #expect(heard.text == "")
        _ = heard.hear("cell", at: 0)
        heard.pieceIsOver()
        heard.pieceIsOver()
        #expect(heard.text == "cell")
        #expect(heard.hear("cell", at: 0.1))
        #expect(heard.hear("cell wall", at: 0.2))
        #expect(heard.text == "cell cell wall")
    }

    // MARK: No news

    @Test func theSameTextAgainIsNoChange() {
        let heard = Hearing()
        #expect(heard.hear("energy", at: 0))
        #expect(!heard.hear("energy", at: 0.1))
        #expect(!heard.hear(" energy\n", at: 5))
        #expect(heard.text == "energy")
    }

    /// The same text again and again is still silence.
    @Test func aRepeatedTextDoesNotHideTheSilence() {
        #expect(heard(["water", "water", "water", "water", "salt"], every: quick) == "water salt")
    }

    @Test(arguments: ["", " ", "\n \t", "...", " . "]) func aBlankTextIsNeverHeard(blank: String) {
        let heard = Hearing()
        #expect(!heard.hear(blank, at: 0))
        #expect(heard.text == "")
        _ = heard.hear("energy", at: 1)
        #expect(!heard.hear(blank, at: 3))
        #expect(heard.text == "energy")
        heard.pieceIsOver()
        #expect(!heard.hear(blank, at: 4))
        #expect(heard.text == "energy")
    }

    @Test func aNewListenStartsEmpty() {
        #expect(HeardText().text == "")
    }
}

struct SpeechRestartsTests {
    private let settings = ListeningSettings()

    @Test func threeQuickFailuresInARowAreEnough() {
        let restarts = Restarting()
        #expect(restarts.wait(afterText: false, lasted: 0) == settings.retryWait)
        #expect(restarts.wait(afterText: false, lasted: 0.9) == settings.retryWait)
        #expect(restarts.wait(afterText: false, lasted: 0) == nil)
    }

    @Test func givingUpInSilenceIsNoFailure() {
        let restarts = Restarting()
        for _ in 0..<20 { #expect(restarts.wait(afterText: false, lasted: 1) == 0) }
    }

    @Test(arguments: [(true, 0.1), (false, 4)]) func aRunThatWorkedForgetsTheFailures(afterText: Bool, lasted: Double) {
        let restarts = Restarting()
        for _ in 0..<5 {
            #expect(restarts.wait(afterText: false, lasted: 0) == settings.retryWait)
            #expect(restarts.wait(afterText: false, lasted: 0) == settings.retryWait)
            #expect(restarts.wait(afterText: afterText, lasted: lasted) == 0)
        }
    }
}
