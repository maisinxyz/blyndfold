import Foundation
import Testing
@testable import Logic

/// Flashcards against the rules that came after them: streak, midnight, saving at the last card, what is missed, Continue and editing.
/// The real engine, matcher, card picker, keeper and files, as in WholeFlashcardSetTests.
@MainActor
struct FlashcardRulesTests {
    private typealias Cards = TestFlashcards
    private let folder: TestFolder
    private let clock = FakeClock()
    private let set = StudySet(id: UUID(), name: "Cells", cover: "waves", folder: nil, cards: [Cards.osmosis, Cards.ion, Cards.dna, Cards.inert],
                               isStarter: false, made: Date(timeIntervalSince1970: 0), lastStudied: nil)
    private var ids: [UUID] { self.set.cards.map(\.id) }

    init() throws { folder = try TestFolder() }

    private func open(_ date: String = "2026-12-23T20:00:00Z", random: UInt64 = 7, access: ListeningAccess? = .ready) throws -> FlashcardApp {
        try FlashcardApp(folder, [set], clock, date: date, random: random, access: access)
    }
    /// The days that count, as the next opening finds them.
    private func countedDays() -> [String] {
        let sessions = Store(folder: folder.url, starterSets: []).sessions
        return ["2026-12-22", "2026-12-23", "2026-12-24", "2026-12-25"].filter { name in
            let days = StudyDays(sessions: sessions), day = LocalDay(name: name)!
            return days.streak(today: day) > days.streak(today: day.adding(-1))
        }
    }

    // MARK: Streak (D-150)

    /// Said, tapped, skipped, and Knew it and Missed it without a microphone.
    @Test(arguments: [ListeningAccess.ready, .no], FlashcardWay.allCases)
    func aFinishedRoundCountsWhateverTheScore(access: ListeningAccess, way: FlashcardWay) throws {
        let app = try open(access: access)
        try app.start(app.keeper.newRound(of: set.id))
        for _ in 0..<20 where app.state.phase != .finished {
            #expect(countedDays() == [])
            try app.play(way)
        }
        #expect(app.state.score?.percent == (way == .right ? 100 : 0) && countedDays() == ["2026-12-23"])
    }

    /// Also with the last card on the screen, and after many minutes.
    @Test(arguments: [true, false])
    func aRoundThatIsLeftDoesNotCount(byExit: Bool) throws {
        let app = try open()
        try app.start(app.keeper.newRound(of: set.id))
        for _ in 0..<3 { try app.play(.right) }
        for _ in 0..<50 {  // the answer never comes, only the card again
            app.listen()
            app.engine.stemPress(3)
        }
        #expect(app.state.number == 4)
        if byExit { app.engine.exit() }
        #expect(countedDays() == [] && Store(folder: folder.url, starterSets: []).sessions.map(\.answers.count) == [3])
    }

    // MARK: Midnight (D-150)

    /// The round starts at 23:59 and its last answer comes just before or just after midnight. The app hears 1.5 s of quiet before it is
    /// an answer. A right card is still being read to the user when the new day begins: that changes nothing.
    @Test(arguments: [(FlashcardWay.right, 19, "2026-12-23"), (.right, 20, "2026-12-24"), (.notQuite, 19, "2026-12-23"), (.notQuite, 20, "2026-12-24"),
                      (.tapped, 20, "2026-12-23"), (.tapped, 21, "2026-12-24"), (.skipped, 20, "2026-12-23"), (.skipped, 21, "2026-12-24")])
    func theLastAnswerDecidesTheDay(way: FlashcardWay, second: Int, counted: String) throws {
        let app = try open("2026-12-23T23:59:\(second)Z")
        try app.start(app.keeper.newRound(of: set.id))
        for _ in 0..<2 { try app.play(.right) }  // 12.7 s each
        try app.play(.skipped)                   // 7 s
        try app.play(way)                        // spoken: 8.5 s until the answer. Tapped or skipped: 7 s
        #expect(app.state.phase == .finished && countedDays() == [counted])
        #expect(app.store.sessions.map(\.day) == ["2026-12-23"])
    }

