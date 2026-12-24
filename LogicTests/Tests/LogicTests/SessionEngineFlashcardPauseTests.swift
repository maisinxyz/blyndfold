import Foundation
import Testing
@testable import Logic

/// Pausing, leaving, late reports and the permission box, on a flashcard (engineering-spec 3.5, 3.11 and 4.4).
@MainActor
struct SessionEngineFlashcardPauseTests {
    // MARK: Pause and resume

    @Test(arguments: Bench.Spot.allCases)
    func aPauseAnywhereAndResume(spot: Bench.Spot) {
        let bench = Bench.flashcard(at: spot)
        let wasOpen = bench.listener.isOpen, isAnswered = bench.state.phase == .feedback
        #expect(bench.after { bench.engine.pause(.button) } == (wasOpen ? "micOff, " : "") + "pause > paused")
        #expect(bench.isStill && bench.keeper.events.last == "paused")
        #expect(bench.after { bench.listener.deliverLate(); bench.voice.deliverLate(); bench.clock.advance(60) } == " > paused")
        let saved = bench.keeper.events
        bench.engine.tapCard()
        bench.engine.answerMyself(knewIt: true)
        #expect(bench.state.phase == .paused && bench.keeper.events == saved)
        // The same card from the start. After its answer the next one.
        #expect(bench.after { bench.engine.resume() } == "playAgain, say \(isAnswered ? "Q3" : "Q2") > question")
        #expect(bench.state.flashcard == (isAnswered ? nil : FlashcardState(termFirst: true, canListen: true)))
    }

    @Test(arguments: [PauseCause.button, .back, .stemPress, .airPodOut, .headphonesLost, .leftApp, .interruption, .inputLost])
    func everyCauseWhileListening(cause: PauseCause) {
        let silent: [PauseCause] = [.leftApp, .headphonesLost, .interruption]
        let bench = Bench.flashcard(at: .speaking)
        #expect(bench.after { bench.engine.pause(cause) } == (silent.contains(cause) ? "micOff" : "micOff, pause") + " > paused")
        #expect(bench.state.pauseCause == cause && bench.state.showsExitCard == (cause == .back) && bench.isStill)
    }

    @Test func pauseFromTheStemAndBack() {
        var bench = Bench.flashcard(at: .listening)
        #expect(bench.after { bench.engine.stemPress(1) } == "micOff, pause > paused")
        #expect(bench.after { bench.engine.stemPress(1) } == "playAgain, say Q2 > question")
        bench = Bench.flashcard(at: .listening)
        #expect(bench.after { bench.engine.back() } == "micOff, pause > paused")
        #expect(bench.after { bench.engine.exit() } == " > idle")
    }

    @Test func aPauseInTheFeedbackOfTheLastCard() {
        let bench = Bench(access: .ready)
        bench.start(.flashcard)
        bench.go(to: .readingTheAnswer)
        bench.engine.pause(.button)
        #expect(bench.after { bench.engine.resume() } == "setFinished > finished")
        #expect(bench.keeper.events == ["started", "right", "finished"])
    }

    /// iOS took the microphone. Why comes a moment later.
    @Test(arguments: [Bench.Spot.listening, .speaking])
    func theMicrophoneIsCutOff(spot: Bench.Spot) {
        let bench = Bench.flashcard(at: spot)
        #expect(bench.after { bench.listener.end(.cutOff) } == " > paused")
        #expect(bench.state.pauseCause == .voiceCut && bench.isStill)
        bench.engine.pause(.interruption)
        #expect(bench.state.pauseCause == .interruption)
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q2 > question")
        #expect(bench.keeper.events == ["started", "right", "paused"])
    }

    @Test(arguments: [(Bench.Spot.reading, "Q2"), (.readingTheAnswer, "Q3")])
    func theVoiceIsCutOff(spot: Bench.Spot, next: String) {
        let bench = Bench.flashcard(at: spot)
        #expect(bench.after { bench.voice.cutOff() } == " > paused")
        #expect(bench.state.pauseCause == .voiceCut)
        #expect(bench.after { bench.engine.resume() } == "playAgain, say \(next) > question")
    }

    // MARK: Mode switch

    @Test(arguments: [Bench.Spot.listening, .speaking])
    func aModeSwitchOpensListeningAgain(spot: Bench.Spot) {
        let bench = Bench.flashcard(at: spot), old = bench.state.question
        if spot == .listening { bench.clock.advance(7) }
        #expect(bench.after { bench.engine.mode = .camera } == "micOff, answerNow, micOn > listening")
        #expect(bench.state.question != old && bench.state.flashcard?.heard == [])
        #expect(bench.after { bench.listener.deliverLate(); bench.clock.advance(7.9) } == " > listening")
        #expect(bench.after { bench.clock.advance(0.1) } == "micOff, say Q2 > question")
    }

