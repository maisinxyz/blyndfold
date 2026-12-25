import Foundation
import Testing
@testable import Logic

/// Four mistakes of the session that only show once Study and Stats exist (work/reports/26-cloud-check.md).
@MainActor
struct BeforeTabsTests {
    private let set = testSet("Biology", cards: 4)

    // MARK: The round after a missed round

    @Test func afterTheMissedAnOpenWholeSetGoesOn() throws {
        let folder = try TestFolder(), app = StudyBench(folder, [set], FakeClock())
        try app.press(set)
        app.tap(false, false)
        app.engine.exit()
        // Study always continues, but a round of only the missed can still open beside it.
        app.engine.start(try #require(app.keeper.newRound(of: set.id)))
        app.engine.chooseScope(onlyMissed: true)
        app.tap(true, true)
        #expect(app.engine.state.phase == .finished)
        app.engine.studyAgain()
        #expect(app.engine.state.phase == .question && app.engine.state.number == 3 && app.engine.state.roundKind == .wholeSet)
        #expect(app.engine.state.bar == [.wrong, .wrong, nil, nil])
        #expect(app.store.progress.places.map(\.kind) == [.wholeSet] && app.place(set)?.answers.count == 2)
    }

    @Test func afterTheMissedWithNothingOpenTheWholeSetStartsAgain() throws {
        let folder = try TestFolder(), app = StudyBench(folder, [set], FakeClock())
        try app.press(set)
        app.tap(false, true, true, true)
        app.engine.studyMissed()
        app.tap(true)
        app.engine.studyAgain()
        #expect(app.engine.state.number == 1 && app.engine.state.total == 4 && app.engine.state.roundKind == .wholeSet)
    }

    // MARK: Only the missed, before the set was ever finished

    @Test(arguments: [1, 2, 3, 4, 5] as [UInt64])
    func onlyTheMissedSpreadsHardCards(random: UInt64) throws {
        let cards = testSet("Set", cards: 5).cards, hard = Set(cards.prefix(3).map(\.id))
        let bench = Bench(picker: CardPicker(random: RepeatingRandom(state: random)))
        var request = Bench.request(cards, missed: Set(cards.map(\.id)))
        request.difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, hard.contains($0.id) ? 0.75 : 0.6) })
        bench.engine.start(request)
        bench.engine.chooseScope(onlyMissed: true)
        let order = bench.last.queue.map { hard.contains($0.card) }
        // Three in a row only at the end, when no easier one is left.
        #expect(!(0...1).contains { order[$0..<($0 + 3)] == [true, true, true] })
    }

    // MARK: The exit card, both ways round

    private func open(_ answered: [Bool], at position: Int) -> Bench {
        let bench = Bench(), cards = Bench.cards(.trueFalse, .trueFalse)
        let answers = zip(cards, answered).filter(\.1).map { AnswerRecord(card: $0.0.id, result: .right, seconds: 1, peeled: false, mode: .manual) }
        let place = Place(set: UUID(), kind: .wholeSet, queue: cards.map(FakePicker.entry), position: position, answers: answers,
                          activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
        bench.engine.start(Bench.request(cards, place: place))
        return bench
    }

    @Test func aRoundThatEndsWithACardFlippedPastHasNoPlace() {
        let bench = open([false, false], at: 1)
        bench.engine.tapAnswer(0)
        bench.engine.back()
        #expect(bench.state.page?.text.last == "Your answers are saved.")
    }

    @Test func flippedBackWithEveryCardAnsweredThePlaceIsSaved() {
        let bench = open([true, true], at: 0)
        bench.engine.back()
        #expect(bench.state.page?.text == ["Biology, question 1 of 2", "Your place is saved, so you can continue later."])
    }

    /// A tap on the stack is no answer and no swipe, so a set with nothing open stays as it is. Only the time is kept.
    @Test func onlyTurningACardOpensNoRound() throws {
        let folder = try TestFolder(), app = StudyBench(folder, [set], FakeClock())
        var round = RoundSnapshot(session: UUID(), set: set.id, kind: .flipping, queue: set.cards.map(FakePicker.entry), position: 0,
                                  answers: [], roundSeconds: 0, sessionSeconds: 0)
        app.keeper.keep(round, because: .started)
        #expect(app.store.progress.places.isEmpty && app.store.sessions.isEmpty)
        round.sessionSeconds = 4
        app.keeper.keep(round, because: .paused)
        #expect(app.store.progress.places.isEmpty && app.store.sessions.map(\.activeSeconds) == [4])
        round.position = 1
        app.keeper.keep(round, because: .moved)
        app.keeper.keep(round, because: .left)
        #expect(app.place(set)?.position == 1)
    }
}