    @Test func continuedTheNextDayCountsForThatDay() throws {
        do {
            let app = try open("2026-12-23T23:59:00Z")
            try app.start(app.keeper.newRound(of: set.id))
            for _ in 0..<3 { try app.play(.right) }
            app.listen()
        }
        #expect(countedDays() == [])
        let app = try open("2026-12-24T23:59:51Z")
        try app.start(app.keeper.continueRound(of: set.id))
        try app.play(.right)  // answered at 23:59:59.5, and read to the user on the 25th
        #expect(app.state.phase == .finished && countedDays() == ["2026-12-24"])
    }

    // MARK: The last card

    enum LastAnswer: CaseIterable { case right, whileItIsRead, notQuite, tapped, skipped, knewIt, missedIt }

    /// The app closes right after the answer, or is left first. The next start knows the round as finished, once.
    @Test(arguments: LastAnswer.allCases, [false, true])
    func closedRightAfterTheLastAnswer(answer: LastAnswer, isLeftFirst: Bool) throws {
        let app = try open(access: answer == .knewIt || answer == .missedIt ? .no : .ready)
        try app.start(app.keeper.newRound(of: set.id))
        for _ in 0..<3 { try app.play(.right) }
        app.listen()
        let kills = try SavingUnderStressTests.Kills(app.store, from: folder.url)
        switch answer {
        case .right, .whileItIsRead: app.say(rightly: true)
        case .notQuite: app.say(rightly: false)
        case .tapped: app.engine.tapCard()
        case .skipped: app.engine.skip()
        case .knewIt: app.engine.answerMyself(knewIt: true)
        case .missedIt: app.engine.answerMyself(knewIt: false)
        }
        if answer == .whileItIsRead {
            clock.advance(1.1)
            #expect(app.voice.isReading)
        }
        if isLeftFirst { app.engine.pause(.leftApp) }
        #expect(kills.copies.count == 2, "sessions.json and progress.json, each written once")

        let result: Logic.Result = switch answer {
        case .right, .whileItIsRead, .knewIt: .right
        case .notQuite, .missedIt: .wrong
        case .tapped, .skipped: .skipped
        }
        let again = try open()
        #expect(again.store.sessions.map(\.finished) == [true] && again.store.sessions[0].answers.map(\.result) == [.right, .right, .right, result])
        #expect(again.store.progress.places.isEmpty && again.keeper.continueRound(of: set.id) == nil && countedDays() == ["2026-12-23"])
        let card = try #require(again.store.progress.cards[ids[3]])
        #expect(card.missed == (result != .right) && abs(card.difficulty - [.right: 0.35, .wrong: 0.75, .skipped: 0.6][result]!) < 1e-9)
        #expect(again.keeper.newRound(of: set.id)?.missed == (result == .right ? [] : [ids[3]]))
    }

    // MARK: Only the missed ones

