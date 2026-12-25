import Testing
@testable import Logic

/// The ways to say a text of a few words. Only the voice: the sound they make is judged by ear.
@MainActor
struct ShortWayTests {
    private struct Broken: Error {}
    private final class Heard { var reports: [String] = [], noCuts = 0, marks = 0 }
    private let maker = FakeMaker(), player = FakePlayer(), clock = FakeClock(), heard = Heard()
    private let voice: PhononVoice
    private nonisolated static let sentences = [ShortWay.sentence, .calmSentence]

    init() {
        voice = PhononVoice(maker: maker, player: player, clock: clock)
        voice.onAlone = { [heard] in if $0 == nil { heard.marks += 1 } else { heard.noCuts += 1 } }
    }

    private func speak(_ text: String) async {
        voice.speak(text, in: .both) { [heard] in heard.reports.append("\(text) \($0 ? "stopped" : "finished")") }
        await settle()
    }
    private func make(_ sound: [Float]) async {
        maker.making?.yield(sound)
        maker.making?.finish()
        await settle()
    }
    private func hear() async {
        player.hear()
        await settle()
    }
    private func sound(_ seconds: Double, _ height: Float = 0.02) -> [Float] {
        [Float](repeating: height, count: Int(seconds * PhononSettings().sampleRate))
    }
    /// The lead-in, a pause, and a word of this many seconds.
    private func sentence(_ word: Double) -> [Float] { sound(0.6) + sound(0.3, 0) + sound(word) }
    /// The samples of the word that is played, without the quiet that is kept before it.
    private var played: Int? {
        player.added.count == 3 ? player.added[1].count { $0 != 0 } : nil
    }

    // MARK: What the maker is asked

    @Test func untilVinceHasChosenEveryTextIsSaidAsBefore() async {
        #expect(voice.shortWay == .today)
        await speak("Iron")
        #expect(maker.texts == ["Iron"] && maker.temperatures == [nil])
    }

    @Test(arguments: [
        (ShortWay.today, "Iron", nil), (.calm, "Iron", PhononSettings().calm), (.calmest, "Iron", 0),
        (.sentence, "The answer is: Iron.", nil), (.calmSentence, "The answer is: Iron.", PhononSettings().calm),
    ] as [(ShortWay, String, Float?)])
    func everyWayAsksForItsOwnTextAndTemperature(way: ShortWay, text: String, temperature: Float?) async {
        voice.shortWay = way
        await speak("Iron")
        #expect(maker.texts == [text] && maker.temperatures == [temperature])
    }

    @Test(arguments: ShortWay.allCases, [
        "one two three four", "Photosynthesis electromagnetism", "Which part of a cell releases most of the energy from food?",
    ])
    func longerTextsAreSaidAsBefore(way: ShortWay, text: String) async {
        voice.shortWay = way
        await speak(text)
        #expect(maker.texts == [text] && maker.temperatures == [nil])
    }

    @Test(arguments: [
        ("DNA", "The answer is: dee en ay."), ("Iron?", "The answer is: Iron?"), ("Iron.", "The answer is: Iron."),
        ("Cell wall ", "The answer is: Cell wall."), ("a virus,", "The answer is: a virus."),
    ])
    func theWordIsSpelledAndTheSentenceHasOneEnd(text: String, sentence: String) async {
        voice.shortWay = .sentence
        await speak(text)
        #expect(maker.texts == [sentence])
    }

    /// The pause after the mark could be taken for the one before the text, and then "Left" is lost.
    @Test(arguments: [
        ("Left: Iron", "Left: Iron"), ("Paris, France", "Paris, France"), ("Mt. Everest", "Mt. Everest"), ("Iron (metal)", "Iron (metal)"),
        ("cell - wall", "cell - wall"), ("DNA, RNA", "dee en ay, ar en ay"),
    ], sentences)
    func aTextWithAMarkBetweenItsWordsIsSaidAlone(text: (written: String, said: String), way: ShortWay) async {
        voice.shortWay = way
        await speak(text.written)
        #expect(maker.texts == [text.said] && maker.temperatures == [way.temperature(PhononSettings())])
        await make(sound(0.4) + sound(0.3, 0) + sound(0.4))
        await hear()
        #expect(heard.reports == ["\(text.written) finished"] && heard.marks == 1 && heard.noCuts == 0)
    }

    @Test(arguments: ["X-ray", "Newton's law", "(Iron)", "Cell wall,", "\"Iron\""]) func otherMarksDoNotMatter(text: String) async {
        voice.shortWay = .sentence
        await speak(text)
        #expect(maker.texts.first?.hasPrefix("The answer is: ") == true && heard.marks == 0)
    }

    // MARK: Only the word is heard

    @Test(arguments: sentences) func onlyTheWordIsHeardAndOnlyWhenAllIsMade(way: ShortWay) async {
        voice.shortWay = way
        await speak("Iron")
        for piece in [sound(0.6), sound(0.3, 0), sound(0.4)] { maker.making?.yield(piece) }
        await settle()
        #expect(player.added.isEmpty)
        maker.making?.finish()
        await settle()
        #expect(played == sound(0.4).count)
        await hear()
        #expect(heard.reports == ["Iron finished"] && heard.noCuts == 0 && maker.texts.count == 1)
    }

