import Foundation
import Testing
@testable import Logic

/// The cards on Study, with the real engine, card picker, keeper and files.
@MainActor
struct CardStackTests {
    private let folder: TestFolder, clock = FakeClock(), app: StudyBench
    private let set = testSet("Biology", cards: 5)
    private var ids: [UUID] { self.set.cards.map(\.id) }

    init() throws {
        folder = try TestFolder()
        app = StudyBench(folder, [set, testSet("History")], clock)
    }
    /// What opening Study does.
    private func stack(_ app: StudyBench? = nil) -> CardStack {
        let app = app ?? self.app
        return CardStack(app.keeper.flipRound(of: set.id), keeper: app.keeper, clock: clock, picker: CardPicker(random: RepeatingRandom(state: 3)))
    }
    private func swipe(_ stack: CardStack, _ times: Int) {
        for _ in 0..<times {
            clock.advance(2)
            stack.swipe()
        }
    }
    private func number(_ stack: CardStack) -> Int? { stack.cards.first?.number }

    // MARK: What shows

    @Test func theCardOnTopAndTwoBehind() throws {
        let stack = stack()
        #expect(stack.cards.map(\.id) == Array(ids.prefix(3)) && stack.cards.map(\.numberWords) == ["Card 1 of 5", "Card 2 of 5", "Card 3 of 5"])
        #expect(stack.cards[0].words == CardWords(set.cards[0], shownAnswers: []) && !stack.isFlipped)
        var changes = 0
        stack.onChange = { changes += 1 }
        stack.tap()
        #expect(stack.isFlipped)
        stack.tap()
        #expect(!stack.isFlipped)
        stack.tap()
        stack.swipe()
        #expect(!stack.isFlipped && stack.cards.map(\.number) == [2, 3, 4] && changes == 4)
        swipe(stack, 3)
        #expect(stack.cards.map(\.number) == [5])
    }

    @Test func missedCardsAreMarked() throws {
        try app.press(set)
        app.tap(false)
        while app.engine.state.phase != .finished { app.tap(true) }
        app.engine.exit()
        let stack = stack()
        var missed: [UUID] = []
        for _ in ids {
            missed += stack.cards.prefix(1).filter(\.wasMissed).map(\.id)
            swipe(stack, 1)
        }
        #expect(missed == [ids[0]])  // each card was on top once
    }

    @Test func nothingToFlip() {
        app.store.sets[0].cards = []
        for empty in [stack(), CardStack(nil, keeper: app.keeper, clock: clock)] {
            empty.tap()
            empty.swipe()
            empty.left()
            #expect(empty.cards.isEmpty && !empty.isFlipped)
        }
        #expect(app.store.sessions.isEmpty && app.store.progress.places.isEmpty && app.store.appState.currentSet == nil)
    }

    // MARK: With the questions

    @Test func flipSomeThenContinueInTheQuestions() throws {
        let stack = stack()
        swipe(stack, 2)
        stack.left()
        #expect(app.keeper.progress(of: set.id)?.words == "Card 3 of 5" && app.keeper.progress(of: set.id)?.button == "Continue")
        try app.press(set)
        #expect(app.engine.state.phase == .question && app.engine.state.number == 3 && app.engine.state.card?.id == ids[2])
        #expect(app.engine.state.bar == [nil, nil, nil, nil, nil])
        app.tap(true, true, false)
        // Cards that were passed are not in the score, and not missed.
        #expect(app.engine.state.score?.total == 3 && app.engine.state.score?.missed == [ids[4]])
        #expect(Set(app.store.progress.cards.keys) == Set(ids[2...]))
        #expect(app.store.sessions.map(\.kind) == [.flipping, .wholeSet] && app.store.sessions.map(\.finished) == [false, true])
    }

