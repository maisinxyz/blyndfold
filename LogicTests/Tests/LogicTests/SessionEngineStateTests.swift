import Testing
@testable import Logic

/// Engineering-spec 4.4, the table "What counts in each state", row by row. Listening is module 6.
@MainActor
struct SessionEngineStateTests {
    private static let all: [Gesture] = [.nod, .shake, .leanLeft, .leanRight, .turnRight, .turnLeft, .headDown]

    /// Nothing is heard and nothing changes.
    private func expectIgnored(_ bench: Bench, _ what: String, _ step: () -> Void) {
        let before = bench.state
        let speaking = bench.voice.isReading, timers = bench.clock.running, saved = bench.keeper.events.count
        #expect(bench.after(step) == " > \(before.phase)", "\(what)")
        #expect(bench.state.question == before.question && bench.state.litOption == before.litOption, "\(what)")
        #expect(bench.voice.isReading == speaking && bench.clock.running == timers, "\(what)")
        #expect(bench.keeper.events.count == saved, "\(what)")
    }
    private func atScope() -> Bench {
        let bench = Bench()
        let cards = Bench.cards(.trueFalse, .multipleChoice, .trueFalse)
        bench.engine.start(Bench.request(cards, missed: [cards[1].id]))
        return bench
    }
    private func standing(_ kind: CardKind, _ phase: SessionPhase) -> Bench {
        let bench = Bench()
        bench.stand(kind, in: phase)
        return bench
    }

    // MARK: askingScope

    @Test func askingScopeHeadMovement() {
        #expect(atScope().state.head == [.nod, .shake])
        var bench = atScope()
        #expect(bench.after { bench.head(.nod) } == "say Q2 > question")
        #expect(bench.state.total == 1)
        bench = atScope()
        #expect(bench.after { bench.head(.shake) } == "say Q1 > question")
        #expect(bench.state.total == 3)
        bench = atScope()
        for gesture in Self.all where gesture != .nod && gesture != .shake {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
        }
    }

    @Test func askingScopeOnlyTheTwoButtons() {
        var bench = atScope()
        #expect(bench.after { bench.engine.chooseScope(onlyMissed: true) } == "say Q2 > question")
        bench = atScope()
        #expect(bench.after { bench.engine.chooseScope(onlyMissed: false) } == "say Q1 > question")
        bench = atScope()
        for gesture in Self.all { expectIgnored(bench, "\(gesture)") { bench.finger(gesture) } }
        for presses in 1...3 { expectIgnored(bench, "\(presses) presses") { bench.engine.stemPress(presses) } }
        expectIgnored(bench, "skip") { bench.engine.skip() }
        expectIgnored(bench, "tap") { bench.engine.tapAnswer(0) }
        expectIgnored(bench, "repeat") { bench.engine.repeatQuestion() }
    }

