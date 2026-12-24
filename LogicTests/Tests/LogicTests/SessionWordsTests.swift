import Foundation
import Testing
@testable import Logic

/// The words of a session, and what its buttons do.
@MainActor
struct SessionWordsTests {
    private func titles(_ bench: Bench) -> [String] { bench.state.page?.buttons.map(\.title) ?? [] }
    private func press(_ title: String, _ bench: Bench) throws {
        bench.engine.press(try #require(bench.state.page?.buttons.first { $0.title == title }).action)
    }

    // MARK: Pages

    @Test func wholeSetOrOnlyTheMissed() throws {
        let cards = Bench.cards(.trueFalse, .trueFalse, .trueFalse), missed: Set = [cards[0].id, cards[2].id]
        for (button, kind, total) in [("Only the 2 I missed", RoundKind.missedOnly, 2), ("The whole set", .wholeSet, 3)] {
            let bench = Bench()
            bench.engine.start(Bench.request(cards, missed: missed))
            #expect(bench.state.page?.title == "You missed 2 last time" && bench.state.page?.text == ["Biology, 3 cards"])
            try press(button, bench)
            #expect(bench.state.roundKind == kind && bench.state.total == total && bench.state.page == nil)
        }
        let bench = Bench()
        bench.engine.start(Bench.request(cards, missed: missed))
        bench.engine.pause(.leftApp)
        #expect(bench.state.page?.text == ["Biology"])  // no question 0
        try press("Keep going", bench)
        try press("Back", bench)
        #expect(bench.state.phase == .idle && bench.keeper.events == [])
    }

    @Test(arguments: [(CardKind.trueFalse, "true"), (.multipleChoice, "A"), (.thisOrThat, "R")])
    func didYouMean(kind: CardKind, answer: String) throws {
        let bench = Bench()
        bench.stand(kind, in: .confirming)
        #expect(bench.state.page?.title == "Did you mean \(answer)?")
        #expect(titles(bench) == ["Yes, \(answer)", "No, try again"])
        try press("No, try again", bench)
        #expect(bench.state.phase == .window)
        bench.head(kind == .thisOrThat ? .leanRight : .nod, confidence: 0.1)
        try press("Yes, \(answer)", bench)
        #expect(bench.state.phase == .feedback)
    }

    @Test func pausedAndTheExitCard() throws {
        let bench = Bench()
        bench.stand(.trueFalse, in: .paused)
        #expect(bench.state.page?.title == "Paused" && bench.state.page?.text == ["Biology, question 2 of 3"])
        try press("Keep going", bench)
        #expect(bench.state.phase == .question)
        bench.engine.back()
        #expect(bench.state.page?.title == "Are you sure you want to exit?")
        #expect(bench.state.page?.text == ["Biology, question 2 of 3", "Your place is saved, so you can continue later."])
        try press("Keep studying", bench)
        #expect(bench.state.phase == .question)
        bench.engine.back()
        try press("Exit", bench)
        #expect(bench.state.phase == .idle && bench.keeper.events.last == "left")

        bench.engine.start(Bench.request(Bench.cards(.trueFalse), kind: .picked))
        bench.engine.back()
        #expect(bench.state.page?.text.last == "Your answers are saved.")
    }

    /// The round is saved as finished with its last answer, so there is no place to continue from.
    @Test func theExitCardAfterTheLastAnswer() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse)
        bench.engine.tapAnswer(0)
        bench.engine.back()
        #expect(bench.state.page?.text.last == "Your place is saved, so you can continue later.")
        bench.engine.resume()
        bench.engine.tapAnswer(0)
        bench.engine.back()
        #expect(bench.state.page?.text == ["Biology, question 2 of 2", "Your answers are saved."])
    }

    @Test func setFinished() throws {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse, .trueFalse)
        bench.engine.tapAnswer(0); bench.clock.advance(1.1)
        bench.engine.tapAnswer(1); bench.clock.advance(1.1)
        bench.engine.skip()
        #expect(bench.state.page?.title == "Set finished")
        #expect(bench.state.page?.text == ["Biology", "33%", "1 of 3 right", "1 wrong, 1 skipped"])
        #expect(titles(bench) == ["Study 2 missed", "Done"])
        bench.keeper.next = Bench.request(Bench.cards(.trueFalse), kind: .missedOnly)
        try press("Study 2 missed", bench)
        bench.engine.tapAnswer(0); bench.clock.advance(1.1)
        #expect(titles(bench) == ["Study again", "Done"])
        try press("Study again", bench)
        #expect(bench.keeper.askedForMissed == [true, false])
        bench.engine.tapAnswer(0); bench.clock.advance(1.1)
        try press("Done", bench)
        #expect(bench.state.phase == .idle && bench.state.page == nil)
    }

    // MARK: The question

    @Test func marksOnTheAnswers() {
        let bench = Bench()
        bench.start(.multipleChoice, .thisOrThat)
        func marks() -> [AnswerMark?] { bench.state.answers.indices.map(bench.state.mark(ofAnswer:)) }
        #expect(marks() == [nil, nil, nil])
        bench.voice.finish()
        #expect(marks() == [.reading, nil, nil])
        bench.voice.finish()
        #expect(marks() == [.current, nil, nil])
        bench.finger(.turnRight)
        #expect(marks() == [nil, .reading, nil])
        bench.engine.tapAnswer(2)
        #expect(marks() == [nil, nil, .wrong])  // B was right, and nothing says so
        #expect(bench.state.title(ofAnswer: 0) == "A")
        bench.clock.advance(1.1)
        #expect(bench.state.title(ofAnswer: 0) == "Left: L" && bench.state.title(ofAnswer: 1) == "Right: R")
        bench.engine.tapAnswer(1)
        #expect(marks() == [nil, .right])
    }

    @Test func hintsOnlyForWhatCountsNow() {
        let bench = Bench()
        bench.start(.multipleChoice, .trueFalse, .thisOrThat)
        #expect(!bench.state.hint.contains("pick"))  // no answer to pick yet
        bench.voice.finish()
        #expect(bench.state.hint == "Right: next answer. Left: the one before. Down and hold: repeat. Down and let go: pick.")
        bench.engine.tapAnswer(1)
        #expect(bench.state.hint == "")
        bench.clock.advance(1.1)
        #expect(bench.state.hint == "Down and let go: true. Left and right: false. Down and hold: repeat.")
        bench.engine.pause(.button)
        #expect(bench.state.hint == "")
        bench.engine.resume()
        bench.engine.skip()
        #expect(bench.state.hint == "Left or right: pick that side. Down and hold: repeat.")
    }

    @Test func onlyMovementsOfThisQuestionCount() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse)
        func event(_ gesture: Gesture, touch: Bool = true, question: UUID? = nil) -> GestureEvent {
            GestureEvent(gesture: gesture, confidence: 1, start: 0, end: 1, fromTouch: touch, question: question ?? bench.state.question)
        }
        #expect(bench.state.counts(event(.nod)) && !bench.state.counts(event(.nod, touch: false)))
        #expect(!bench.state.counts(event(.turnRight)) && !bench.state.counts(event(.turnLeft)) && !bench.state.counts(event(.nod, question: UUID())))
        bench.engine.tapAnswer(0)
        #expect(!bench.state.counts(event(.nod)))
    }

    /// Nothing to pick yet, so no "Yes" may show above the head.
    @Test func aNodBeforeTheFirstOptionIsNoMovement() {
        let bench = Bench()
        bench.start(.multipleChoice)
        func nod(touch: Bool = true) -> Bool {
            bench.state.counts(GestureEvent(gesture: .nod, confidence: 1, start: 0, end: 1, fromTouch: touch, question: bench.state.question))
        }
        #expect(!nod() && bench.state.finger == [.turnLeft, .turnRight, .headDown])
        bench.voice.finish()  // the first option starts
        #expect(nod() && nod(touch: false))
        bench.finger(.headDown)  // the question again. The option it stood on can still be picked
        #expect(bench.state.phase == .question && nod())
    }

    @Test func theScreenStaysOnOnlyWhileSomethingIsAsked() {
        for phase in [SessionPhase.question, .option, .window, .confirming, .feedback, .paused] {
            let bench = Bench()
            #expect(!bench.state.keepsScreenOn)
            bench.stand(.multipleChoice, in: phase)
            #expect(bench.state.keepsScreenOn == (phase != .paused))
        }
        let bench = Bench()
        let cards = Bench.cards(.trueFalse)
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        #expect(bench.state.phase == .askingScope && bench.state.keepsScreenOn)
        bench.engine.chooseScope(onlyMissed: false)
        bench.engine.skip()
        #expect(bench.state.phase == .finished && !bench.state.keepsScreenOn)
    }

    // MARK: Start

    @Test func startOrContinue() {
        let cards = Bench.cards(.trueFalse, .flashcard, .multipleChoice, .thisOrThat)
        #expect(Bench.request(cards).startWords == "Start, 3 cards")  // no flashcards yet
        let bench = Bench()
        bench.engine.start(Bench.request(cards))
        bench.engine.skip()
        let round = bench.last
        var place = Place(set: UUID(), kind: .wholeSet, queue: round.queue, position: round.position, answers: round.answers,
                          activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
        let request = Bench.request(cards, place: place)
        #expect(request.startWords == "Continue, question 2 of 3")
        let again = Bench()
        again.engine.start(request)
        #expect(again.state.whereItIs == "Biology, question 2 of 3")  // the button did not lie
        place.position = place.queue.count
        #expect(Bench.request(cards, place: place).startWords == "Continue")
    }
}
