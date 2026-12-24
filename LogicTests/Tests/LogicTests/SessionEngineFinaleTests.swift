import Foundation
import Testing
@testable import Logic

/// The finale at every five right in a row is heard to its end (engineering-spec 3.4 step 4, D-62).
@MainActor
struct SessionEngineFinaleTests {
    /// Stands in the feedback of this many right answers in a row, with `more` cards after it. Every Right sound lasts 2.5 s,
    /// so a wait that looks at the length and not at the step is found out.
    private func bench(inARow: Int, more: Int = 1, length: Double? = 2.5) -> Bench {
        let bench = Bench()
        for step in 1...RightStep.count { bench.sounds.lengths["right-\(step)"] = length }
        bench.engine.start(Bench.request((1...inARow + more).map { Bench.card(.trueFalse, $0) }))
        for number in 1...inARow {
            bench.engine.tapAnswer(0)
            if number < inARow { bench.clock.advance(10) }
        }
        #expect(bench.log.lines.last == "right(inARow: \(inARow))" && bench.state.phase == .feedback)
        return bench
    }

    @Test(arguments: [5, 10])
    func theNextQuestionWaitsForTheFinale(inARow: Int) {
        let bench = bench(inARow: inARow)
        #expect(bench.after { bench.clock.advance(2.4) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q\(inARow + 1) > question")
    }

    @Test(arguments: [4, 6])
    func theOtherStepsDoNotWaitLonger(inARow: Int) {
        let bench = bench(inARow: inARow)
        #expect(bench.after { bench.clock.advance(1) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q\(inARow + 1) > question")
    }

    @Test(arguments: [nil, 0.5])
    func aMissingOrShortFinaleIsNeverShorterThanTheFeedback(length: Double?) {
        let bench = bench(inARow: 5, length: length)
        #expect(bench.after { bench.clock.advance(1) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q6 > question")
    }

    @Test func setFinishedWaitsForTheFinaleToo() {
        let bench = bench(inARow: 5, more: 0)
        #expect(bench.keeper.events.last == "finished")  // saved at once
        #expect(bench.after { bench.clock.advance(2.4) } == " > feedback")
        #expect(bench.after { bench.clock.advance(0.1) } == "setFinished > finished")
    }

    @Test func skippingTheFinaleStopsItsSoundAndVibration() {
        let bench = bench(inARow: 5)
        #expect(bench.after { bench.engine.skip() } == "say Q6 > question")
        #expect(bench.sounds.calls.last == "stop" && bench.vibration.felt.last == "stop")
    }

    @Test func aPauseInTheFinale() {
        let bench = bench(inARow: 5)
        bench.clock.advance(2)
        #expect(bench.after { bench.engine.pause(.button) } == "pause > paused")
        #expect(bench.sounds.calls.suffix(2) == ["stop", "pause"])
        #expect(bench.last.answers.count == 5 && bench.last.position == 5)
        #expect(bench.after { bench.clock.advance(5) } == " > paused")  // the old timer does nothing
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q6 > question")
    }

    @Test func leavingInTheFinale() {
        let bench = bench(inARow: 5)
        bench.clock.advance(2)
        #expect(bench.after { bench.engine.pause(.leftApp) } == " > paused")
        #expect(bench.after { bench.engine.exit() } == " > idle")
        #expect(bench.keeper.events.last == "left" && bench.last.answers.count == 5 && bench.last.position == 5)
        #expect(bench.after { bench.clock.advance(5) } == " > idle")
    }
}