    /// SwiftUI can tell Study that it closes only after the questions have started. That must not cost an answer.
    @Test func leftComesAfterTheQuestionsStarted() throws {
        let stack = stack()
        swipe(stack, 1)
        try app.press(set)
        stack.left()
        app.tap(false, true)
        app.engine.exit()
        #expect(app.store.sessions.map(\.kind) == [.flipping, .wholeSet])
        #expect(app.store.sessions.last?.answers.map(\.result) == [.wrong, .right])
        #expect(app.place(set)?.answers.map(\.result) == [.wrong, .right])
    }

    @Test func leftComesAfterTheStartAndTheNextAnswerIsTheLast() throws {
        let stack = stack()
        swipe(stack, 4)
        try app.press(set)
        stack.left()
        app.tap(false)
        #expect(app.store.sessions.map(\.finished) == [false, true])
        #expect(app.store.sessions.last?.answers.map(\.result) == [.wrong])
        #expect(app.store.progress.cards[ids[4]]?.missed == true && app.streak() == 1)
    }

    @Test func halfwayThroughTheQuestionsThenFlip() throws {
        try app.press(set)
        app.tap(true, false)
        app.engine.exit()
        let stack = stack()
        #expect(number(stack) == 3)
        swipe(stack, 1)
        stack.left()
        #expect(app.place(set)?.answers.map(\.result) == [.right, .wrong])
        #expect(app.store.progress.cards[ids[1]]?.difficulty == 0.5)  // the round is still open
        try app.press(set)
        #expect(app.engine.state.number == 4 && app.engine.state.bar == [.right, .wrong, nil, nil, nil])
        app.tap(true, true)
        #expect(app.engine.state.score?.total == 4 && app.store.progress.cards[ids[1]]?.difficulty == 0.75)
        #expect(app.store.sessions.map(\.answers.count) == [2, 0, 2])
    }

    @Test func halfwayThroughTheQuestionsThenFlipToTheEnd() throws {
        try app.press(set)
        app.tap(false, true)
        app.engine.exit()
        let stack = stack()
        swipe(stack, 3)
        #expect(app.store.progress.places.isEmpty && app.streak() == 1)
        #expect(app.store.progress.cards[ids[0]]?.difficulty == 0.75 && app.store.progress.cards.count == 2)
        #expect(stack.cards.first?.number == 1 && app.keeper.progress(of: set.id)?.missed == [ids[0]])
        // The answers are counted, so they do not come along into the next round.
        swipe(stack, 1)
        #expect(app.place(set)?.answers.isEmpty == true && app.store.progress.cards[ids[0]]?.difficulty == 0.75)
    }

    // MARK: Through the whole set

    @Test func throughTheWholeSet() throws {
        let stack = stack()
        swipe(stack, 5)
        #expect(app.store.sessions.count == 1 && app.streak() == 1)
        let record = try #require(app.store.sessions.first)
        #expect(record.finished && record.kind == .flipping && record.answers.isEmpty && record.activeSeconds == 8)
        #expect(app.store.progress.places.isEmpty && app.store.progress.cards.isEmpty)
        #expect(app.keeper.progress(of: set.id)?.rowWords == "5 of 5 done" && app.keeper.progress(of: set.id)?.words == "Card 1 of 5")
        // A new round waits, but nothing of it is saved before it is touched.
        #expect(stack.cards.map(\.number) == [1, 2, 3])
        stack.left()
        #expect(app.store.sessions.count == 1 && app.store.progress.places.isEmpty)
        swipe(stack, 1)
        #expect(app.store.sessions.count == 2 && app.store.sessions[1].id != record.id && app.place(set)?.position == 1)
    }

    /// On from the last card without leaving: the finished sitting stays as it is, and the swipe is saved in a new one.
    @Test func aSwipeAfterTheLastCard() {
        let stack = stack()
        swipe(stack, 6)
        #expect(number(stack) == 2 && app.place(set)?.position == 1)
        #expect(app.store.sessions.map(\.finished) == [true, false] && app.store.sessions.map(\.activeSeconds) == [8, 0])
        #expect(app.streak() == 1)
    }