    /// Looking at a card after its answer changes nothing, and a tap that ends listening is matched. The plain ways are in WholeFlashcardSetTests.
    @Test func aTapAfterAWordMissesNothingAndForgivesNothing() throws {
        let app = try open()
        try app.start(app.keeper.newRound(of: set.id))
        func next() { clock.advance(3) }
        for isRight in [true, false] {  // answered, then a look
            app.listen()
            app.say(rightly: isRight)
            app.engine.tapCard()
            next()
        }
        for isRight in [true, false] {  // the tap ends listening
            app.listen()
            app.say(rightly: isRight, thenQuiet: false)
            app.engine.tapCard()
            #expect(app.state.flashcard?.result == (isRight ? .right : .wrong))
            if isRight { app.engine.tapCard() }  // else it is read to the user first
            next()
        }
        #expect(app.state.phase == .finished && app.state.score?.missed == [ids[1], ids[3]])
        app.engine.studyMissed()
        #expect(app.state.roundKind == .missedOnly && app.state.total == 2)
        var asked: Set<UUID> = []
        for _ in 0..<2 {
            asked.insert(try #require(app.state.card).id)
            try app.play(.right)
        }
        #expect(app.state.phase == .finished && asked == [ids[1], ids[3]])
        #expect(app.keeper.newRound(of: set.id)?.missed == [])
    }

    // MARK: Continue

    /// The same card with the same side up, also when the user had turned it, and also in practice. The app is left or closed.
    @Test func continueShowsTheSameSide() throws {
        var sides: Set<[Bool]> = []
        for seed in UInt64(1)...12 {
            let folder = try TestFolder(), set = StudySet(id: UUID(), name: "Cells", cover: "waves", folder: nil, cards: Cards.all, isStarter: false,
                                                          made: Date(timeIntervalSince1970: 0), lastStudied: nil)
            var app = try FlashcardApp(folder, [set], clock, random: seed, access: .no)
            try app.start(app.keeper.newRound(of: set.id))
            for turn in 0..<12 {
                let before = app.state, flashcard = try #require(before.flashcard)
                app.engine.tapCard()
                #expect(app.state.flashcard?.isFlipped == true)
                if turn.isMultiple(of: 2) { app.engine.exit() }
                app = try FlashcardApp(folder, [], clock, random: seed + 100, access: .no)
                try app.start(app.keeper.continueRound(of: set.id))
                #expect(app.state.card?.id == before.card?.id && app.state.isPractice == before.isPractice && app.state.flashcard == flashcard, "seed \(seed)")
                #expect(app.log.lines == ["say \(try #require(before.shownSide))"], "seed \(seed)")
                sides.insert([before.isPractice, flashcard.termFirst])
                try app.play(turn < 3 ? .notQuite : .right)
            }
        }
        #expect(sides.count == 4, "new and practice, each with both sides")
    }

    // MARK: Editing in the middle of a round

    /// Card 1 right, then the user leaves and changes the set. Gives the app as it opens after that.
    private func afterEditing(_ change: (inout Draft) -> Void) throws -> FlashcardApp {
        let app = try open()
        try app.start(app.keeper.newRound(of: set.id))
        try app.play(.right)
        app.engine.exit()
        var draft = try #require(app.store.draft(editing: set.id))
        change(&draft)
        #expect(app.store.save(draft, now: Date(timeIntervalSince1970: 1_799_000_000)) == .saved(set.id))
        return try open()
    }

    /// The new meaning is read or asked for, and the old one is wrong now.
    @Test(arguments: [true, false])
    func aNewMeaning(saysTheNewOne: Bool) throws {
        let app = try afterEditing { $0.cards[1].card.answer = "A tiny magnet" }
        app.store.progress.places[0].queue[1].termFirst = true
        try app.start(app.keeper.continueRound(of: set.id))
        #expect(app.state.card?.id == ids[1] && app.state.shownSide == "Ion")
        app.listen()
        app.listener.hear(saysTheNewOne ? "a tiny magnet" : "an atom with an electric charge")
        clock.advance(1.5)
        #expect(app.state.flashcard?.result == (saysTheNewOne ? .right : .wrong))
    }

    /// The card that was answered, the one on top or one that waits: Continue says the same question as the button, and nothing is lost.
    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat], 0...2)
    func anotherType(kind: CardKind, index: Int) throws {
        let old = set.cards[index]
        var new = Bench.card(kind, 1)
        new.id = old.id
        func change(to card: Card, in app: FlashcardApp) throws -> RoundRequest {
            var draft = try #require(app.store.draft(editing: set.id))
            draft.cards[index] = DraftCard(card)
            #expect(app.store.save(draft, now: Date(timeIntervalSince1970: 1_799_000_000)) == .saved(set.id))
            return try #require(app.keeper.continueRound(of: set.id))
        }
        let app = try afterEditing { _ in }
        // Away from a flashcard, and back.
        for card in [new, old] {
            let request = try change(to: card, in: app)
            #expect(request.startWords == "Continue, question 2 of 4")
            app.engine.start(request)
            #expect(app.state.whereItIs == "Cells, question 2 of 4" && app.state.card?.id == ids[1])
            if index == 1 { #expect(app.state.card?.kind == card.kind && (app.state.flashcard != nil) == (card.kind == .flashcard)) }
            app.engine.exit()
        }
        app.engine.start(try change(to: new, in: app))
        var asked: [UUID] = []
        for _ in 0..<20 where app.state.phase != .finished {
            if !app.state.isPractice { asked.append(try #require(app.state.card).id) }
            app.engine.skip()
        }
        #expect(asked == Array(ids[1...]) && app.state.score?.total == 4 && app.state.score?.right == 1)
    }

    @Test func theCardOnTopIsDeleted() throws {
        let app = try afterEditing { _ = $0.deleteCard(ids[1]) }
        let request = try #require(app.keeper.continueRound(of: set.id))
        #expect(request.startWords == "Continue, question 2 of 3")
        app.engine.start(request)
        #expect(app.state.card?.id == ids[2] && app.state.whereItIs == "Cells, question 2 of 3")
        for _ in 0..<2 { try app.play(.right) }
        #expect(app.state.phase == .finished && app.state.score?.total == 3 && app.state.score?.missed == [])
    }

    /// The round is over, and its answers count once. It was never finished by the user, so it is no day of the streak.
    @Test func allCardsLeftAreDeleted() throws {
        let app = try afterEditing { $0.cards.removeLast(3) }
        #expect(app.keeper.continueRound(of: set.id) == nil && app.keeper.progress(of: set.id)?.rowWords == "1 of 1 done")
        #expect(app.store.progress.places.allSatisfy { $0.answers.isEmpty })  // the place is only there for the row
        #expect(Set(app.store.progress.cards.keys) == [ids[0]] && app.store.progress.cards[ids[0]]?.difficulty == 0.35 && countedDays() == [])
        let request = try #require(app.keeper.newRound(of: set.id))
        #expect(request.cards.map(\.id) == [ids[0]] && request.missed == [])
    }

    @Test func theSetIsDeleted() throws {
        do {
            let app = try open()
            try app.start(app.keeper.newRound(of: set.id))
            try app.play(.notQuite)
            app.engine.exit()
            app.store.deleteSet(set.id)
        }
        let app = try open()
        #expect(app.keeper.continueRound(of: set.id) == nil && app.keeper.newRound(of: set.id) == nil)
        #expect(app.store.progress.places.isEmpty && app.store.progress.cards.isEmpty && app.store.sessions.map(\.answers.count) == [1])
    }

    /// The round is still open while its last cards are deleted. It plays on with the old cards, and still counts once.
    @Test func allCardsLeftAreDeletedWhileItIsPlayed() throws {
        let app = try open()
        try app.start(app.keeper.newRound(of: set.id))
        try app.play(.right)
        var draft = try #require(app.store.draft(editing: set.id))
        draft.cards.removeLast(3)
        #expect(app.store.save(draft, now: Date(timeIntervalSince1970: 1_799_000_000)) == .saved(set.id))
        for _ in 0..<3 { try app.play(.right) }
        #expect(app.state.phase == .finished && app.store.sessions.map(\.finished) == [true])
        #expect(app.store.progress.cards[ids[0]]?.difficulty == 0.35)
    }

    /// Reset stats closes the open round too (engineering-spec 3.9): the next answer does not bring its place or its misses back.
    @Test func resetWhileItIsPlayed() throws {
        let app = try open()
        try app.start(app.keeper.newRound(of: set.id))
        try app.play(.notQuite)
        app.store.resetStats()
        try app.play(.right)
        app.engine.exit()
        #expect(app.keeper.continueRound(of: set.id) == nil && Array(app.store.progress.cards.keys) == [ids[1]])
        #expect(app.keeper.newRound(of: set.id)?.missed == [])
    }
}

private extension FlashcardApp {
    /// Until the microphone is open, or the buttons are there.
    func listen() {
        voice.finish()
        clock.advance(1)
    }
    /// The side that does not show, word for word, or something else.
    func say(rightly isRight: Bool, thenQuiet: Bool = true) {
        guard let card = state.card, let flashcard = state.flashcard else { return }
        listener.hear(isRight ? (flashcard.termFirst ? card.answer : card.prompt) : "nonsense")
        if thenQuiet { clock.advance(1.5) }
    }
}