    /// Two pauses: fine for "Iron", but "Cell wall" and what is said as more than one word could lose a word.
    @Test(arguments: [("Iron", true), ("Cell wall", false), ("DNA", false), ("1945", false), ("TT", false), ("DNA-test", false)])
    func moreThanOneSpokenWordNeedsOnePauseOnly(text: String, isCut: Bool) async {
        voice.shortWay = .sentence
        await speak(text)
        await make(sound(0.55) + sound(0.2, 0) + sound(0.1) + sound(0.2, 0) + sound(0.4))
        #expect(maker.texts.count == (isCut ? 1 : 2) && heard.noCuts == (isCut ? 0 : 1))
    }

    @Test(arguments: sentences) func withoutASafeCutTheTextIsMadeAsWritten(way: ShortWay) async throws {
        voice.shortWay = way
        await speak("DNA")
        await make(sound(1))
        #expect(maker.texts.last == "dee en ay" && maker.texts.count == 2)
        #expect(maker.temperatures[0] == maker.temperatures[1])
        #expect(heard.noCuts == 1 && player.added.isEmpty)
        await make(sound(0.4))
        #expect(played == sound(0.4).count)
        await hear()
        #expect(heard.reports == ["DNA finished"])
    }

    // MARK: Prepared, stopped, failed

    @Test(arguments: [true, false]) func aPreparedWordIsMadeAheadOnce(isAllMade: Bool) async {
        voice.shortWay = .sentence
        await speak("A long text that is said as before.")
        voice.prepare("Iron", pause: 0.5)
        await make(sound(1))
        #expect(maker.texts.last == "The answer is: Iron.")
        if isAllMade { await make(sentence(0.4)) }
        await hear()
        player.added = []
        await speak("Iron")
        if !isAllMade { await make(sentence(0.4)) }
        #expect(played == sound(0.4).count)
        #expect(maker.texts.count == 2 && maker.dropped == [])
    }

    enum Loss: CaseIterable { case stop, otherText, cutOff, hangs }

    @Test(arguments: Loss.allCases, [true, false])
    func stoppedOrReplacedNothingMoreIsMadeOrHeard(loss: Loss, isSecondMaking: Bool) async {
        voice.shortWay = .sentence
        await speak("Iron")
        if isSecondMaking { await make(sound(1)) } else { maker.making?.yield(sentence(0.4)) }
        await settle()
        let texts = maker.texts, last = maker.making
        switch loss {
        case .stop: voice.stop()
        case .otherText: await speak("A long text that is said as before.")
        case .cutOff: player.onLost(true)
        case .hangs: clock.advance(PhononSettings().longestWait)
        }
        last?.finish()
        await settle()
        #expect(maker.dropped == texts.suffix(1))
        #expect(maker.texts.count == texts.count + (loss == .otherText ? 1 : 0))
        #expect(player.added.isEmpty)
        #expect(heard.reports == ["Iron stopped"] && heard.noCuts == (isSecondMaking ? 1 : 0))
    }

    @Test func aPreparedWordThatIsNotWantedIsNotMadeAgain() async {
        voice.shortWay = .sentence
        await speak("A long text that is said as before.")
        voice.prepare("Iron", pause: 0.5)
        await make(sound(1))
        voice.stop()
        await settle()
        #expect(maker.texts.count == 2 && maker.dropped == ["The answer is: Iron."] && heard.noCuts == 0)
    }

    @Test(arguments: [true, false]) func aFailureOfTheMakerGoesThrough(isSecondMaking: Bool) async {
        voice.shortWay = .sentence
        await speak("Iron")
        if isSecondMaking { await make(sound(1)) }
        maker.making?.yield(sentence(0.4))
        maker.making?.finish(throwing: Broken())
        await settle()
        #expect(voice.couldNotRead && player.added.isEmpty)
        #expect(heard.reports == ["Iron stopped"] && maker.texts.count == (isSecondMaking ? 2 : 1))
    }

    @Test func withoutAModelTheVoiceCannotReadIt() async {
        voice.shortWay = .sentence
        maker.isLoaded = false
        await speak("Iron")
        #expect(voice.couldNotRead && heard.reports == ["Iron finished"])
    }

    @Test func anotherWayMakesThePreparedTextAgain() async {
        await speak("A long text that is said as before.")
        voice.prepare("Iron", pause: 0.5)
        await make(sound(1))
        await hear()
        voice.shortWay = .today  // the same one
        await settle()
        #expect(maker.dropped == [])
        voice.shortWay = .calm
        await settle()
        #expect(maker.dropped == ["Iron"])
        await speak("Iron")
        #expect(maker.texts.suffix(2) == ["Iron", "Iron"] && maker.temperatures.last == PhononSettings().calm)
    }
}
