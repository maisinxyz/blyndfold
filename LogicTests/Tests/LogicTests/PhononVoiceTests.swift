import Testing
@testable import Logic

/// What `Speaking` promises, kept by the voice whose sound is made while it plays.
@MainActor
struct PhononVoiceTests {
    /// Too long to be collected first, so its pieces are played as they come.
    private nonisolated static let long = "Which part of a cell releases most of the energy from food?"
    private struct Broken: Error {}

    private final class Heard { var reports: [String] = [] }
    private let maker = FakeMaker(), player = FakePlayer(), clock = FakeClock(), heard = Heard()
    private let voice: PhononVoice

    init() { voice = PhononVoice(maker: maker, player: player, clock: clock) }

    private func speak(_ text: String, in ear: Ear = .both) {
        voice.speak(text, in: ear) { [heard] in heard.reports.append("\(text) \($0 ? "stopped" : "finished")") }
    }

    private func sound(_ seconds: Double) -> [Float] {
        [Float](repeating: 0.02, count: Int(seconds * PhononSettings().sampleRate))
    }

    @Test func finishesOnceAndOnlyWhenTheLastPieceWasHeard() async {
        speak(Self.long)
        await settle()
        maker.making?.yield([1])
        maker.making?.yield([2])
        await settle()
        player.hear()
        await settle()
        #expect(player.added.suffix(2) == [[1], [2]])
        #expect(heard.reports == [])  // everything so far was heard, but more can come
        maker.making?.finish()
        await settle()
        #expect(heard.reports == [])
        player.hear()
        #expect(heard.reports == [])
        await settle()
        voice.stop()
        await settle()
        #expect(heard.reports == ["\(Self.long) finished"])
    }

    @Test func stopReportsOnceAndNeverBeforeItReturns() async {
        speak(Self.long)
        await settle()
        maker.making?.yield([1])
        await settle()
        var isStillMaking = true
        maker.making?.onTermination = { _ in Task { @MainActor in isStillMaking = false } }
        voice.stop()
        voice.stop()
        #expect(heard.reports == [])
        #expect(player.stops == 1)
        await settle()
        #expect(heard.reports == ["\(Self.long) stopped"])
        #expect(!isStillMaking)
        let count = player.added.count
        maker.making?.yield([2])
        await settle()
        #expect(player.added.count == count)
    }

    @Test func stoppedBeforeItBeganItNeverPlays() async {
        speak("A")
        voice.stop()
        #expect(heard.reports == [])
        await settle()
        #expect(heard.reports == ["A stopped"])
        #expect(maker.texts == [])
        #expect(player.starts.isEmpty)
    }

    @Test func aNewTextStopsTheOneBefore() async {
        speak("A")
        await settle()
        maker.making?.yield([1])
        await settle()
        speak("B")
        await settle()
        #expect(heard.reports == ["A stopped"])
        maker.making?.yield([2])
        maker.making?.finish()
        await settle()
        player.hear()
        await settle()
        #expect(heard.reports == ["A stopped", "B finished"])
    }

    @Test func withoutAModelItGoesOnAsIfItWasRead() async {
        maker.isLoaded = false
        speak("A")
        #expect(heard.reports == [])
        await settle()
        #expect(heard.reports == ["A finished"])
        #expect(voice.couldNotRead)
        #expect(player.starts.isEmpty)
    }

    @Test func aBlankTextCountsAsRead() async {
        speak(" \n")
        await settle()
        #expect(heard.reports == [" \n finished"])
        #expect(maker.texts == [])
    }

