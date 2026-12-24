import Foundation
import Testing
@testable import Logic

/// The flashcard cells of the tables in engineering-spec 4.4, and the steps of a flashcard in 3.3.
/// The card under test is number 2 of 3: term Q2, meaning "meaning". The term shows first, if nothing else is said.
@MainActor
struct SessionEngineFlashcardTests {
    private static let all: [Gesture] = [.nod, .shake, .leanLeft, .leanRight, .turnRight, .turnLeft, .headDown]
    private static let empty: [Gesture] = [.nod, .shake, .leanLeft, .leanRight, .turnRight]

    /// Nothing is heard and nothing changes. The microphone stays as it is too, or the log would say so.
    private func expectIgnored(_ bench: Bench, _ what: String, _ step: () -> Void) {
        let before = bench.state, speaking = bench.voice.isReading, timers = bench.clock.running, saved = bench.keeper.events.count
        #expect(bench.after(step) == " > \(before.phase)", "\(what)")
        #expect(bench.state.question == before.question && bench.state.flashcard == before.flashcard, "\(what)")
        #expect(bench.voice.isReading == speaking && bench.clock.running == timers && bench.keeper.events.count == saved, "\(what)")
    }
    /// Without a microphone, in the window.
    private func noMicrophone(_ access: ListeningAccess? = .no) -> Bench {
        let bench = Bench.flashcard(access)
        bench.readFlashcard()
        return bench
    }
    /// Only one flashcard, with this side first.
    private func single(termFirst: Bool, access: ListeningAccess = .ready) -> Bench {
        let cards = Bench.cards(.flashcard)
        var entry = FakePicker.entry(cards[0])
        entry.termFirst = termFirst
        let bench = Bench(access: access)
        bench.engine.start(Bench.request(cards, place: Place(set: UUID(), kind: .wholeSet, queue: [entry], position: 0, answers: [],
                                                             activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))))
        return bench
    }

    // MARK: Card starts, question read

    @Test(arguments: [(true, "Q1", "meaning meaning", "meaning"), (false, "meaning", "term Q1", "Q1")])
    func itReadsTheSideThatShowsAndWantsTheOther(termFirst: Bool, shown: String, expected: String, other: String) {
        let bench = single(termFirst: termFirst)
        #expect(bench.log.lines == ["say \(shown)"] && bench.state.phase == .question)
        #expect(bench.state.flashcard == FlashcardState(termFirst: termFirst, canListen: true))
        #expect(bench.state.shownSide == shown && bench.state.flashcard?.showsTerm == termFirst)
        #expect(bench.state.answers == [] && bench.state.picked == nil)
        bench.readFlashcard()
        bench.answer(other)
        #expect(bench.state.flashcard?.result == .right && Set(bench.matcher.asked) == [expected])
        #expect(bench.state.shownSide == other && bench.state.flashcard?.showsTerm != termFirst)
        #expect(bench.after { bench.clock.advance(1.1) } == "say \(other) > feedback")
    }

    @Test func oneSecondLaterAnswerNowAndTheMicrophoneOpens() {
        let bench = Bench.flashcard()
        #expect(bench.after { bench.voice.finish() } == " > question")
        #expect(bench.after { bench.clock.advance(0.9) } == " > question")
        #expect(bench.after { bench.clock.advance(0.1) } == "answerNow, micOn > listening")
        #expect(bench.state.flashcard?.heard == [])
    }

    @Test func otherCardsHaveNoFlashcard() {
        let bench = Bench.flashcard()
        #expect(bench.state.flashcard != nil)
        bench.engine.skip()
        #expect(bench.state.flashcard == nil && bench.state.shownSide == nil)
        expectIgnored(bench, "tap") { bench.engine.tapCard() }
        expectIgnored(bench, "knew it") { bench.engine.answerMyself(knewIt: true) }
    }

    // MARK: Movements

    @Test func headMovementWhileListening() {
        let bench = Bench.flashcard(at: .listening)
        #expect(bench.state.head == [.turnLeft, .headDown] && bench.state.finger == bench.state.head)
        for gesture in Self.empty {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
            expectIgnored(bench, "unclear \(gesture)") { bench.head(gesture, confidence: 0.1) }  // never a check
            expectIgnored(bench, "\(gesture)") { bench.finger(gesture) }
        }
    }

    /// The microphone is closed before the first sound.
    @Test(arguments: [Bench.Spot.listening, .speaking], [1, 0.1])
    func turnLeftAndHeadDownWhileListening(spot: Bench.Spot, confidence: Double) {
        var bench = Bench.flashcard(at: spot)
        #expect(bench.after { bench.head(.turnLeft, confidence: confidence) } == "micOff, gotIt, say Q1 > question")
        bench = Bench.flashcard(at: spot)
        #expect(bench.after { bench.head(.headDown, confidence: confidence) } == "micOff, gotIt, say Q2 > question")
        #expect(bench.state.flashcard?.heard == [])
        #expect(bench.after { bench.readFlashcard() } == "answerNow, micOn > listening")
        bench = Bench.flashcard(at: spot)
        #expect(bench.after { bench.engine.stemPress(3) } == "micOff, gotIt, say Q2 > question")
        #expect(bench.keeper.events == ["started", "right"])
    }

    @Test(arguments: [Bench.Spot.reading, .beforeAnswerNow])
    func whileItIsReadOnlyTouchCounts(spot: Bench.Spot) {
        var bench = Bench.flashcard(at: spot)
        #expect(bench.state.head == [] && bench.state.finger == [.turnLeft, .headDown])
        for gesture in Self.all { expectIgnored(bench, "\(gesture)") { bench.head(gesture) } }
        for gesture in Self.empty { expectIgnored(bench, "\(gesture)") { bench.finger(gesture) } }
        #expect(bench.after { bench.finger(.headDown) } == "gotIt, say Q2 > question")
        #expect(bench.after { bench.finger(.turnLeft) } == "gotIt, say Q1 > question")
        bench = Bench.flashcard(at: spot)
        #expect(bench.after { bench.engine.stemPress(3) } == "gotIt, say Q2 > question")
    }

    @Test func movementsInTheWindowWithoutAMicrophone() {
        var bench = noMicrophone()
        #expect(bench.state.head == [.turnLeft, .headDown] && bench.state.finger == bench.state.head)
        for gesture in Self.empty {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
            expectIgnored(bench, "unclear \(gesture)") { bench.head(gesture, confidence: 0.1) }
        }
        #expect(bench.after { bench.head(.headDown) } == "gotIt, say Q2 > question")
        bench = noMicrophone()
        #expect(bench.after { bench.head(.turnLeft) } == "gotIt, say Q1 > question")
    }

    @Test func turnLeftWithNoWayBack() {
        let first = Bench(access: .ready)
        first.start(.flashcard, .trueFalse)
        first.readFlashcard()
        expectIgnored(first, "first card") { first.head(.turnLeft) }

        let used = Bench.flashcard(at: .listening)
        used.head(.turnLeft)
        used.engine.tapAnswer(0)
        used.clock.advance(1.1)
        used.readFlashcard()
        expectIgnored(used, "used already") { used.head(.turnLeft) }
        #expect(used.listener.isOpen)
    }

    // MARK: Speech ends

    @Test func rightTurnsTheCardAndReadsTheOtherSide() {
        let bench = Bench.flashcard(at: .listening)
        bench.listener.hear("the")
        bench.clock.advance(1)
        #expect(bench.after { bench.listener.hear("the meaning") } == " > listening")
        #expect(bench.state.flashcard?.heard == [HeardWord(text: "the", matches: false), HeardWord(text: "meaning", matches: true)])
        #expect(bench.after { bench.clock.advance(1.4) } == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, right(inARow: 2) > feedback")
        #expect(bench.vibration.felt.last == "right 2" && bench.keeper.events.last == "right")
        #expect(bench.state.flashcard?.isFlipped == true && bench.state.flashcard?.heard.count == 2)  // the words stay
        #expect(bench.after { bench.clock.advance(1) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say meaning > feedback")
        #expect(bench.after { bench.clock.advance(20) } == " > feedback")  // however long that takes
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(1) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q3 > question")
    }

    @Test func notQuiteShowsNothingAndWaitsThreeSeconds() {
        let bench = Bench.flashcard(at: .listening)
        #expect(bench.after { bench.answer("nonsense") } == "micOff, wrong > feedback")
        #expect(bench.vibration.felt.last == "wrong" && bench.keeper.events.last == "wrong")
        #expect(bench.state.flashcard?.result == .wrong && bench.state.shownSide == "Q2")
        #expect(bench.state.flashcard?.heard.map(\.text) == ["nonsense"])
        #expect(bench.after { bench.clock.advance(2.9) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q3 > question")
    }

    @Test func listeningNeverTakesLongerThanFifteenSeconds() {
        let bench = Bench.flashcard(at: .listening)
        bench.clock.advance(7)
        for second in 7..<14 {
            bench.listener.hear("meaning \(second)")
            bench.clock.advance(1)
        }
        bench.listener.hear("meaning 14")
        #expect(bench.after { bench.clock.advance(0.9) } == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, right(inARow: 2) > feedback")
    }

    /// Speech to text changes its mind while it listens. Only the last text counts.
    @Test func theLastTextIsMatched() {
        let bench = Bench.flashcard(at: .listening)
        bench.listener.hear("meaning")
        #expect(bench.after { bench.answer("beaming") } == "micOff, wrong > feedback")
    }

    /// It was nothing after all, so the 8 s of silence start again. More "um" does not start them once more.
    @Test func fromAWordBackToUm() {
        var bench = Bench.flashcard(at: .listening)
        bench.clock.advance(4)
        bench.listener.hear("meaning")
        bench.clock.advance(1)
        bench.listener.hear("um")
        bench.clock.advance(4)
        bench.listener.hear("um um")
        #expect(bench.after { bench.clock.advance(3.9) } == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, say Q2 > question")
        #expect(bench.keeper.events == ["started", "right"])

        bench = Bench.flashcard(at: .listening)
        bench.listener.hear("meaning")
        bench.listener.hear("um")
        bench.clock.advance(7)
        bench.listener.hear("um meaning")  // a word again: the quiet time counts
        #expect(bench.after { bench.clock.advance(1.5) } == "micOff, right(inARow: 2) > feedback")

        bench = Bench.flashcard(at: .listening)  // never past 15 s
        bench.clock.advance(7)
        for second in 7..<12 {
            bench.listener.hear("meaning \(second)")
            bench.clock.advance(1)
        }
        bench.listener.hear("um")
        #expect(bench.after { bench.clock.advance(2.9) } == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, say Q2 > question")
    }

    @Test func theTimeRunsToTheLastWord() {
        let bench = Bench.flashcard(at: .listening)
        bench.clock.advance(2)
        bench.listener.hear("the")
        bench.clock.advance(1)
        bench.answer("the meaning")
        #expect(bench.last.answers.last?.seconds == 3)
    }

    // MARK: Silence

    /// "um" is silence too, and does not start the 8 s again.
    @Test(arguments: [false, true])
    func eightSecondsOfNothing(saysUm: Bool) {
        let bench = Bench.flashcard(at: .listening)
        func quiet() {
            bench.clock.advance(4)
            if saysUm { bench.listener.hear("um") }
            bench.clock.advance(3.9)
        }
        #expect(bench.after(quiet) == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, say Q2 > question")  // no Got it
        #expect(bench.state.flashcard?.heard == [])
        bench.readFlashcard()
        #expect(bench.after(quiet) == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, pause > paused")
        #expect(bench.state.pauseCause == .noAnswer && bench.isStill)
        #expect(bench.keeper.events == ["started", "right", "paused"])  // never marked wrong
        bench.engine.resume()
        bench.readFlashcard()
        #expect(bench.after { bench.clock.advance(8) } == "micOff, say Q2 > question")
    }

    /// Head tracking can stop while the microphone is on (T-02). The microphone is the input then.
    @Test func theEightSecondsRunWithoutHeadTracking() {
        let bench = Bench.flashcard(at: .listening)
        bench.clock.advance(4)
        bench.engine.inputIsLive = false
        #expect(bench.after { bench.clock.advance(3.9) } == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, say Q2 > question")
        bench.readFlashcard()  // opened while nothing is live
        #expect(bench.after { bench.clock.advance(8) } == "micOff, pause > paused")

        let speaking = Bench.flashcard(at: .listening)
        speaking.listener.hear("meaning")
        speaking.engine.inputIsLive = false
        #expect(speaking.after { speaking.clock.advance(1.5) } == "micOff, right(inARow: 2) > feedback")
    }

    // MARK: A tap

    @Test(arguments: [(Bench.Spot.reading, false), (.beforeAnswerNow, false), (.listening, false), (.listening, true)])
    func aTapBeforeSpeakingFlipsAndSkips(spot: Bench.Spot, saysUm: Bool) {
        let bench = Bench.flashcard(at: spot)
        if saysUm { bench.listener.hear("um") }
        let wasOpen = bench.listener.isOpen
        #expect(bench.after { bench.engine.tapCard() } == (wasOpen ? "micOff" : "") + " > feedback")
        #expect(!bench.voice.isReading && bench.state.shownSide == "meaning" && bench.state.flashcard?.result == .skipped)
        #expect(bench.keeper.events.last == "skipped")
        #expect(bench.after { bench.clock.advance(2.9) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q3 > question")
    }

    /// The tap ends listening, and what was heard so far is the answer.
    @Test func aTapAfterARightWord() {
        let bench = Bench.flashcard(at: .listening)
        bench.clock.advance(2)
        bench.listener.hear("meaning")
        bench.clock.advance(1)
        #expect(bench.after { bench.engine.tapCard() } == "micOff, right(inARow: 2) > feedback")
        #expect(bench.state.shownSide == "meaning" && bench.state.flashcard?.result == .right)
        #expect(bench.vibration.felt.last == "right 2" && bench.last.answers.last?.seconds == 2)
        #expect(bench.keeper.events == ["started", "right", "right"])
        #expect(bench.after { bench.clock.advance(1.1) } == "say meaning > feedback")
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q3 > question")
    }

    /// Not quite turns the card here, because the user asked for it.
    @Test func aTapAfterAWrongWord() {
        let bench = Bench.flashcard(at: .listening)
        bench.clock.advance(2)
        bench.listener.hear("nonsense")
        bench.clock.advance(1)
        #expect(bench.after { bench.engine.tapCard() } == "micOff, wrong > feedback")
        #expect(bench.state.shownSide == "meaning" && bench.state.flashcard?.result == .wrong)
        #expect(bench.vibration.felt.last == "wrong" && bench.last.answers.last?.seconds == 2)
        #expect(bench.keeper.events == ["started", "right", "wrong"])
        #expect(bench.after { bench.clock.advance(2.9) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q3 > question")
    }

    /// The words are of the listening before, so this tap is one before speaking.
    @Test func aTapDoesNotUseOldWords() {
        let bench = Bench.flashcard(at: .listening)
        bench.listener.hear("meaning")
        bench.head(.headDown)
        #expect(bench.after { bench.engine.tapCard() } == " > feedback")
        #expect(bench.keeper.events.last == "skipped")
        bench.engine.skip()
        #expect(bench.state.number == 3)
    }

    @Test(arguments: [Bench.Spot.right, .readingTheAnswer, .afterTheAnswer, .notQuite, .flipped])
    func aTapInTheFeedbackFlipsAndTheThreeSecondsStartAgain(spot: Bench.Spot) {
        let bench = Bench.flashcard(at: spot)
        let side = bench.state.shownSide, saved = bench.keeper.events
        bench.clock.advance(1)
        #expect(bench.after { bench.engine.tapCard() } == " > feedback")
        #expect(bench.state.shownSide != side && !bench.voice.isReading)
        #expect(bench.after { bench.clock.advance(2.9) } == " > feedback")
        bench.engine.tapCard()
        #expect(bench.state.shownSide == side)
        #expect(bench.after { bench.clock.advance(2.9) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q3 > question")
        #expect(bench.keeper.events == saved)  // nothing is saved twice
    }

    // MARK: Skip and the other buttons

    @Test(arguments: [Bench.Spot.reading, .beforeAnswerNow, .listening, .speaking])
    func skipOrTwoPresses(spot: Bench.Spot) {
        for skip in [{ $0.engine.skip() }, { $0.engine.stemPress(2) }] as [(Bench) -> Void] {
            let bench = Bench.flashcard(at: spot)
            let wasOpen = bench.listener.isOpen
            #expect(bench.after { skip(bench) } == (wasOpen ? "micOff, " : "") + "say Q3 > question")
            #expect(bench.keeper.events == ["started", "right", "skipped"])
        }
    }

    @Test(arguments: [Bench.Spot.right, .readingTheAnswer, .afterTheAnswer, .notQuite, .flipped])
    func feedbackIgnoresAllButTapPauseAndSkip(spot: Bench.Spot) {
        let bench = Bench.flashcard(at: spot), saved = bench.keeper.events
        #expect(bench.state.head == [] && bench.state.finger == [])
        for gesture in Self.all {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
            expectIgnored(bench, "\(gesture)") { bench.finger(gesture) }
        }
        expectIgnored(bench, "3 presses") { bench.engine.stemPress(3) }
        expectIgnored(bench, "answer") { bench.engine.tapAnswer(0) }
        expectIgnored(bench, "knew it") { bench.engine.answerMyself(knewIt: true) }
        #expect(bench.after { bench.engine.skip() } == "say Q3 > question")
        #expect(bench.keeper.events == saved)
    }

    @Test func buttonsOfOtherCardsDoNothingWhileListening() {
        let bench = Bench.flashcard(at: .listening)
        expectIgnored(bench, "answer") { bench.engine.tapAnswer(0) }
        expectIgnored(bench, "confirm") { bench.engine.confirm(true) }
        expectIgnored(bench, "knew it") { bench.engine.answerMyself(knewIt: true) }  // only without a microphone
        expectIgnored(bench, "scope") { bench.engine.chooseScope(onlyMissed: true) }
    }

    // MARK: Without a microphone

    @Test(arguments: [ListeningAccess.no, nil])
    func withoutAMicrophoneTheButtonsAnswer(access: ListeningAccess?) {
        let bench = Bench.flashcard(access)
        #expect(bench.state.flashcard?.canListen == false)
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(1) } == "answerNow > window")
        bench.clock.advance(2)
        #expect(bench.after { bench.engine.answerMyself(knewIt: true) } == "right(inARow: 2) > feedback")
        #expect(bench.last.answers.last?.seconds == 2 && bench.vibration.felt.last == "right 2")
        #expect(bench.state.shownSide == "meaning" && bench.state.flashcard?.result == .right)
        #expect(bench.after { bench.clock.advance(1.1) } == "say meaning > feedback")
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q3 > question")
        #expect(bench.listener.asked == 0)
    }

    @Test func missedIt() {
        let bench = noMicrophone()
        #expect(bench.after { bench.engine.answerMyself(knewIt: false) } == "wrong > feedback")
        #expect(bench.state.shownSide == "Q2" && bench.keeper.events.last == "wrong")
        #expect(bench.after { bench.clock.advance(2.9) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q3 > question")
    }

    @Test(arguments: [(true, "right(inARow: 2) > feedback"), (false, "wrong > feedback")])
    func theButtonsWorkWhileItIsRead(knewIt: Bool, expected: String) {
        let bench = Bench.flashcard(.no)
        #expect(bench.after { bench.engine.answerMyself(knewIt: knewIt) } == expected)
        #expect(!bench.voice.isReading && bench.last.answers.last?.seconds == 0)
    }

    @Test func aTapWithoutAMicrophoneOnlyFlips() {
        let bench = noMicrophone()
        bench.clock.advance(7)
        #expect(bench.after { bench.engine.tapCard() } == " > window")
        #expect(bench.state.shownSide == "meaning" && bench.keeper.events == ["started", "right"])
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        bench.engine.tapCard()
        #expect(bench.state.shownSide == "Q2")
        bench.engine.tapCard()
        #expect(bench.after { bench.clock.advance(8) } == "say Q2 > question")
        #expect(bench.state.shownSide == "Q2")  // the card turns back to the side that is read
        bench.readFlashcard()
        bench.engine.tapCard()
        #expect(bench.after { bench.engine.answerMyself(knewIt: true) } == "right(inARow: 2) > feedback")
        #expect(bench.state.shownSide == "meaning")  // it showed already
    }

    /// The voice stops for every touch, so the user can answer at once.
    @Test(arguments: [Bench.Spot.reading, .beforeAnswerNow])
    func aTapWhileItIsReadWithoutAMicrophone(spot: Bench.Spot) {
        let bench = Bench.flashcard(.no, at: spot)
        #expect(bench.after { bench.engine.tapCard() } == "answerNow > window")
        #expect(!bench.voice.isReading && bench.state.shownSide == "meaning")
        #expect(bench.after { bench.clock.advance(8) } == "say Q2 > question")
    }

    @Test func silenceAndSkipWithoutAMicrophone() {
        let bench = noMicrophone()
        #expect(bench.after { bench.clock.advance(8) } == "say Q2 > question")
        bench.readFlashcard()
        #expect(bench.after { bench.clock.advance(8) } == "pause > paused")
        bench.engine.resume()
        #expect(bench.after { bench.engine.skip() } == "say Q3 > question")
        #expect(bench.keeper.events == ["started", "right", "paused", "skipped"])
    }

    // MARK: Listening ends by itself

    /// The engine closes the microphone before every text and sound, also when it was never open.
    @Test func closingAMicrophoneThatWasNeverOpen() {
        let bench = Bench.flashcard()
        #expect(bench.listener.stops > 0 && !bench.log.lines.contains("micOff"))
        for (step, expected) in [
            ({ $0.finger(.headDown) }, "gotIt, say Q2 > question"), ({ $0.engine.pause(.button) }, "pause > paused"),
            ({ $0.engine.resume() }, "playAgain, say Q2 > question"),
        ] as [((Bench) -> Void, String)] {
            let stops = bench.listener.stops
            #expect(bench.after { step(bench) } == expected)
            #expect(bench.listener.stops > stops)
        }
        #expect(bench.after { bench.readFlashcard() } == "answerNow, micOn > listening")
        #expect(bench.after { bench.answer("meaning") } == "micOff, right(inARow: 2) > feedback")
    }

    @Test func listeningIsFinished() {
        var bench = Bench.flashcard(at: .listening)
        bench.listener.hear("meaning")
        #expect(bench.after { bench.listener.end(.finished) } == "right(inARow: 2) > feedback")
        bench = Bench.flashcard(at: .listening)
        bench.listener.hear("nonsense")
        #expect(bench.after { bench.listener.end(.finished) } == "wrong > feedback")
        bench = Bench.flashcard(at: .listening)
        #expect(bench.after { bench.listener.end(.finished) } == "say Q2 > question")  // nothing was said
        bench.readFlashcard()
        bench.listener.hear("um")
        #expect(bench.after { bench.listener.end(.finished) } == "pause > paused")
        #expect(bench.state.pauseCause == .noAnswer)
    }

    @Test(arguments: [Bench.Spot.listening, .speaking])
    func listeningDoesNotWork(spot: Bench.Spot) {
        let bench = Bench.flashcard(at: spot)
        #expect(bench.after { bench.listener.end(.failed) } == " > window")  // no second Answer now
        #expect(bench.state.flashcard?.canListen == false && bench.state.flashcard?.heard == [])
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q2 > question")
        #expect(bench.after { bench.readFlashcard() } == "answerNow > window")  // still the buttons
        #expect(bench.after { bench.engine.answerMyself(knewIt: true) } == "right(inARow: 2) > feedback")
    }

    @Test func theNextFlashcardListensAgain() {
        let bench = Bench(access: .ready)
        bench.start(.flashcard, .flashcard)
        bench.readFlashcard()
        bench.listener.end(.failed)
        bench.engine.answerMyself(knewIt: false)
        bench.clock.advance(3)
        #expect(bench.state.flashcard?.canListen == true)
        #expect(bench.after { bench.readFlashcard() } == "answerNow, micOn > listening")
    }

    // MARK: The round

    /// Saved as finished before the feedback, and Set finished after it.
    @Test func theLastCard() {
        func last() -> Bench {
            let bench = Bench(access: .ready)
            bench.start(.flashcard)
            bench.readFlashcard()
            return bench
        }
        var bench = last()
        bench.answer("meaning")
        #expect(bench.keeper.events == ["started", "right", "finished"])
        #expect(bench.after { bench.clock.advance(1.1) } == "say meaning > feedback")
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(1.1) } == "setFinished > finished")
        #expect(bench.state.flashcard == nil && bench.state.score?.right == 1)

        for (step, saved) in [({ $0.answer("nonsense") }, "wrong"), ({ $0.engine.tapCard() }, "skipped")] as [((Bench) -> Void, String)] {
            bench = last()
            step(bench)
            #expect(bench.keeper.events == ["started", saved, "finished"] && bench.state.phase == .feedback)
            #expect(bench.after { bench.clock.advance(2.9) } == " > feedback")
            #expect(bench.after { bench.clock.advance(0.1) } == "setFinished > finished")
            #expect(bench.keeper.events.count == 3)
        }
        bench = last()
        #expect(bench.after { bench.engine.skip() } == "micOff, setFinished > finished")
        #expect(bench.keeper.events == ["started", "skipped", "finished"])
    }

    @Test func fiveInARowWithTheFinale() {
        let bench = Bench(access: .ready)
        bench.sounds.lengths["right-5"] = 2.5
        bench.start(.trueFalse, .multipleChoice, .thisOrThat, .trueFalse, .flashcard, .flashcard)
        for answer in [0, 1, 1, 0] {
            bench.engine.tapAnswer(answer)
            bench.clock.advance(1.1)
        }
        bench.readFlashcard()
        #expect(bench.after { bench.answer("meaning") } == "micOff, right(inARow: 5) > feedback")
        #expect(bench.after { bench.clock.advance(2.4) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say meaning > feedback")
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q6 > question")
        bench.readFlashcard()  // the sixth builds up again, and nothing waits longer
        #expect(bench.after { bench.answer("meaning") } == "micOff, right(inARow: 6) > feedback")
        #expect(bench.after { bench.clock.advance(1.1) } == "say meaning > feedback")
    }

    @Test func previousQuestionOntoAFlashcard() {
        let bench = Bench.flashcard(at: .notQuite)
        bench.clock.advance(3)
        #expect(bench.after { bench.finger(.turnLeft) } == "gotIt, say Q2 > question")
        #expect(bench.state.flashcard == FlashcardState(termFirst: true, canListen: true))
        bench.readFlashcard()
        expectIgnored(bench, "not while correcting") { bench.head(.turnLeft) }
        bench.answer("meaning")
        #expect(bench.keeper.events == ["started", "right", "wrong", "moved", "right corrected"])
        #expect(bench.last.answers.map(\.result) == [.right, .right])
        bench.clock.advance(1.1)
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q3 > question")
    }

    @Test func practiceOfAFlashcard() {
        let bench = Bench(picker: FakePicker(practiceAfter: 1), access: .ready)
        bench.start(.flashcard, .trueFalse, .trueFalse)
        bench.engine.tapCard()
        bench.clock.advance(3)
        bench.engine.tapAnswer(0)
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q1 (right) > question")
        #expect(bench.state.isPractice)
        bench.readFlashcard()
        bench.answer("meaning")
        #expect(bench.after { bench.clock.advance(1.1) } == "say meaning (right) > feedback")
        #expect(bench.keeper.events == ["started", "skipped", "right", "moved"] && bench.state.bar == [.skipped, .right, nil])
        #expect(bench.last.answers.map(\.result) == [.skipped, .right])
    }

    @Test func aFlashcardNeedsWordsOnBothSides() {
        var cards = Bench.cards(.flashcard, .flashcard, .flashcard)
        cards[0].prompt = " \n"
        cards[1].answer = ""
        #expect(cards.map(SessionRound.canBeAsked) == [false, false, true])
        let bench = Bench(access: .ready)
        #expect(bench.after { bench.engine.start(Bench.request(cards)) } == "say Q3 > question")
        #expect(bench.state.total == 1)
    }
}