    @Test func aModeSwitchElsewhere() {
        var bench = Bench.flashcard(at: .reading)
        #expect(bench.after { bench.engine.mode = .camera } == " > question")
        #expect(bench.voice.isReading)
        bench = Bench.flashcard(at: .notQuite)
        bench.engine.mode = .camera
        #expect(bench.after { bench.clock.advance(3) } == "say Q3 > question")
        bench = Bench.flashcard(.no, at: .listening)
        #expect(bench.after { bench.engine.mode = .camera } == "answerNow > window")
    }

    // MARK: Late reports. FakeListener brings in old words and an old end

    @Test func lateReportsDoNothing() {
        let steps: [(String, (Bench) -> Void, SessionPhase)] = [
            ("pause", { $0.engine.pause(.button) }, .paused), ("skip", { $0.engine.skip() }, .question),
            ("exit", { $0.engine.exit() }, .idle), ("previous", { $0.head(.turnLeft) }, .question),
            ("repeat", { $0.head(.headDown) }, .question), ("tap", { $0.engine.tapCard() }, .feedback),
            ("not quite", { $0.answer("nonsense") }, .feedback), ("silence", { $0.clock.advance(8) }, .question),
            ("box", { $0.engine.permissionBox(isOpen: true) }, .permissionBox),
        ]
        for (what, step, phase) in steps {
            let bench = Bench.flashcard(at: .listening)
            step(bench)
            let saved = bench.keeper.events, flashcard = bench.state.flashcard
            #expect(!bench.listener.isOpen && bench.state.phase == phase, "\(what)")
            #expect(bench.after { bench.listener.deliverLate() } == " > \(phase)", "\(what)")
            #expect(bench.keeper.events == saved && bench.state.flashcard == flashcard, "\(what)")
        }
    }

    /// The report of the first listening comes in while the second one is open.
    @Test func lateReportsWhileListeningAgain() {
        let bench = Bench.flashcard(at: .listening)
        bench.head(.headDown)
        bench.readFlashcard()
        #expect(bench.after { bench.listener.deliverLate() } == " > listening")
        #expect(bench.state.flashcard?.heard == [] && bench.listener.isOpen)
        #expect(bench.after { bench.clock.advance(8) } == "micOff, say Q2 > question")
    }

    // MARK: Leaving

    @Test(arguments: Bench.Spot.allCases)
    func nothingKeepsRunningAfterExit(spot: Bench.Spot) {
        let bench = Bench.flashcard(at: spot)
        let wasOpen = bench.listener.isOpen
        #expect(bench.after { bench.engine.exit() } == (wasOpen ? "micOff" : "") + " > idle")
        #expect(bench.isStill && bench.state.flashcard == nil && bench.keeper.events.last == "left")
        #expect(bench.sounds.calls.last == "stop" && bench.vibration.felt.last == "stop")
        #expect(bench.after { bench.listener.deliverLate(); bench.voice.deliverLate(); bench.clock.advance(60) } == " > idle")
        #expect(bench.isStill && bench.keeper.events.last == "left")
        // And a new round is not touched by the old one.
        bench.start(.flashcard)
        #expect(bench.after { bench.readFlashcard() } == "answerNow, micOn > listening")
    }

    @Test func nothingKeepsTheEngineAlive() {
        let log = OutputLog(), clock = FakeClock(), voice = FakeVoice(log: log)
        let listener = FakeListener(log: log, voice: voice, access: .notAsked)
        weak var gone: SessionEngine?
        func use(answersBox: Bool) {
            let engine = SessionEngine(voice: voice, sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                       picker: FakePicker(), keeper: FakeKeeper(), speech: (listener, FakeMatcher()))
            engine.start(Bench.request(Bench.cards(.flashcard)))
            if answersBox {
                listener.answerBox(.ready)
                voice.finish()
                clock.advance(1)
                #expect(listener.isOpen)
            }
            gone = engine
        }
        use(answersBox: false)
        #expect(gone == nil)
        listener.answerBox(.notAsked)  // nobody is left to hear it
        use(answersBox: true)
        #expect(gone == nil)
        clock.advance(10)
    }

    // MARK: The permission box

    /// The box is open over card 1, a flashcard.
    private func atBox() -> Bench {
        let bench = Bench(access: .notAsked)
        #expect(bench.after { bench.start(.flashcard, .flashcard) } == " > permissionBox")
        #expect(bench.listener.asked == 1 && bench.isStill && bench.state.card != nil)
        return bench
    }

