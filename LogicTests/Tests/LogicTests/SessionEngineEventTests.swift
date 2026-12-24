import Testing
@testable import Logic

/// Engineering-spec 4.4, the table "Events for each card type", row by row. Flashcards are in SessionEngineFlashcardTests.
/// The card under test is number 2 of 3, so there is a card before and after it. Those are true or false.
@MainActor
struct SessionEngineEventTests {
    /// One cell: in this state of this card, this event gives this.
    struct Cell: Sendable, CustomTestStringConvertible {
        let kind: CardKind, phase: SessionPhase, event: Event, expected: String
        var testDescription: String { "\(kind), \(phase), \(event): \(expected)" }
        init(_ kind: CardKind, _ phase: SessionPhase, _ event: Event, _ expected: String) {
            (self.kind, self.phase, self.event, self.expected) = (kind, phase, event, expected)
        }
    }
    enum Event: Sendable { case read, head(Gesture), unclear(Gesture), tap(Int), skip, press(Int) }

    private func check(_ cell: Cell) {
        let bench = Bench()
        bench.stand(cell.kind, in: cell.phase)
        #expect(bench.after { send(cell.event, to: bench) } == cell.expected)
    }
    private func send(_ event: Event, to bench: Bench) {
        switch event {
        case .read: bench.voice.finish()
        case .head(let gesture): bench.head(gesture)
        case .unclear(let gesture): bench.head(gesture, confidence: 0.1)
        case .tap(let answer): bench.engine.tapAnswer(answer)
        case .skip: bench.engine.skip()
        case .press(let times): bench.engine.stemPress(times)
        }
    }

