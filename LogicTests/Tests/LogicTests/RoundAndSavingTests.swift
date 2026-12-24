import Foundation
import Testing
@testable import Logic

/// Where a round meets the saving: the real engine, card picker, keeper and files. Only time, voice and sounds are fake.
@MainActor
struct RoundAndSavingTests {
    /// The app as it is between opening and closing. Dropping it is iOS closing the app without a goodbye.
    @MainActor
    private final class App {
        let store: Store, keeper: SessionKeeper, engine: SessionEngine, clock: FakeClock

        init(_ folder: TestFolder, _ sets: [StudySet], _ clock: FakeClock) {
            self.clock = clock
            let log = OutputLog(), utc = TimeZone(identifier: "UTC")!
            store = Store(folder: folder.url, starterSets: sets)
            keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = utc
                return calendar
            })
            engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: keeper)
        }

        func start(_ request: RoundRequest?) throws { engine.start(try #require(request)) }

        /// Thinks for 5 seconds, then taps. The next question comes 1.1 seconds later. True is always right here.
        func tap(_ isRight: Bool) {
            clock.advance(5)
            engine.tapAnswer(isRight ? 0 : 1)
            clock.advance(1.1)
        }
        /// Taps by card, and gets every practice right, until the round is over.
        func finish(wrong: Set<UUID> = []) throws {
            for _ in 0..<100 where engine.state.phase != .finished {
                let card = try #require(engine.state.card).id
                tap(engine.state.isPractice || !wrong.contains(card))
            }
            #expect(engine.state.phase == .finished)
        }
        func previous() {
            engine.movement(GestureEvent(gesture: .turnLeft, confidence: 1, start: clock.now, end: clock.now, fromTouch: true,
                                         question: engine.state.question))
        }
    }

    private let folder: TestFolder
    private let clock = FakeClock()
    private let small = testSet("Biology", cards: 4)    // too short for practice
    private let large = testSet("History", cards: 8)

    init() throws { folder = try TestFolder() }
    private func open() -> App { App(folder, [small, large], clock) }

    private func isClose(_ a: Double?, _ b: Double) -> Bool { a.map { abs($0 - b) < 1e-6 } ?? false }
    private func missed(_ store: Store) -> Set<UUID> { Set(store.progress.cards.filter { $0.value.missed }.keys) }

    @Test func aCorrectionAfterContinue() throws {
        do {
            let app = open()
            try app.start(app.keeper.newRound(of: small.id))
            app.tap(true)
            app.tap(false)
            app.engine.exit()
        }
        do {
            let app = open()
            try app.start(app.keeper.continueRound(of: small.id))
            app.previous()
            #expect(app.engine.state.card?.id == small.cards[1].id)
            app.tap(true)
            #expect(app.engine.state.card?.id == small.cards[2].id)
            // Closed here: this sitting has only the correction, and its time counts.
        }
        let app = open()
        #expect(app.store.sessions.map { $0.answers.map(\.result) } == [[.right, .right], []])
        #expect(app.store.sessions[0].answers.map(\.corrected) == [false, true])
        #expect(isClose(app.store.sessions[1].activeSeconds, 5))
        try app.start(app.keeper.continueRound(of: small.id))
        try app.finish()
        #expect(app.engine.state.score?.right == 4)
        #expect(missed(app.store).isEmpty)
        #expect(isClose(app.store.progress.cards[small.cards[1].id]?.difficulty, 0.35))
    }

    @Test func aSittingWithOnlyPractice() throws {
        let first = open()
        try first.start(first.keeper.newRound(of: large.id))
        first.tap(false)
        while !first.engine.state.isPractice { first.tap(true) }
        first.engine.exit()
        let app = open()
        try app.start(app.keeper.continueRound(of: large.id))
        #expect(app.engine.state.isPractice)
        app.tap(true)
        app.engine.exit()
        #expect(app.store.sessions.count == 2)
        #expect(app.store.sessions.last?.answers.isEmpty == true)
        #expect(isClose(app.store.sessions.last?.activeSeconds, 6.1))
        #expect(missed(app.store) == [large.cards[0].id])
    }

    @Test func listeningAndLeavingIsNoSession() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: small.id))
        clock.advance(4)
        app.engine.exit()
        #expect(app.store.sessions.isEmpty)
    }

    @Test func aPickedRoundClosedWithoutAGoodbye() throws {
        let cards = [small.cards[0].id, small.cards[1].id, large.cards[2].id]
        var wrong = Set<UUID>()
        do {
            let app = open()
            try app.start(app.keeper.pickedRound(of: Set(cards)))
            for _ in 0..<2 {
                wrong.insert(try #require(app.engine.state.card).id)
                app.tap(false)
            }
            // The second answer is corrected, so it must count as right only.
            app.previous()
            wrong.remove(try #require(app.engine.state.card).id)
            app.tap(true)
            app.engine.pause(.leftApp)
        }
        let app = open()
        #expect(app.store.progress.places.isEmpty)
        #expect(wrong.count == 1 && missed(app.store) == wrong)
        #expect(app.store.progress.cards.values.map(\.difficulty).sorted().map { Int(($0 * 100).rounded()) } == [35, 75])
        #expect(app.store.sessions.map(\.answers.count) == [2] && app.store.sessions.filter(\.finished).map(\.id).isEmpty)
    }

    @Test func flippingBackThenContinue() throws {
        let first = open()
        try first.start(first.keeper.newRound(of: small.id))
        (0..<3).forEach { _ in first.tap(false) }
        first.engine.exit()
        let app = open()
        for _ in 0..<5 { app.store.progress.places[0] = app.store.progress.places[0].flipped(forward: false) }
        try app.start(app.keeper.continueRound(of: small.id))
        #expect(app.engine.state.number == 1)
        (0..<3).forEach { _ in app.tap(true) }
        app.engine.exit()
        #expect(app.store.sessions.count == 2)
        #expect(isClose(app.store.sessions.last?.activeSeconds, 18.3))
        try app.start(app.keeper.continueRound(of: small.id))
        #expect(app.engine.state.number == 4)
        try app.finish()
        #expect(app.store.progress.places.isEmpty)
        #expect(app.store.progress.cards.count == 4)
        // The first tries stay, although the same three were right after flipping back.
        #expect(app.engine.state.score?.wrong == 3 && app.engine.state.score?.right == 1)
        #expect(app.store.sessions.map { $0.answers.map(\.result) } == [[.wrong, .wrong, .wrong], [], [.right]])
        #expect(missed(app.store) == Set(small.cards.prefix(3).map(\.id)))
    }

    @Test func aPickedRoundInTheMiddleOfAnOpenOne() throws {
        let app = open(), first = small.cards[0].id, second = small.cards[1].id
        try app.start(app.keeper.newRound(of: small.id))
        app.tap(false)
        app.tap(true)
        app.engine.exit()
        try app.start(app.keeper.pickedRound(of: [first, second]))
        try app.finish(wrong: [second])
        app.engine.exit()
        #expect(app.store.progress.places.count == 1)  // the open round is still there
        try app.start(app.keeper.continueRound(of: small.id))
        #expect(app.engine.state.number == 3)
        try app.finish()
        #expect(app.engine.state.score?.missed == [first])  // Set finished shows this round as it was
        #expect(missed(app.store) == [second])              // the list knows the newest answers
        #expect(isClose(app.store.progress.cards[first]?.difficulty, 0.6))
    }

    /// The first time through a set keeps its order, also when a picked round already made cards hard.
    @Test func theFirstTimeThroughStaysInSetOrder() throws {
        let ids = large.cards.map(\.id), hard = Set(ids[1...5])
        do {
            let app = open()
            try app.start(app.keeper.pickedRound(of: hard))
            try app.finish(wrong: hard)
            app.engine.exit()
            try app.start(app.keeper.newRound(of: large.id))
            app.engine.chooseScope(onlyMissed: false)
            app.tap(false)
            app.engine.exit()
        }
        let app = open()
        let request = try #require(app.keeper.continueRound(of: large.id))
        #expect(request.inSetOrder && request.difficulty.values.contains { $0 > 0.6 })
        app.engine.start(request)
        app.tap(false)
        #expect(app.store.progress.places[0].queue.filter { !$0.isPractice }.map(\.card) == ids)
        try app.finish()
        #expect(app.store.sessions.suffix(2).flatMap(\.answers).map(\.card) == ids)
        #expect(app.keeper.newRound(of: large.id)?.inSetOrder == false)
    }

    @Test func aNewRoundInsteadOfContinue() throws {
        let app = open(), wrong = Set(small.cards.prefix(2).map(\.id))
        try app.start(app.keeper.newRound(of: small.id))
        app.tap(false)
        app.tap(false)
        app.engine.exit()
        try app.start(app.keeper.newRound(of: small.id))
        #expect(app.engine.state.phase == .askingScope && app.engine.state.missedCount == 2)
        app.engine.chooseScope(onlyMissed: false)
        // The app closes before the first answer.
        let again = open()
        #expect(missed(again.store) == wrong)
        #expect(wrong.allSatisfy { again.store.progress.cards[$0]?.difficulty == 0.75 })
        try again.start(again.keeper.continueRound(of: small.id))
        #expect(again.engine.state.number == 1)
        try again.finish()
        #expect(missed(again.store).isEmpty)
        #expect(wrong.allSatisfy { isClose(again.store.progress.cards[$0]?.difficulty, 0.6) })
    }

    /// Every card that was left lost its second answer, or is a flashcard with an empty side: no Continue, no finished round, no streak day.
    @Test(arguments: [0, 2])
    func theRestOfAnOpenRoundCannotBeAsked(answered: Int) throws {
        let app = open()
        app.store.sets[0].cards[2].kind = .thisOrThat
        app.store.sets[0].cards[2].wrong = ["false"]
        app.store.sets[0].cards[3].kind = .flashcard
        app.store.sets[0].cards[3].answer = " "
        try app.start(app.keeper.newRound(of: small.id))
        (0..<answered).forEach { _ in app.tap(false) }
        app.engine.exit()
        for index in answered..<3 {
            app.store.sets[0].cards[index].kind = .thisOrThat
            app.store.sets[0].cards[index].wrong = []
        }
        #expect(app.keeper.continueRound(of: small.id) == nil)
        try app.start(app.keeper.newRound(of: small.id))
        #expect(app.store.sessions.filter(\.finished).map(\.id).isEmpty)
        #expect(app.engine.state.missedCount == answered && app.engine.state.phase == (answered == 0 ? .idle : .askingScope))
        app.engine.chooseScope(onlyMissed: false)
        #expect(missed(app.store) == Set(small.cards.prefix(answered).map(\.id)))
    }

    /// The last card was deleted, so nothing is left to continue. The answers before it still count.
    @Test func theRestOfAnOpenRoundWasDeleted() throws {
        let app = open(), ids = small.cards.map(\.id)
        try app.start(app.keeper.newRound(of: small.id))
        (0..<3).forEach { _ in app.tap(false) }
        app.engine.exit()
        app.store.sets[0].cards.removeLast()
        #expect(app.keeper.continueRound(of: small.id) == nil)
        try app.start(app.keeper.newRound(of: small.id))
        #expect(app.engine.state.missedCount == 3)
        app.engine.chooseScope(onlyMissed: true)
        try app.finish()
        #expect(missed(app.store).isEmpty)
        #expect(Set(app.store.progress.cards.keys) == Set(ids.prefix(3)))
    }

    // MARK: Only a corrected card loses its first try (D-70)

    /// Card 1 right, card 2 wrong. The user flips back to card 2, uses Previous question there and leaves on card 1.
    private func leftOnACorrection() throws -> App {
        let app = open()
        try app.start(app.keeper.newRound(of: small.id))
        app.tap(true)
        app.tap(false)
        app.engine.exit()
        app.store.progress.places[0] = app.store.progress.places[0].flipped(forward: false)
        try app.start(app.keeper.continueRound(of: small.id))
        app.previous()
        #expect(app.engine.state.card?.id == small.cards[0].id)
        app.engine.exit()
        return app
    }
    /// Previous question was used from card 2, never on it. So it stays wrong.
    private func answerCardTwoRight(_ app: App) throws {
        let second = small.cards[1].id
        try app.start(app.keeper.continueRound(of: small.id))
        #expect(app.engine.state.card?.id == second)
        app.tap(true)
        let answer = try #require(app.store.progress.places[0].answers.first { $0.card == second })
        #expect(answer.result == .wrong && !answer.corrected)
        try app.finish()
        #expect(app.engine.state.score?.missed == [second] && missed(app.store) == [second])
    }

    @Test func flippingOnFromACorrectionKeepsTheNextFirstTry() throws {
        let app = try leftOnACorrection()
        app.store.progress.places[0] = app.store.progress.places[0].flipped(forward: true)
        try answerCardTwoRight(app)
    }

    @Test func deletingTheCorrectedCardKeepsTheNextFirstTry() throws {
        let app = try leftOnACorrection()
        app.store.sets[0].cards.removeFirst()
        try answerCardTwoRight(app)
    }

    /// Random calls on small sets, compared after every step with a simple model of what the first tries must be.
    @Test func onlyACorrectedCardLosesItsFirstTry() throws {
        var corrections = 0, kept = 0, refused = 0, finished = 0
        for seed in UInt64(1)...400 {
            var random = RepeatingRandom(state: seed &* 7919)
            let folder = try TestFolder(), set = testSet("Set", cards: Int.random(in: 2...8, using: &random))
            var app = App(folder, [set], clock)
            var tries: [UUID: Logic.Result] = [:], corrected = Set<UUID>()
            var correcting: UUID?, used = Set<UUID>()  // new cards where Previous question was used
            try app.start(app.keeper.newRound(of: set.id))
            var steps = 0
            while app.engine.state.phase == .question, steps < 60 {
                steps += 1
                let before = try #require(app.store.progress.places.first), turn = before.queue[before.position]
                switch Int.random(in: 0...9, using: &random) {
                case 0...4:
                    let result = [Logic.Result.right, .wrong, .skipped].randomElement(using: &random)!
                    if result == .skipped { app.engine.skip() } else { app.tap(result == .right) }
                    if !turn.isPractice {
                        if tries[turn.card] == nil {
                            tries[turn.card] = result
                        } else if correcting == turn.card {
                            tries[turn.card] = result
                            corrected.insert(turn.card)
                            corrections += 1
                        } else {
                            kept += 1
                        }
                    }
                    correcting = nil  // any answer ends a correction
                case 5...7:
                    app.previous()
                    let place = app.store.progress.places[0], wentBack = place.position == before.position - 1
                    if !turn.isPractice {
                        let last = before.position > 0 ? before.queue[before.position - 1] : nil
                        let canGoBack = last.map { $0.isPractice || tries[$0.card] != nil } ?? false
                        #expect(wentBack == (canGoBack && !used.contains(turn.card) && correcting != turn.card), "seed \(seed)")
                        if canGoBack, !wentBack { refused += 1 }
                        if wentBack { used.insert(turn.card) }
                    }
                    guard wentBack else { break }
                    let back = place.queue[place.position]
                    correcting = back.isPractice ? nil : back.card
                default:
                    app.engine.exit()
                    for _ in 0..<Int.random(in: 0...2, using: &random) {
                        app.store.progress.places[0] = app.store.progress.places[0].flipped(forward: Bool.random(using: &random))
                    }
                    if Int.random(in: 0...3, using: &random) == 0,
                       let index = app.store.sets[0].cards.indices.randomElement(using: &random) {
                        let gone = app.store.sets[0].cards.remove(at: index).id
                        tries[gone] = nil
                        corrected.remove(gone)
                        if correcting == gone { correcting = nil }
                    }
                    if Bool.random(using: &random) { app = App(folder, [set], clock) }  // the app was closed
                    if let request = app.keeper.continueRound(of: set.id) { app.engine.start(request) }
                }
                if app.engine.state.phase == .idle { break }  // no card is left to continue with
                let left = Set(app.store.sets[0].cards.map(\.id))
                if app.engine.state.phase == .finished {
                    finished += 1
                    let score = try #require(app.engine.state.score)
                    #expect(score.total == tries.count && Set(score.missed) == Set(tries.filter { $0.value != .right }.keys), "seed \(seed)")
                } else {
                    let answers = app.store.progress.places[0].answers
                    #expect(answers.count == tries.count, "seed \(seed)")
                    #expect(answers.allSatisfy { tries[$0.card] == $0.result && corrected.contains($0.card) == $0.corrected }, "seed \(seed)")
                }
                let history = app.store.sessions.flatMap(\.answers).filter { left.contains($0.card) }
                #expect(history.count == tries.count && history.allSatisfy { tries[$0.card] == $0.result }, "seed \(seed)")
            }
        }
        #expect(corrections > 100 && kept > 100 && refused > 100 && finished > 100, "\(corrections) \(kept) \(refused) \(finished)")
    }
}