    @Test(arguments: [(ListeningAccess.ready, "answerNow, micOn > listening"), (.no, "answerNow > window")])
    func allowedOrRefused(answer: ListeningAccess, expected: String) {
        let bench = atBox(), old = bench.state.question
        #expect(bench.after { bench.clock.advance(60); bench.engine.pause(.leftApp) } == " > permissionBox")  // it is not leaving
        #expect(bench.after { bench.listener.answerBox(answer) } == "say Q1 > question")
        #expect(bench.state.question != old && bench.state.flashcard?.canListen == (answer == .ready))
        #expect(bench.after { bench.readFlashcard() } == expected)
        #expect(bench.last.sessionSeconds == 0)  // reading the box is no study time
        bench.engine.skip()
        #expect(bench.state.phase == .question && bench.listener.asked == 1)  // only once
        #expect(bench.keeper.events == ["started", "skipped"])
    }

    /// Against the protocol: still not asked. The buttons come, and no second box.
    @Test func aBoxCanNeverLoop() {
        let bench = atBox()
        #expect(bench.after { bench.listener.answerBox(.notAsked) } == "say Q1 > question")
        #expect(bench.state.flashcard?.canListen == false)
        bench.engine.skip()
        #expect(bench.state.phase == .question && bench.listener.asked == 1)
    }

    @Test func theBoxComesInTheMiddleOfARoundAndAfterTheScope() {
        let bench = Bench.flashcard(.notAsked)
        #expect(bench.state.phase == .permissionBox)
        #expect(bench.after { bench.listener.answerBox(.ready) } == "say Q2 > question")

        let cards = Bench.cards(.flashcard, .trueFalse), scope = Bench(access: .notAsked)
        scope.engine.start(Bench.request(cards, missed: [cards[0].id]))
        scope.voice.finish()
        #expect(scope.after { scope.engine.chooseScope(onlyMissed: true) } == " > permissionBox")
        #expect(scope.after { scope.listener.answerBox(.ready) } == "say Q1 > question")  // not the scope again
    }

    @Test func otherCardsNeverAsk() {
        let bench = Bench(access: .notAsked)
        bench.start(.trueFalse, .multipleChoice)
        bench.engine.skip()
        #expect(bench.state.phase == .question && bench.listener.asked == 0)
    }

    @Test func pausedDuringTheBox() {
        let bench = atBox()
        #expect(bench.after { bench.engine.pause(.interruption) } == " > paused")
        #expect(bench.after { bench.listener.answerBox(.ready) } == " > paused")
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q1 > question")
        #expect(bench.after { bench.readFlashcard() } == "answerNow, micOn > listening")
    }

    /// Resume or a new round while the box is still there: it waits, and does not ask twice.
    @Test func goingOnWhileTheBoxIsOpen() {
        let bench = atBox()
        bench.engine.pause(.interruption)
        #expect(bench.after { bench.engine.resume() } == "playAgain > permissionBox")
        #expect(bench.after { bench.engine.exit() } == " > idle")
        bench.start(.flashcard)
        #expect(bench.state.phase == .permissionBox && bench.listener.asked == 1)
        #expect(bench.after { bench.listener.answerBox(.ready) } == "say Q1 > question")
    }

    @Test func leftDuringTheBox() {
        let bench = atBox()
        #expect(bench.after { bench.engine.exit() } == " > idle")
        #expect(bench.after { bench.listener.answerBox(.ready) } == " > idle")
        #expect(bench.isStill && bench.keeper.events == ["started", "left"])

        let other = atBox()  // a round without flashcards began meanwhile
        other.engine.exit()
        other.start(.trueFalse)
        #expect(other.after { other.listener.answerBox(.ready) } == " > question")
        #expect(other.voice.isReading)
    }

    @Test func nothingElseWorksDuringTheBox() {
        let bench = atBox()
        #expect(bench.after {
            bench.engine.tapCard(); bench.engine.answerMyself(knewIt: true); bench.engine.skip()
            bench.head(.headDown); bench.finger(.headDown); bench.engine.stemPress(3)
        } == " > permissionBox")
        #expect(bench.keeper.events == ["started"])
    }

    /// Another box of iOS, opened by the app, while a flashcard listens.
    @Test func anotherBoxWhileListening() {
        let bench = Bench.flashcard(at: .listening)
        #expect(bench.after { bench.engine.permissionBox(isOpen: true) } == "micOff > permissionBox")
        #expect(bench.isStill)
        #expect(bench.after { bench.engine.permissionBox(isOpen: false) } == "say Q2 > question")
    }
}