    // MARK: Card starts, question read, option read

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat])
    func cardStarts(kind: CardKind) {
        let bench = Bench()
        #expect(bench.after { bench.start(kind) } == "say Q1 > question")
        #expect(bench.state.litOption == nil)
    }

    @Test(arguments: [
        Cell(.multipleChoice, .question, .read, "say A > option"),
        Cell(.trueFalse, .question, .read, " > question"),
        Cell(.thisOrThat, .question, .read, "say L (left) > option"),
    ]) func questionRead(cell: Cell) { check(cell) }

    @Test func trueOrFalseWaitsOneSecondForAnswerNow() {
        let bench = Bench()
        bench.start(.trueFalse)
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(0.9) } == " > question")
        #expect(bench.after { bench.clock.advance(0.1) } == "answerNow > window")
    }

    @Test(arguments: [
        Cell(.multipleChoice, .option, .read, "answerNow > window"),
        Cell(.thisOrThat, .option, .read, "say R (right) > option"),
    ]) func optionRead(cell: Cell) { check(cell) }

    @Test func answerNowComesAfterTheSecondSide() {
        let bench = Bench()
        bench.stand(.thisOrThat, in: .option)
        bench.voice.finish()
        #expect(bench.after { bench.voice.finish() } == "answerNow > window")
    }

    // MARK: Movements

    @Test(arguments: [
        // Nod
        Cell(.multipleChoice, .option, .head(.nod), "wrong > feedback"),
        Cell(.multipleChoice, .window, .head(.nod), "wrong > feedback"),
        Cell(.trueFalse, .window, .head(.nod), "right(inARow: 2) > feedback"),
        Cell(.thisOrThat, .option, .head(.nod), " > option"),
        Cell(.thisOrThat, .window, .head(.nod), " > window"),
        // Shake
        Cell(.multipleChoice, .option, .head(.shake), " > option"),
        Cell(.multipleChoice, .window, .head(.shake), " > window"),
        Cell(.trueFalse, .window, .head(.shake), "wrong > feedback"),
        Cell(.thisOrThat, .option, .head(.shake), " > option"),
        Cell(.thisOrThat, .window, .head(.shake), " > window"),
        // Lean left or right
        Cell(.multipleChoice, .option, .head(.leanLeft), " > option"),
        Cell(.multipleChoice, .option, .head(.leanRight), " > option"),
        Cell(.multipleChoice, .window, .head(.leanLeft), " > window"),
        Cell(.multipleChoice, .window, .head(.leanRight), " > window"),
        Cell(.trueFalse, .window, .head(.leanLeft), " > window"),
        Cell(.trueFalse, .window, .head(.leanRight), " > window"),
        Cell(.thisOrThat, .option, .head(.leanLeft), "wrong > feedback"),
        Cell(.thisOrThat, .option, .head(.leanRight), "right(inARow: 2) > feedback"),
        Cell(.thisOrThat, .window, .head(.leanLeft), "wrong > feedback"),
        Cell(.thisOrThat, .window, .head(.leanRight), "right(inARow: 2) > feedback"),
        // Turn right
        Cell(.multipleChoice, .option, .head(.turnRight), "gotIt, say B > option"),
        Cell(.multipleChoice, .window, .head(.turnRight), "gotIt, say B > option"),
        Cell(.trueFalse, .window, .head(.turnRight), " > window"),
        Cell(.thisOrThat, .option, .head(.turnRight), " > option"),
        Cell(.thisOrThat, .window, .head(.turnRight), " > window"),
        // Turn left. The multiple choice card is at option 1
        Cell(.multipleChoice, .option, .head(.turnLeft), "gotIt, say Q1 > question"),
        Cell(.multipleChoice, .window, .head(.turnLeft), "gotIt, say Q1 > question"),
        Cell(.trueFalse, .window, .head(.turnLeft), "gotIt, say Q1 > question"),
        Cell(.thisOrThat, .option, .head(.turnLeft), "gotIt, say Q1 > question"),
        Cell(.thisOrThat, .window, .head(.turnLeft), "gotIt, say Q1 > question"),
        // Head down held, or 3 presses
        Cell(.multipleChoice, .option, .head(.headDown), "gotIt, say Q2 > question"),
        Cell(.multipleChoice, .window, .head(.headDown), "gotIt, say Q2 > question"),
        Cell(.trueFalse, .window, .head(.headDown), "gotIt, say Q2 > question"),
        Cell(.thisOrThat, .option, .head(.headDown), "gotIt, say Q2 > question"),
        Cell(.thisOrThat, .window, .head(.headDown), "gotIt, say Q2 > question"),
        Cell(.multipleChoice, .window, .press(3), "gotIt, say Q2 > question"),
        Cell(.trueFalse, .window, .press(3), "gotIt, say Q2 > question"),
        Cell(.thisOrThat, .window, .press(3), "gotIt, say Q2 > question"),
        // Unclear answer
        Cell(.multipleChoice, .option, .unclear(.nod), "gotIt, say A? > confirming"),
        Cell(.multipleChoice, .window, .unclear(.nod), "gotIt, say A? > confirming"),
        Cell(.trueFalse, .window, .unclear(.nod), "gotIt, say True? > confirming"),
        Cell(.trueFalse, .window, .unclear(.shake), "gotIt, say False? > confirming"),
        Cell(.thisOrThat, .option, .unclear(.leanRight), "gotIt, say R? > confirming"),
        Cell(.thisOrThat, .window, .unclear(.leanLeft), "gotIt, say L? > confirming"),
        // Turns and head down are never checked
        Cell(.multipleChoice, .window, .unclear(.turnRight), "gotIt, say B > option"),
        Cell(.trueFalse, .window, .unclear(.turnLeft), "gotIt, say Q1 > question"),
        Cell(.thisOrThat, .window, .unclear(.headDown), "gotIt, say Q2 > question"),
    ]) func movement(cell: Cell) { check(cell) }

    /// The row "Turn left, Previous already used or first card".
    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat])
    func turnLeftWithNoWayBack(kind: CardKind) {
        let first = Bench()
        first.start(kind, .trueFalse)
        first.play(to: .window)
        #expect(first.after { first.head(.turnLeft) } == " > window")

        let used = Bench()
        used.stand(kind, in: .window)
        used.head(.turnLeft)
        used.engine.tapAnswer(0)
        used.clock.advance(1.1)
        used.play(to: .window)
        #expect(used.after { used.head(.turnLeft) } == " > window")
    }

    // MARK: Taps, skip and silence

    @Test(arguments: [
        Cell(.multipleChoice, .question, .tap(1), "right(inARow: 2) > feedback"),
        Cell(.multipleChoice, .option, .tap(2), "wrong > feedback"),
        Cell(.multipleChoice, .window, .tap(1), "right(inARow: 2) > feedback"),
        Cell(.trueFalse, .question, .tap(0), "right(inARow: 2) > feedback"),
        Cell(.trueFalse, .window, .tap(1), "wrong > feedback"),
        Cell(.thisOrThat, .question, .tap(0), "wrong > feedback"),
        Cell(.thisOrThat, .option, .tap(1), "right(inARow: 2) > feedback"),
        Cell(.thisOrThat, .window, .tap(0), "wrong > feedback"),
        Cell(.multipleChoice, .window, .tap(3), " > window"),  // there is no such answer
        Cell(.trueFalse, .window, .tap(-1), " > window"),
    ]) func tapOnAnAnswer(cell: Cell) { check(cell) }

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat], [SessionPhase.question, .option, .window, .confirming])
    func skipOrTwoPresses(kind: CardKind, phase: SessionPhase) {
        if kind == .trueFalse, phase == .option { return }  // does not happen
        check(Cell(kind, phase, .skip, "say Q3 > question"))
        check(Cell(kind, phase, .press(2), "say Q3 > question"))
    }

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat])
    func eightSecondsOfNothing(kind: CardKind) {
        let bench = Bench()
        bench.stand(kind, in: .window)
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q2 > question")  // no Got it
        bench.play(to: .window)
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        #expect(bench.after { bench.clock.advance(0.1) } == "pause > paused")
        #expect(bench.state.pauseCause == .noAnswer)
        #expect(bench.keeper.events == ["started", "right", "paused"])  // never marked wrong
        // Resume starts the card fresh, with both silences again.
        bench.engine.resume()
        bench.play(to: .window)
        #expect(bench.after { bench.clock.advance(8) } == "say Q2 > question")
    }

    // MARK: More about the options

    @Test func turningThroughTheOptions() {
        let bench = Bench()
        bench.stand(.multipleChoice, in: .window)
        bench.head(.turnRight)
        #expect(bench.after { bench.head(.turnRight) } == "gotIt, say C > option")
        #expect(bench.after { bench.head(.turnRight) } == "gotIt, say C > option")  // at the last option: again
        #expect(bench.state.litOption == 2)
        #expect(bench.after { bench.head(.turnLeft) } == "gotIt, say B > option")
        #expect(bench.after { bench.head(.nod) } == "right(inARow: 2) > feedback")
        #expect(bench.state.picked?.answer == 1)
    }

    @Test func repeatGoesBackToTheSameOption() {
        let bench = Bench()
        bench.stand(.multipleChoice, in: .window)
        bench.head(.turnRight)
        bench.head(.headDown)
        #expect(bench.state.litOption == 1)
        #expect(bench.after { bench.voice.finish() } == "say B > option")
        // The first silence too.
        bench.voice.finish()
        bench.clock.advance(8)
        #expect(bench.after { bench.voice.finish() } == "say B > option")
    }

    @Test func repeatReadsBothSidesAgain() {
        let bench = Bench()
        bench.stand(.thisOrThat, in: .window)
        bench.head(.headDown)
        #expect(bench.after { bench.voice.finish() } == "say L (left) > option")
        #expect(bench.after { bench.voice.finish() } == "say R (right) > option")
        #expect(bench.after { bench.voice.finish() } == "answerNow > window")
    }

    @Test func onlyAMovementThatCountsStartsTheEightSecondsAgain() {
        let bench = Bench()
        bench.stand(.multipleChoice, in: .window)
        bench.clock.advance(7)
        bench.head(.turnRight)
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(7) } == " > window")
        bench.head(.shake)  // means nothing here, so the 8 s go on
        #expect(bench.after { bench.clock.advance(1) } == "say Q2 > question")
    }

    @Test func aFingerCanMoveOnBeforeTheFirstOption() {
        let bench = Bench()
        bench.stand(.multipleChoice, in: .question)
        #expect(bench.after { bench.finger(.nod) } == " > question")  // no option has started: nothing to pick
        #expect(bench.voice.isReading)
        #expect(bench.after { bench.finger(.turnRight) } == "gotIt, say A > option")
    }
}