    @Test func overMidnight() throws {
        let toMidnight = StudyBench.utc.startOfDay(for: app.keeper.date()).addingTimeInterval(86_400).timeIntervalSince(app.keeper.date())
        clock.advance(toMidnight - 5)
        let stack = stack()
        swipe(stack, 5)
        let record = try #require(app.store.sessions.first)
        #expect(record.finished && record.finishedDay != nil && record.finishedDay != record.day)
        #expect(app.streak() == 1)
    }

    // MARK: Sittings and time

    @Test func onlyTurningCardsKeepsTheTimeAndNothingElse() throws {
        let stack = stack()
        stack.tap()
        clock.advance(10)
        stack.tap()
        clock.advance(100)
        stack.left()
        stack.left()
        #expect(app.store.sessions.map(\.activeSeconds) == [40] && app.store.sessions.map(\.finished) == [false])
        #expect(app.store.progress.places.isEmpty && app.streak() == 0)
        #expect(app.keeper.progress(of: set.id)?.words == "New, 5 cards" && app.keeper.progress(of: set.id)?.rowWords == "New")
        #expect(app.store.appState.currentSet == set.id && app.store.sets[0].lastStudied != nil)
    }

    @Test func onlyTurningCardsKeepsTheQuestionAboutTheMissed() throws {
        try app.press(set)
        app.tap(false)
        while app.engine.state.phase != .finished { app.tap(true) }
        app.engine.exit()
        let stack = stack()
        stack.tap()
        clock.advance(5)
        stack.left()
        try app.press(set)
        #expect(app.engine.state.phase == .askingScope && app.engine.state.missedCount == 1)
    }

    @Test func leavingAndComingBackIsANewSitting() throws {
        let stack = stack()
        swipe(stack, 2)
        clock.advance(4)
        stack.left()
        clock.advance(1_000)
        swipe(stack, 1)
        clock.advance(3)
        stack.left()
        #expect(app.store.sessions.map(\.activeSeconds) == [6, 3])
        #expect(app.place(set)?.position == 3 && app.place(set)?.activeSeconds == 9)
        // The app is opened again.
        let again = StudyBench(folder, [], clock), later = self.stack(again)
        #expect(number(later) == 4)
        swipe(later, 2)
        #expect(again.store.sessions.map(\.finished) == [false, false, true])
    }

    /// iOS closes the app without a goodbye: at most the time since the last touch is lost.
    @Test func closedWithoutAGoodbye() {
        let stack = stack()
        swipe(stack, 3)
        clock.advance(3)
        stack.tap()
        let again = StudyBench(folder, [], clock)
        #expect(again.place(set)?.position == 3 && again.store.sessions.map(\.activeSeconds) == [7])
    }

    // MARK: Beside other things

