import Foundation
import Testing
@testable import Logic

/// Pausing (engineering-spec 3.5) and the table "Events that are the same for every card type" of 4.4.
@MainActor
struct SessionEnginePauseTests {
    // MARK: Pause and resume

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat], [SessionPhase.question, .option, .window, .confirming])
    func pauseStopsEverythingAndResumeReadsTheCardAgain(kind: CardKind, phase: SessionPhase) {
        let bench = Bench()
        bench.stand(kind, in: phase)
        let old = bench.state.question
        #expect(bench.after { bench.engine.pause(.button) } == "pause > paused")
        #expect(!bench.voice.isReading && bench.clock.running == 0)
        #expect(bench.vibration.felt.last == "stop" && bench.sounds.calls.suffix(2) == ["stop", "pause"])
        #expect(bench.keeper.events.last == "paused" && bench.last.position == 1)
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q2 > question")
        #expect(bench.state.question != old && bench.state.litOption == nil && bench.state.toConfirm == nil)
        #expect(bench.state.pauseCause == nil)
    }

    @Test func afterFeedbackResumeGoesToTheNextCard() {
        let bench = Bench()
        bench.stand(.multipleChoice, in: .feedback)
        bench.engine.pause(.button)
        #expect(bench.last.position == 2)
        #expect(bench.after { bench.clock.advance(5) } == " > paused")
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q3 > question")
    }

    @Test func aPauseInTheLastFeedback() {
        let bench = Bench()
        bench.start(.trueFalse)
        bench.engine.tapAnswer(0)
        #expect(bench.keeper.events == ["started", "right", "finished"])  // saved before the feedback ends
        bench.engine.pause(.button)
        #expect(bench.after { bench.engine.resume() } == "setFinished > finished")
        #expect(bench.keeper.events == ["started", "right", "finished"])
    }

    @Test(arguments: [PauseCause.button, .back, .stemPress, .airPodOut, .headphonesLost, .leftApp, .interruption, .inputLost])
    func everyCause(cause: PauseCause) {
        // Left the app, or only the phone speaker may be left, or a call has the sound.
        let silent: [PauseCause] = [.leftApp, .headphonesLost, .interruption]
        let bench = Bench()
        bench.stand(.trueFalse, in: .window)
        #expect(bench.after { bench.engine.pause(cause) } == (silent.contains(cause) ? " > paused" : "pause > paused"))
        #expect(bench.sounds.calls.contains("stop") && bench.vibration.felt.last == "stop")
        #expect(bench.state.pauseCause == cause)
        #expect(bench.state.showsExitCard == (cause == .back))
    }

    @Test func theExitCard() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .window)
        bench.engine.back()
        #expect(bench.state.showsExitCard && bench.state.number == 2 && bench.state.total == 3)
        bench.engine.resume()  // Keep studying
        #expect(!bench.state.showsExitCard && bench.state.phase == .question)
        bench.engine.back()
        #expect(bench.after { bench.engine.exit() } == " > idle")
        #expect(bench.keeper.events.suffix(2) == ["paused", "left"])
    }

    @Test func aSecondCauseWhilePausedChangesNothing() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .window)
        bench.engine.pause(.stemPress)
        #expect(bench.after { bench.engine.pause(.leftApp); bench.engine.back() } == " > paused")
        #expect(bench.state.pauseCause == .stemPress && !bench.state.showsExitCard)
        #expect(bench.keeper.events.filter { $0 == "paused" }.count == 1)
    }

    @Test func aPauseAtTheScopeQuestionAsksAgain() {
        let bench = Bench()
        let cards = Bench.cards(.trueFalse, .trueFalse)
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        bench.engine.pause(.leftApp)
        #expect(bench.state.phase == .paused && !bench.voice.isReading)
        #expect(bench.after { bench.engine.resume() }
            == "playAgain, say You missed 1 last time. Nod for only that one. Shake for the whole set. > askingScope")
        #expect(bench.keeper.events == [])
    }

    // MARK: The voice

    @Test(arguments: [SessionPhase.question, .option, .confirming])
    func aVoiceThatIOSCutsOffPauses(phase: SessionPhase) {
        let bench = Bench()
        bench.stand(.multipleChoice, in: phase)
        #expect(bench.after { bench.voice.cutOff() } == " > paused")
        #expect(bench.state.pauseCause == .voiceCut)
        bench.engine.pause(.headphonesLost)  // the real cause comes in a moment later
        #expect(bench.state.pauseCause == .headphonesLost)
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q2 > question")
    }

    @Test func lateReportsOfOldTextsDoNothing() {
        let bench = Bench()
        bench.stand(.multipleChoice, in: .question)
        bench.engine.stemPress(3)  // the same question, the same words
        #expect(bench.after { bench.voice.deliverLate() } == " > question")
        bench.engine.skip()
        #expect(bench.after { bench.voice.deliverLate() } == " > question")
        bench.engine.pause(.button)
        #expect(bench.after { bench.voice.deliverLate() } == " > paused")
        #expect(bench.state.pauseCause == .button)
    }

    // MARK: The source

    @Test func aMovementForAnotherQuestionIsDropped() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .question)
        let old = bench.state.question
        bench.engine.skip()
        bench.play(to: .window)
        #expect(bench.after { bench.head(.nod, question: old) } == " > window")
        #expect(bench.after { bench.head(.nod) } == "right(inARow: 1) > feedback")
    }

    @Test func everyPresentationHasANewId() {
        let bench = Bench()
        var ids: [UUID] = []
        func note() { ids.append(bench.state.question) }
        bench.stand(.trueFalse, in: .window); note()
        bench.head(.turnLeft); note()              // correction
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1); note()           // back where it was
        bench.engine.pause(.button)
        bench.engine.resume(); note()
        bench.engine.permissionBox(isOpen: true)
        bench.engine.permissionBox(isOpen: false); note()
        bench.engine.skip(); note()
        #expect(Set(ids).count == 6)
        bench.engine.stemPress(3)
        #expect(bench.state.question == ids[5])
    }

    @Test func modeSwitch() {
        let bench = Bench()
        bench.engine.mode = .airPods
        bench.stand(.trueFalse, in: .window)
        var old = bench.state.question
        bench.clock.advance(7)
        #expect(bench.after { bench.engine.mode = .camera } == "answerNow > window")
        #expect(bench.state.question != old)  // a half-done movement is dropped
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        #expect(bench.after { bench.engine.mode = .camera } == " > window")  // no switch
        bench.head(.nod, confidence: 0.1)
        #expect(bench.after { bench.engine.mode = .airPods } == "answerNow > window")  // the check is dropped
        #expect(bench.state.toConfirm == nil)
        bench.engine.stemPress(3)
        old = bench.state.question
        #expect(bench.after { bench.engine.mode = .manual } == " > question")  // it goes on reading
        #expect(bench.voice.isReading && bench.state.question != old)
        bench.engine.tapAnswer(0)
        #expect(bench.last.answers.map(\.mode) == [.airPods, .manual])
        #expect(bench.after { bench.engine.mode = .camera } == " > feedback")
    }

    @Test func theEightSecondsWaitForALiveInput() {
        let bench = Bench()
        bench.engine.inputIsLive = false
        bench.stand(.trueFalse, in: .window)
        #expect(bench.after { bench.clock.advance(60) } == " > window")
        bench.engine.inputIsLive = true
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        bench.engine.inputIsLive = false
        #expect(bench.after { bench.clock.advance(60) } == " > window")
        #expect(bench.after { bench.engine.tapAnswer(0) } == "right(inARow: 2) > feedback")
        bench.engine.inputIsLive = true  // must not start 8 s in feedback, or stop the way to the next card
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q3 > question")
        bench.engine.inputIsLive = false
        #expect(bench.after { bench.engine.skip() } == "setFinished > finished")
    }

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat], [SessionPhase.question, .option, .window, .confirming])
    func aPermissionBoxStartsTheQuestionAgain(kind: CardKind, phase: SessionPhase) {
        let bench = Bench()
        bench.stand(kind, in: phase)
        #expect(bench.after { bench.engine.permissionBox(isOpen: true) } == " > permissionBox")
        #expect(!bench.voice.isReading && bench.clock.running == 0)
        #expect(bench.vibration.felt.last == "stop" && bench.sounds.calls.last == "stop")
        #expect(bench.after { bench.engine.pause(.leftApp) } == " > permissionBox")  // it is not leaving the app
        #expect(bench.after { bench.engine.permissionBox(isOpen: false) } == "say Q2 > question")
        #expect(!bench.keeper.events.contains("paused"))
    }

    @Test func aCallDuringThePermissionBoxPauses() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .feedback)
        bench.engine.permissionBox(isOpen: true)
        bench.engine.pause(.interruption)
        #expect(bench.after { bench.engine.permissionBox(isOpen: false) } == " > paused")
        #expect(bench.after { bench.engine.resume() } == "playAgain, say Q3 > question")
    }

    // MARK: Confirming

    @Test(arguments: [(Strictness.relaxed, 0.1), (.normal, 0.2), (.strict, 0.3)])
    func theCutOff(strictness: Strictness, cutOff: Double) {
        for (confidence, phase) in [(cutOff - 0.01, SessionPhase.confirming), (cutOff, .feedback)] {
            let bench = Bench()
            bench.engine.strictness = strictness
            bench.stand(.trueFalse, in: .window)
            bench.head(.nod, confidence: confidence)
            #expect(bench.state.phase == phase)
        }
    }

    @Test func silenceWhileConfirming() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .confirming)
        #expect(bench.after { bench.clock.advance(20) } == " > confirming")  // the 8 s start when the words end
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(8) } == "say Q2 > question")
        #expect(bench.state.toConfirm == nil)
        bench.play(to: .confirming)
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(8) } == "pause > paused")
        #expect(bench.keeper.events == ["started", "right", "paused"])
    }
}
