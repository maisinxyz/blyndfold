import Foundation
import Testing
@testable import Logic

/// "Card 7 of 15" on Study and "5 of 24 done" on Sets, with the real saving.
@MainActor
struct SetProgressTests {
    private let folder: TestFolder, app: StudyBench
    private let set = testSet("Biology", cards: 8)

    init() throws {
        folder = try TestFolder()
        app = StudyBench(folder, [set], FakeClock())
    }
    private func now() throws -> SetProgress { try #require(app.keeper.progress(of: set.id)) }
    private func says(_ words: String, _ button: String, _ row: String) throws -> Bool {
        let now = try now()
        return (now.words, now.button, now.rowWords) == (words, button, row)
    }

    @Test func fromNewToFinished() throws {
        #expect(try says("New, 8 cards", "Start", "New"))
        #expect(try now().share == 0 && now().rowShare == 0 && now().canStart)
        try app.press(set)
        app.tap(true, true)
        app.engine.exit()
        #expect(try says("Card 3 of 8", "Continue", "2 of 8 done"))
        #expect(try now().share == 0.25 && now().rowShare == 0.25)
        try app.press(set)
        app.tap(true, true, true, true, true, true)
        #expect(try says("Card 1 of 8", "Start", "8 of 8 done"))
        #expect(try now().share == 0 && now().rowShare == 1 && now().missed.isEmpty)
        app.store.resetStats()
        #expect(try says("New, 8 cards", "Start", "New"))
    }

    /// The number is that of the next new card, not of the practice before it.
    @Test func practiceThatWaitsIsNoCard() throws {
        try app.press(set)
        app.tap(false)
        while !app.engine.state.isPractice { app.tap(true) }
        let done = app.engine.state.number
        app.engine.exit()
        #expect(try says("Card \(done + 1) of 8", "Continue", "\(done) of 8 done"))
        #expect(CardStack(app.keeper.flipRound(of: set.id), keeper: app.keeper, clock: app.clock).cards.first?.number == done + 1)
    }

    @Test func theMissedRoundOnStudyAndTheWholeSetInTheRow() throws {
        try app.press(set)
        app.tap(false, false)
        app.engine.exit()
        #expect(try now().missed.isEmpty)  // Continue never asks
        app.engine.start(try #require(app.keeper.newRound(of: set.id)))
        app.engine.chooseScope(onlyMissed: true)
        app.tap(true)
        app.engine.exit()
        #expect(try says("Card 2 of 2", "Continue", "2 of 8 done"))
    }

    @Test func theMissedCardsOfLastTime() throws {
        try app.press(set)
        while app.engine.state.phase != .finished {
            app.tap(app.engine.state.isPractice || app.engine.state.number > 2)
        }
        app.engine.exit()
        #expect(try now().missed == Set(set.cards.prefix(2).map(\.id)))
        try app.press(set)
        #expect(app.engine.state.phase == .askingScope && app.engine.state.missedCount == 2)
        app.engine.chooseScope(onlyMissed: true)
        app.engine.exit()
        #expect(try says("Card 1 of 2", "Continue", "8 of 8 done"))  // the whole set stays finished
    }

    @Test func deletedAndEditedCards() throws {
        try app.press(set)
        app.tap(true, true, true)
        app.engine.exit()
        app.store.sets[0].cards.remove(at: 7)
        app.store.sets[0].cards.remove(at: 0)
        #expect(try says("Card 3 of 6", "Continue", "2 of 6 done"))
        app.store.sets[0].cards[5].kind = .multipleChoice  // its place still has "true" and "false"
        app.store.sets[0].cards[5].wrong = ["a", "b", "c"]
        #expect(try says("Card 3 of 6", "Continue", "2 of 6 done"))
        try app.press(set)
        #expect(app.engine.state.number == 3 && app.engine.state.total == 6)
    }

    /// Nothing is left to continue, but the cards before the deleted one were studied.
    @Test func theLastOpenCardIsDeleted() throws {
        try app.press(set)
        app.tap(true, true, true, true, true, true, true)
        app.engine.exit()
        #expect(try says("Card 8 of 8", "Continue", "7 of 8 done"))
        app.store.sets[0].cards.removeLast()
        #expect(try says("Card 1 of 7", "Start", "7 of 7 done"))
    }

    /// Nothing is left to continue, and the new cards were never seen.
    @Test func theOpenCardsAreReplaced() throws {
        try app.press(set)
        app.tap(true)
        app.engine.exit()
        app.store.sets[0].cards = [set.cards[0]] + testSet("New ones", cards: 3).cards
        #expect(try says("Card 1 of 4", "Start", "1 of 4 done"))
    }

    @Test(arguments: [false, true])
    func allCardsAreReplaced(bySwiping: Bool) throws {
        if bySwiping {
            let stack = CardStack(app.keeper.flipRound(of: set.id), keeper: app.keeper, clock: app.clock)
            stack.swipe()
            stack.left()
        } else {
            try app.press(set)
            app.tap(true)
            app.engine.exit()
        }
        app.store.sets[0].cards = testSet("New ones", cards: 3).cards
        #expect(try says("Card 1 of 3", "Start", "0 of 3 done"))
    }

    @Test func aDamagedPlaceThatCannotGoOn() throws {
        try app.press(set)
        app.tap(true, true)
        app.engine.exit()
        var place = try #require(app.place(set))
        place.queue = Array(place.queue.prefix(2)) + Array(place.queue.prefix(2))  // each card twice
        for (position, row) in [(Int.max, "2 of 8 done"), (4, "2 of 8 done")] {
            place.position = position
            app.store.progress.places = [place]
            #expect(try now().rowWords == row)
        }
        app.store.sets[0].cards = testSet("New ones", cards: 3).cards
        for position in [Int.min, -1, 0, 1, Int.max] {
            app.store.progress.places[0].position = position
            #expect(try now().rowWords == "0 of 3 done")
        }
    }

    /// A round that was opened and left before the first answer has nothing done.
    @Test func allOpenCardsAreDeletedBeforeTheFirstAnswer() throws {
        try app.press(set)
        app.engine.exit()
        app.store.sets[0].cards = testSet("New ones", cards: 2).cards
        #expect(try now().rowWords == "0 of 2 done")
    }

    @Test func cardsThatCannotBeAskedAreNotCounted() throws {
        for index in 0..<7 {
            app.store.sets[0].cards[index].kind = .thisOrThat  // without a second answer
        }
        #expect(try says("New, 1 card", "Start", "New"))
        app.store.sets[0].cards = []
        #expect(try now().words == "New, 0 cards" && !now().canStart && now().share == 0)
        #expect(app.keeper.progress(of: UUID()) == nil)
    }
}