    // MARK: question

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat])
    func questionHeadMovementIsIgnored(kind: CardKind) {
        let bench = standing(kind, .question)
        #expect(bench.state.head == [])
        for gesture in Self.all { expectIgnored(bench, "\(gesture)") { bench.head(gesture) } }
        if kind == .trueFalse {  // also in the second before Answer now
            bench.voice.finish()
            for gesture in Self.all { expectIgnored(bench, "\(gesture)") { bench.head(gesture) } }
        }
    }

    @Test(arguments: [
        (CardKind.trueFalse, Gesture.nod, "right(inARow: 2) > feedback"), (.trueFalse, .shake, "wrong > feedback"),
        (.trueFalse, .headDown, "gotIt, say Q2 > question"), (.trueFalse, .turnLeft, "gotIt, say Q1 > question"),
        (.thisOrThat, .leanLeft, "wrong > feedback"), (.thisOrThat, .leanRight, "right(inARow: 2) > feedback"),
        (.multipleChoice, .turnRight, "gotIt, say A > option"), (.multipleChoice, .turnLeft, "gotIt, say Q1 > question"),
    ]) func questionTouchCountsAndTheVoiceStops(kind: CardKind, gesture: Gesture, expected: String) {
        let bench = standing(kind, .question)
        #expect(bench.after { bench.finger(gesture) } == expected)
        #expect(bench.voice.isReading == (bench.state.phase != .feedback))
    }

    @Test(arguments: [SessionPhase.question, .option, .window])
    func questionOptionAndWindowButtonsAndStem(phase: SessionPhase) {
        var bench = standing(.multipleChoice, phase)
        #expect(bench.after { bench.engine.stemPress(1) } == "pause > paused")
        #expect(!bench.voice.isReading)
        bench = standing(.multipleChoice, phase)
        #expect(bench.after { bench.engine.stemPress(2) } == "say Q3 > question")
        bench = standing(.multipleChoice, phase)
        #expect(bench.after { bench.engine.stemPress(3) } == "gotIt, say Q2 > question")
        bench = standing(.multipleChoice, phase)
        #expect(bench.after { bench.engine.repeatQuestion() } == "gotIt, say Q2 > question")
        bench = standing(.multipleChoice, phase)
        expectIgnored(bench, "4 presses") { bench.engine.stemPress(4) }
        #expect(bench.after { bench.engine.back() } == "pause > paused")
        #expect(bench.state.showsExitCard)
    }

    // MARK: option, window. Every head movement is in SessionEngineEventTests

    @Test(arguments: [SessionPhase.option, .window])
    func optionAndWindowTouchCounts(phase: SessionPhase) {
        let bench = standing(.multipleChoice, phase)
        #expect(bench.after { bench.finger(.turnRight) } == "gotIt, say B > option")
        #expect(bench.after { bench.finger(.nod) } == "right(inARow: 2) > feedback")  // never checked
    }

    @Test func theSourceIsToldWhatCounts() {
        for phase in [SessionPhase.option, .window] {
            let choice = standing(.multipleChoice, phase).state
            #expect(choice.head == [.nod, .turnRight, .turnLeft, .headDown] && choice.finger == choice.head)
            #expect(choice.kind == .multipleChoice)
            #expect(standing(.thisOrThat, phase).state.head == [.leanLeft, .leanRight, .turnLeft, .headDown])
        }
        let statement = standing(.trueFalse, .question).state
        #expect(statement.head == [] && statement.finger == [.nod, .shake, .turnLeft, .headDown])
    }

    // MARK: confirming

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat])
    func confirmingHeadMovement(kind: CardKind) {
        var bench = standing(kind, .confirming)
        #expect(bench.state.head == [.nod, .shake] && bench.state.finger == [])
        for gesture in Self.all where gesture != .nod && gesture != .shake {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
        }
        #expect(bench.after { bench.head(.nod, confidence: 0) }  // never a check of a check
            == (kind == .multipleChoice ? "wrong > feedback" : "right(inARow: 2) > feedback"))
        bench = standing(kind, .confirming)
        #expect(bench.after { bench.head(.shake, confidence: 0) } == "answerNow > window")
        #expect(bench.state.toConfirm == nil)
    }

    @Test func confirmingButtonsAndStem() {
        var bench = standing(.trueFalse, .confirming)
        #expect(bench.after { bench.engine.confirm(true) } == "right(inARow: 2) > feedback")
        bench = standing(.trueFalse, .confirming)
        #expect(bench.after { bench.engine.confirm(false) } == "answerNow > window")
        bench = standing(.trueFalse, .confirming)
        #expect(bench.after { bench.engine.stemPress(1) } == "pause > paused")
        bench = standing(.trueFalse, .confirming)
        #expect(bench.after { bench.engine.stemPress(2) } == "say Q3 > question")
        bench = standing(.trueFalse, .confirming)
        #expect(bench.after { bench.engine.back() } == "pause > paused")
        bench = standing(.trueFalse, .confirming)
        expectIgnored(bench, "3 presses") { bench.engine.stemPress(3) }
        expectIgnored(bench, "tap") { bench.engine.tapAnswer(0) }
        for gesture in Self.all { expectIgnored(bench, "\(gesture)") { bench.finger(gesture) } }
    }

    // MARK: feedback

    @Test func feedbackIgnoresMovementsAndAnswers() {
        let bench = standing(.multipleChoice, .feedback)
        #expect(bench.state.head == [] && bench.state.finger == [])
        for gesture in Self.all {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
            expectIgnored(bench, "\(gesture)") { bench.finger(gesture) }
        }
        expectIgnored(bench, "tap") { bench.engine.tapAnswer(1) }
        expectIgnored(bench, "3 presses") { bench.engine.stemPress(3) }
        expectIgnored(bench, "confirm") { bench.engine.confirm(true) }
        #expect(bench.after { bench.clock.advance(1) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q3 > question")
    }

    @Test func feedbackPauseBackAndSkip() {
        var bench = standing(.multipleChoice, .feedback)
        #expect(bench.after { bench.engine.skip() } == "say Q3 > question")
        #expect(bench.keeper.events == ["started", "right", "wrong"])  // the answer stands, nothing is skipped
        bench = standing(.multipleChoice, .feedback)
        #expect(bench.after { bench.engine.stemPress(2) } == "say Q3 > question")
        bench = standing(.multipleChoice, .feedback)
        #expect(bench.after { bench.engine.stemPress(1) } == "pause > paused")
        bench = standing(.multipleChoice, .feedback)
        #expect(bench.after { bench.engine.back() } == "pause > paused")
    }

    // MARK: paused

    @Test func paused() {
        var bench = standing(.multipleChoice, .paused)
        for gesture in Self.all {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
            expectIgnored(bench, "\(gesture)") { bench.finger(gesture) }
        }
        expectIgnored(bench, "2 presses") { bench.engine.stemPress(2) }
        expectIgnored(bench, "3 presses") { bench.engine.stemPress(3) }
        expectIgnored(bench, "tap") { bench.engine.tapAnswer(1) }
        expectIgnored(bench, "skip") { bench.engine.skip() }
        expectIgnored(bench, "a minute") { bench.clock.advance(60) }
        #expect(bench.after { bench.engine.stemPress(1) } == "playAgain, say Q2 > question")
        bench = standing(.multipleChoice, .paused)
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q2 > question")
        bench = standing(.multipleChoice, .paused)
        #expect(bench.after { bench.engine.exit() } == " > idle")
        #expect(bench.keeper.events == ["started", "right", "paused", "left"])
    }

    // MARK: finished. The nod in pocket mode and the buttons are in SessionEngineRoundTests

    @Test func finishedIgnoresMovementsAndStem() {
        let bench = Bench()
        bench.start(.trueFalse)
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)
        #expect(bench.state.head == [])
        for gesture in Self.all {
            expectIgnored(bench, "\(gesture)") { bench.head(gesture) }
            expectIgnored(bench, "\(gesture)") { bench.finger(gesture) }
        }
        for presses in 1...3 { expectIgnored(bench, "\(presses) presses") { bench.engine.stemPress(presses) } }
        expectIgnored(bench, "skip") { bench.engine.skip() }
        expectIgnored(bench, "a minute") { bench.clock.advance(60) }
    }

    @Test func idleIgnoresEverything() {
        let bench = Bench()
        for gesture in Self.all { expectIgnored(bench, "\(gesture)") { bench.head(gesture) } }
        expectIgnored(bench, "buttons") {
            let engine = bench.engine
            engine.pause(.button); engine.back(); engine.resume(); engine.exit(); engine.skip(); engine.repeatQuestion()
            engine.tapAnswer(0); engine.confirm(true); engine.chooseScope(onlyMissed: true); engine.stemPress(1)
            engine.studyAgain(); engine.studyMissed(); engine.permissionBox(isOpen: true); engine.permissionBox(isOpen: false)
        }
    }
}