    @Test func anOpenMissedRoundBesideTheWholeOne() throws {
        try app.press(set)
        app.tap(false, false)
        app.engine.exit()
        app.engine.start(try #require(app.keeper.newRound(of: set.id)))
        app.engine.chooseScope(onlyMissed: true)
        app.engine.exit()
        let stack = stack()
        #expect(number(stack) == 3 && stack.cards.first?.total == 5)  // never only the missed
        #expect(app.keeper.progress(of: set.id)?.words == "Card 1 of 2")
        stack.tap()
        #expect(app.keeper.progress(of: set.id)?.words == "Card 1 of 2")  // turning a card changes nothing
        swipe(stack, 1)
        #expect(app.keeper.progress(of: set.id)?.words == "Card 4 of 5")  // the newest place
        swipe(stack, 2)
        // The whole set is through, and the round of the missed is still there.
        #expect(app.store.progress.places.map(\.kind) == [.missedOnly])
        #expect(app.keeper.progress(of: set.id)?.words == "Card 1 of 2" && app.keeper.progress(of: set.id)?.rowWords == "5 of 5 done")
    }

    @Test func aResetWhileTheStackWasAway() throws {
        try app.press(set)
        app.tap(false, true)
        app.engine.exit()
        let old = stack()
        swipe(old, 1)
        old.left()
        app.store.resetStats()
        let stack = stack()
        #expect(number(stack) == 1 && stack.cards.map(\.id) == Array(ids.prefix(3)) && !stack.cards.contains(where: \.wasMissed))
        swipe(stack, 1)
        #expect(app.place(set)?.answers.isEmpty == true && app.store.progress.cards.isEmpty && app.store.sessions.count == 1)
    }

    @Test func deletedAndEditedCards() throws {
        let old = stack()
        swipe(old, 2)
        old.left()
        app.store.sets[0].cards[4].prompt = "Edited"
        app.store.sets[0].cards.remove(at: 3)
        app.store.sets[0].cards.remove(at: 0)
        let stack = stack()
        #expect(stack.cards.map(\.numberWords) == ["Card 2 of 3", "Card 3 of 3"] && stack.cards[1].words.front == "Edited True or false?")
        swipe(stack, 2)
        #expect(app.store.sessions.last?.finished == true && stack.cards.first?.total == 3)
    }

    /// The set is deleted while its cards are still on screen: nothing crashes, and no place comes back.
    @Test func theSetIsDeletedUnderTheStack() {
        let stack = stack()
        swipe(stack, 1)
        app.store.sets.removeFirst()
        swipe(stack, 4)
        #expect(app.store.progress.places.isEmpty && stack.cards.isEmpty && app.keeper.flipRound(of: set.id) == nil)
    }

    /// Each touch is told to the saving in the order it expects.
    @Test func whatIsHandedOver() {
        let keeper = FakeKeeper()
        let stack = CardStack(Bench.request(Bench.cards(.trueFalse, .thisOrThat)), keeper: keeper, clock: clock, picker: FakePicker())
        stack.tap()
        stack.swipe()
        stack.swipe()
        #expect(keeper.events == ["started", "paused", "moved", "moved", "finished"])
        #expect(keeper.rounds.allSatisfy { $0.kind == .flipping } && Set(keeper.rounds.map(\.session)).count == 1)
        #expect(keeper.askedForMissed == [false] && stack.cards.isEmpty)
    }

    /// Random touches, questions and closings: the place and the stack always agree.
    @Test func randomTouches() throws {
        var random = RepeatingRandom(state: 11), finished = 0
        var app = app, stack = stack()
        for step in 0..<400 {
            clock.advance(Double.random(in: 0...40, using: &random))
            switch Int.random(in: 0...9, using: &random) {
            case 0...1: stack.tap()
            case 2...6: stack.swipe()
            case 7: stack.left()
            case 8:
                stack.left()
                app = StudyBench(folder, [], clock)
                stack = self.stack(app)
            default:
                stack.left()
                try app.press(set)
                if app.engine.state.phase == .askingScope { app.engine.chooseScope(onlyMissed: Bool.random(using: &random)) }
                app.tap(Bool.random(using: &random), Bool.random(using: &random))
                app.engine.exit()
                stack = self.stack(app)
            }
            let round = app.keeper.flipRound(of: set.id), top = try #require(stack.cards.first)
            if let place = round?.place {
                #expect(place.queue.dropFirst(place.position).first { !$0.isPractice }?.card == top.id, "step \(step)")
                #expect(Set(place.answers.map(\.card)).count == place.answers.count)
            } else {
                #expect(top.number == 1, "step \(step)")
            }
            #expect(app.store.progress.places.count <= 2)
            #expect(Set(app.store.sessions.map(\.id)).count == app.store.sessions.count)
            #expect(app.store.sessions.allSatisfy { $0.kind != .flipping || $0.answers.isEmpty })
            finished = app.store.sessions.filter(\.finished).count
        }
        #expect(finished > 10)
    }
}