    @Test func countsAsCutOffWhenIOSGivesNoSound() async {
        player.canStart = false
        speak("A")
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test func countsAsCutOffWhenTheModelFailsHalfway() async {
        speak("A")
        await settle()
        maker.making?.yield([1])
        maker.making?.finish(throwing: Broken())
        await settle()
        #expect(heard.reports == ["A stopped"])
        #expect(player.stops == 1)
    }

    @Test func countsAsCutOffWhenIOSTakesTheSoundAway() async {
        speak("A")
        await settle()
        player.onLost(true)
        player.onLost(true)
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test func speedAndEarReachThePlayer() async {
        for speed in [VoiceSpeed.slow, .normal, .fast] {
            voice.speed = speed
            speak("A", in: .left)
            await settle()
        }
        let settings = PhononSettings()
        #expect(player.starts.map(\.rate) == [settings.slow, 1, settings.fast])
        #expect(player.starts.allSatisfy { $0.ear == .left })
    }

    @Test func theFirstSoundIsReportedOncePerText() async {
        var seconds: [Double] = []
        voice.onFirstSound = { seconds.append($0) }
        speak(Self.long)
        await settle()
        maker.making?.yield([1])
        await settle()
        player.hear()
        maker.making?.yield([2])
        await settle()
        player.hear()
        #expect(seconds.count == 1)
        speak(Self.long + " B")
        await settle()
        maker.making?.yield([1])
        await settle()
        voice.stop()  // before it was heard
        #expect(seconds.count == 1)
    }

    @Test func aShortTextIsPlayedAtOnceWhenAllOfItIsMadeAndAsLoudAsAQuestion() async throws {
        speak("a plant,")
        await settle()
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        await settle()
        #expect(player.added.isEmpty)
        maker.making?.finish()
        await settle()
        #expect(player.added.map(\.count) == [240, 1920, 240])
        #expect(abs(try #require(player.added[1].first) - PhononSettings().level) < 0.001)
        player.hear()
        await settle()
        #expect(heard.reports == ["a plant, finished"])
    }

    @Test func stoppedWhileAShortTextIsMadeItEndsOnceAndNeverPlays() async {
        speak("a plant,")
        await settle()
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        await settle()
        voice.stop()
        maker.making?.finish()
        await settle()
        voice.stop()
        await settle()
        #expect(heard.reports == ["a plant, stopped"])
        #expect(player.added.isEmpty)
    }

    /// Only the maker gets the names of the letters. `shortText` counts the letters as written, not those names.
    @Test func anAbbreviationIsSpelledForTheMakerAndStillCountsAsShort() async {
        let text = "DNA, RNA, ATP, USA, HIV"
        let said = "dee en ay, ar en ay, ay tee pee, you ess ay, aitch eye vee"
        #expect(text.count <= PhononSettings().shortText && said.count > PhononSettings().shortText)
        speak(text)
        await settle()
        #expect(maker.texts == [said])
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        await settle()
        #expect(player.added.isEmpty)
        maker.making?.finish()
        await settle()
        #expect(player.added.map(\.count) == [240, 1920, 240])
        player.hear()
        await settle()
        #expect(heard.reports == ["\(text) finished"])
    }

    @Test func applesVoiceGetsTheTextAsWritten() async {
        maker.isLoaded = false
        let log = OutputLog()
        let both = SessionVoice(apple: FakeVoice(log: log), phonon: voice)
        both.speak("DNA", in: .left) { _ in }
        await settle()
        #expect(log.lines == ["say DNA (left)"])
    }

    // MARK: A model that hangs

    @Test(arguments: [long, "a plant,"]) func givesUpWhenNoFirstSoundComes(text: String) async {
        speak(text)
        await settle()
        if text != Self.long { maker.making?.yield([1]) }  // a short text is heard only when all of it is made
        await settle()
        clock.advance(PhononSettings().longestWait - 0.1)
        await settle()
        #expect(heard.reports == [])
        clock.advance(0.1)
        await settle()
        #expect(heard.reports == ["\(text) stopped"])
        #expect(voice.couldNotRead)
        maker.making?.yield([2])
        maker.making?.finish()
        await settle()
        #expect(player.added.isEmpty)
    }

    @Test func givesUpWhenThePiecesStopHalfway() async {
        speak(Self.long)
        await settle()
        for _ in 1...3 {  // slow, but it goes on
            clock.advance(PhononSettings().longestWait - 0.1)
            maker.making?.yield([1])
            await settle()
        }
        #expect(heard.reports == [])
        clock.advance(PhononSettings().longestWait + 0.1)  // the pieces are sound too, though very short
        await settle()
        #expect(heard.reports == ["\(Self.long) stopped"])
        #expect(voice.couldNotRead)
        #expect(player.stops == 1)
        let count = player.added.count
        maker.making?.yield([2])
        await settle()
        #expect(player.added.count == count)
    }

    /// The model works ahead, so a late piece is no problem while there is still sound to hear.
    @Test func soundThatStillWaitsIsNeverCutOff() async {
        let wait = PhononSettings().longestWait
        speak(Self.long)
        await settle()
        maker.making?.yield(sound(10))
        await settle()
        clock.advance(wait + 5)
        maker.making?.yield(sound(2))  // plays after the first one
        await settle()
        clock.advance(3 + wait - 0.1)
        maker.making?.yield(sound(5))  // the sound was over, so this one plays from now
        await settle()
        clock.advance(5 + wait - 0.1)
        await settle()
        #expect(heard.reports == [])
        #expect(player.stops == 0)
        clock.advance(0.2)
        await settle()
        #expect(heard.reports == ["\(Self.long) stopped"])
        #expect(voice.couldNotRead)
    }

    @Test(arguments: [long, "a plant,"], [VoiceSpeed.slow, .normal, .fast])
    func aTextThatIsAllMadeMayPlayToItsEndAndThenItMustBeHeard(text: String, speed: VoiceSpeed) async throws {
        voice.speed = speed
        speak(text)
        await settle()
        clock.advance(2)
        maker.making?.yield(sound(30))
        maker.making?.yield(sound(30))
        maker.making?.finish()
        await settle()
        let seconds = 60 / Double(try #require(player.starts.last).rate)
        clock.advance(seconds + PhononSettings().longestWait - 0.1)
        await settle()
        #expect(heard.reports == [])
        #expect(player.stops == 0)
        clock.advance(0.2)
        await settle()
        #expect(heard.reports == ["\(text) stopped"])
        #expect(voice.couldNotRead)
        #expect(player.stops == 1)
        clock.advance(1000)
        await settle()
        #expect(heard.reports.count == 1)
    }

    @Test(arguments: [true, false]) func noTimerOfOneTextActsOnTheNext(wasHeard: Bool) async {
        speak(Self.long)
        await settle()
        maker.making?.yield(sound(10))
        maker.making?.finish()
        await settle()
        #expect(clock.running == 1)  // to give up
        if wasHeard { player.hear() } else { voice.stop() }
        await settle()
        #expect(clock.running == 1)  // to rest
        speak("B")
        #expect(clock.running == 0)
        await settle()
        maker.making?.yield(sound(100))
        maker.making?.finish()
        await settle()
        #expect(clock.running == 1)
        clock.advance(100)
        await settle()
        #expect(heard.reports.count == 1)
        #expect(player.rests == 0)
        player.hear()
        await settle()
        #expect(heard.reports.last == "B finished")
        #expect(clock.running == 1)
    }

    // MARK: The player rests

    enum End: CaseIterable { case read, stopped, stoppedBeforeItBegan, blank, notLoaded }

    @Test(arguments: End.allCases) func thePlayerRestsOnceWhenNothingWasReadForAWhile(end: End) async {
        maker.isLoaded = end != .notLoaded
        speak(end == .blank ? " " : "A")
        if end == .stoppedBeforeItBegan { voice.stop() }
        await settle()
        if end == .stopped { voice.stop() }
        if end == .read {
            maker.making?.yield([1])
            maker.making?.finish()
            await settle()
            player.hear()
        }
        #expect(heard.reports.count <= 1)
        clock.advance(PhononSettings().restAfter - 0.1)
        #expect(player.rests == 0)
        voice.stop()  // nothing is read, so this does not make it wait longer
        clock.advance(0.1)
        #expect(player.rests == 1)
        clock.advance(1000)
        #expect(player.rests == 1)
    }

    @Test func aNewTextKeepsThePlayerAwake() async {
        speak("A")
        voice.stop()
        clock.advance(PhononSettings().restAfter - 1)
        speak(Self.long)
        await settle()
        clock.advance(1)
        #expect(player.rests == 0)
        voice.stop()
        clock.advance(PhononSettings().restAfter)
        #expect(player.rests == 1)
    }

    // MARK: The next text

    /// Reads "A" and prepares a text. All of "A" is made then, so the maker makes the next one.
    private func prepare(_ next: String, pause: Double = 0.5) async {
        speak("A")
        voice.prepare(next, pause: pause)
        await settle()
        #expect(maker.texts == ["A"])
        maker.making?.yield(sound(1))
        await settle()
        #expect(maker.texts == ["A"])  // not before all of "A" is made
        maker.making?.finish()
        await settle()
        #expect(maker.texts == ["A", next])
    }
    private func hear() async {
        player.hear()
        await settle()
    }

    @Test(arguments: [long, "B"], [true, false]) func aPreparedTextIsMadeOnceAlsoWhenItIsHalfMade(next: String, isAllMade: Bool) async {
        await prepare(next)
        maker.making?.yield(sound(1))
        if isAllMade { maker.making?.finish() }
        await settle()
        let before = player.added.count
        await hear()
        #expect(heard.reports == ["A finished"])
        #expect(player.added.count == before)  // nobody hears it before speak()
        speak(next, in: .left)
        await settle()
        if !isAllMade {
            maker.making?.yield(sound(1))
            maker.making?.finish()
        }
        await settle()
        #expect(player.starts.last?.ear == .left)
        #expect(player.added.dropFirst(before + 1).dropLast().map(\.count).reduce(0, +) == sound(isAllMade ? 1 : 2).count)
        await hear()
        #expect(heard.reports == ["A finished", "\(next) finished"])
        #expect(maker.texts == ["A", next] && maker.dropped == [])
    }

    enum Loss: CaseIterable { case stop, otherText, sameText, cutOff, failed, speed, hangs }

    @Test(arguments: Loss.allCases, [true, false]) func thePreparedTextIsThrownAwayAndItsMakingEnds(loss: Loss, isBetween: Bool) async {
        await prepare("B")
        if isBetween { await hear() }
        #expect(maker.dropped == [])
        let before = player.added.count
        switch loss {
        case .stop: voice.stop()
        case .otherText: speak("C")
        case .sameText: speak("A")  // a repeat
        case .cutOff: player.onLost(true)
        case .failed: player.onLost(false)
        case .speed: voice.speed = .fast
        case .hangs: clock.advance(PhononSettings().restAfter)  // between two texts the player rests
        }
        maker.making?.yield(sound(1))
        await settle()
        #expect(maker.dropped == ["B"])
        #expect(player.added.count == before)
        guard loss != .otherText, loss != .sameText else { return }
        speak("B")
        await settle()
        maker.making?.yield(sound(1))
        maker.making?.finish()
        await settle()
        #expect(maker.texts == ["A", "B", "B"])
        #expect(player.added.dropFirst(before).first?.count == 240)  // no pause either
    }

    @Test func interruptedByThePreparedTextItIsMadeAgain() async {
        await prepare("B")
        speak("B")  // "A" was not heard to its end
        await settle()
        #expect(maker.texts == ["A", "B", "B"] && maker.dropped == ["B"])
    }

    @Test func anotherVoiceMakesItAgainAndTheOldMakingEndsFirst() async {
        await prepare("B")
        await hear()
        maker.voice = "Toby"
        speak("B")
        await settle()
        #expect(maker.texts == ["A", "B", "B"] && maker.dropped == ["B"])
    }

    @Test func aPreparedTextThatIsStoppedBeforeItBeganEnds() async {
        await prepare("B")
        await hear()
        speak("B")
        voice.stop()
        await settle()
        #expect(maker.dropped == ["B"])
        #expect(heard.reports == ["A finished", "B stopped"])
    }

    @Test func aPreparedTextThatHangsGivesUpFourSecondsAfterSpeak() async {
        await prepare("B")
        await hear()
        clock.advance(3)
        speak("B")
        await settle()
        clock.advance(PhononSettings().longestWait - 0.1)
        await settle()
        #expect(heard.reports == ["A finished"])
        clock.advance(0.1)
        await settle()
        #expect(heard.reports == ["A finished", "B stopped"])
        #expect(voice.couldNotRead && maker.dropped == ["B"])
    }

    /// "From tap to first sound" is about a tap. A text that follows waits on purpose.
    @Test func theFirstSoundIsNotReportedOfATextThatFollows() async {
        var firsts = 0, waits = 0
        voice.onFirstSound = { _ in firsts += 1 }
        voice.onWait = { _ in waits += 1 }
        await prepare("B")
        await hear()
        #expect(firsts == 1 && waits == 0)
        speak("B")
        await settle()
        maker.making?.yield(sound(1))
        maker.making?.finish()
        await settle()
        await hear()
        #expect(firsts == 1 && waits == 1)
    }

    @Test func aHintIsIgnoredWhenNothingIsRead() async {
        voice.prepare("B", pause: 0.5)
        await prepare("C")
        await hear()
        voice.prepare("B", pause: 0.5)  // does not take the place of "C"
        speak("C")
        await settle()
        #expect(maker.texts == ["A", "C"] && maker.dropped == [])
    }

    @Test func nothingStaysPreparedWhenTheVoiceIsNotLoaded() async {
        var waits = 0
        voice.onWait = { _ in waits += 1 }
        maker.isLoaded = false
        speak("A")
        voice.prepare("B", pause: 0.5)
        await settle()
        maker.isLoaded = true
        speak("B")
        await settle()
        maker.making?.yield(sound(1))
        maker.making?.finish()
        await settle()
        await hear()
        #expect(heard.reports == ["A finished", "B finished"])
        #expect(waits == 0)  // it does not follow a text that was heard
    }

    // MARK: The pause

    /// Quiet, sound, quiet. Quiet that is kept and quiet that is cut off.
    private func inQuiet(_ before: Double, _ after: Double) -> [Float] {
        let quiet = { [Float](repeating: 0.0001, count: Int($0 * PhononSettings().sampleRate)) }
        return quiet(before) + sound(1) + quiet(after)
    }

    @Test(arguments: [VoiceSpeed.slow, .normal, .fast], [(0.4, 0.4), (0.0, 0.01)])
    func theSpeechOfTwoTextsIsThePauseApartAtEverySpeed(speed: VoiceSpeed, edges: (before: Double, after: Double)) async throws {
        for (gone, expected) in [(0.0, 0.5), (0.2, 0.5), (2.0, nil)] {
            let maker = FakeMaker(), player = FakePlayer(), clock = FakeClock()
            let voice = PhononVoice(maker: maker, player: player, clock: clock)
            var waits: [Double] = []
            voice.onWait = { waits.append($0) }
            voice.speed = speed
            voice.speak("A", in: .both) { _ in }
            voice.prepare("B", pause: 0.5)
            for _ in 1...2 {
                await settle()
                maker.making?.yield(inQuiet(edges.before, edges.after))
                maker.making?.finish()
            }
            await settle()
            #expect(player.added.count == 3)
            player.hear()
            await settle()
            clock.advance(gone)
            voice.speak("B", in: .both) { _ in }
            await settle()
            let rate = Double(try #require(player.starts.last).rate), added = player.added
            #expect(added.count == 6)
            // From the last loud sample of "A" to the first one of "B", as it is played.
            let loud: (Float) -> Bool = { abs($0) > 0.01 }
            let end = try #require(added[1].lastIndex(where: loud)), start = try #require(added[4].firstIndex(where: loud))
            let samples = added[1].count - 1 - end + added[2].count + added[3].count + start
            let wait = gone + Double(samples) / PhononSettings().sampleRate / rate
            if let expected { #expect(abs(wait - expected) < 0.001) } else { #expect(added[3].count == 240) }
            // The page hears the same number, when the player says it was heard.
            clock.advance(Double(added[3].count) / PhononSettings().sampleRate / rate)
            player.hear()
            #expect(waits.count == 1 && abs(waits[0] - wait) < 0.001)
        }
    }

    @Test func thePauseCountsAsSoundThatStillPlays() async {
        await prepare(Self.long, pause: 10)
        await hear()
        speak(Self.long)
        maker.making?.yield(sound(1))
        await settle()
        clock.advance(10 + PhononSettings().longestWait)
        await settle()
        #expect(heard.reports == ["A finished"])
        clock.advance(1.1)
        await settle()
        #expect(heard.reports == ["A finished", "\(Self.long) stopped"])
    }

    @Test(arguments: [long, "B"]) func aTextThatIsAllQuietMadeNoSound(text: String) async {
        speak(text)
        await settle()
        maker.making?.yield([Float](repeating: 0.0001, count: 9600))
        maker.making?.finish()
        await settle()
        #expect(voice.couldNotRead)
        #expect(player.added.isEmpty)
    }
}
