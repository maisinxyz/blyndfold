import Foundation
import Testing
@testable import Logic

/// The real store, keeper, engine and card picker around the edits. Dropping it is iOS closing the app without a goodbye.
@MainActor
final class SetsApp {
    let store: Store, keeper: SessionKeeper, engine: SessionEngine, clock: FakeClock

    init(_ folder: TestFolder, _ sets: [StudySet], _ clock: FakeClock) {
        self.clock = clock
        let log = OutputLog()
        store = Store(folder: folder.url, starterSets: sets)
        keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
            return calendar
        })
        engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                               picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: keeper)
    }

    /// The card that is asked now.
    var asked: UUID? { engine.state.card?.id }
    func start(_ request: RoundRequest?) throws { engine.start(try #require(request)) }
    /// True is the right answer of every card of testSet.
    func tap(_ answers: Bool...) {
        for isRight in answers {
            clock.advance(5)
            engine.tapAnswer(isRight ? 0 : 1)
            clock.advance(1.1)
        }
    }
    /// Answers what is left right, and gives the new cards that were asked.
    func finish() throws -> [UUID] {
        var cards: [UUID] = []
        for _ in 0..<100 where engine.state.phase != .finished {
            if !engine.state.isPractice { cards.append(try #require(asked)) }
            tap(true)
        }
        #expect(engine.state.phase == .finished)
        return cards
    }
    /// Plays the start of a round of the whole set and leaves.
    func play(_ set: UUID, _ answers: Bool...) throws {
        try start(keeper.newRound(of: set))
        for answer in answers { tap(answer) }
        engine.exit()
    }

    /// Saves this set after a change to its draft.
    @discardableResult
    func edit(_ id: UUID, _ change: (inout Draft) -> Void) throws -> SaveOutcome {
        var draft = Draft(editing: try #require(store.sets.first { $0.id == id }))
        change(&draft)
        return store.save(draft, now: Date(timeIntervalSince1970: 1_799_000_000))
    }
}

func draftCard(_ prompt: String, _ answer: String, kind: CardKind = .flashcard) -> DraftCard {
    let card = Card(id: UUID(), kind: kind, prompt: prompt, answer: answer, wrong: [])
    return DraftCard(id: card.id, card: card, originalWords: nil, textAnswer: nil)
}

@MainActor
struct SavingSetsTests {
    private let folder: TestFolder
    private let clock = FakeClock()
    private let biology = testSet("Biology", cards: 4)
    private let history = testSet("History", cards: 8)
    private let now = Date(timeIntervalSince1970: 1_799_000_000)
    private var ids: [UUID] { biology.cards.map(\.id) }

    init() throws { folder = try TestFolder() }
    private func open() -> SetsApp { SetsApp(folder, [biology, history], clock) }

    private func newDraft(_ cards: DraftCard...) -> Draft {
        var draft = Draft.new()
        draft.name = "Bus notes"
        draft.cards = cards
        return draft
    }

    // MARK: A new set

    @Test func aNewSetIsSavedAndItsDraftGoes() throws {
        let app = open(), card = draftCard("Osmosis", "Water moving")
        var draft = newDraft(card, draftCard(" ", ""))
        draft.name = "  Bus notes\n"
        draft.cover = "waves"
        app.store.drafts = [draft, Draft(editing: history.id, name: "History", cover: "waves", cards: [], notes: "")]
        let outcome = app.store.save(draft, now: now)

        let store = open().store
        let set = try #require(store.sets.last)
        #expect(outcome == .saved(set.id) && store.sets.count == 3)
        #expect(set.name == "Bus notes" && set.cover == "waves" && set.folder == nil)
        #expect(!set.isStarter && set.made == now && set.lastStudied == nil)
        #expect(set.cards.map(\.id) == [card.id])
        #expect(store.drafts.map(\.editing) == [history.id])  // the other draft stays
    }

    @Test func aNewSetCanBePlayed() throws {
        let app = open()
        guard case .saved(let id) = app.store.save(newDraft(draftCard("Water is wet.", "true", kind: .trueFalse)), now: now) else {
            Issue.record("not saved")
            return
        }
        try app.start(app.keeper.newRound(of: id))
        #expect(try app.finish().count == 1)
        #expect(app.store.appState.currentSet == id)
    }

    // MARK: Not yet

    @Test func withoutANameOrAFullCardNothingIsSaved() throws {
        let app = open()
        var nameless = newDraft(draftCard("Osmosis", "Water moving"))
        nameless.name = " \n"
        #expect(app.store.save(nameless, now: now) == .notReady)
        #expect(app.store.save(newDraft(), now: now) == .notReady)
        #expect(app.store.save(newDraft(draftCard("Osmosis", "")), now: now) == .notReady)
        #expect(app.store.sets.count == 2)
        #expect(try folder.names().isEmpty)  // nothing was written
    }

    @Test func aHalfFilledCardMakesTheSaveWait() throws {
        let app = open(), half = draftCard("Osmosis", " ")
        let draft = newDraft(draftCard("Cell", "The smallest unit of life"), half)
        app.store.drafts = [draft]
        #expect(app.store.save(draft, now: now) == .waits([HalfFilledCard(card: half.id, fields: [.answer])]))
        #expect(app.store.sets.count == 2 && app.store.drafts.count == 1)
        #expect(try app.edit(biology.id) { $0.name = "Changed"; $0.cards = draft.cards } == .waits(draft.halfFilled))
        #expect(app.store.sets[0].name == "Biology" && app.store.sets[0].cards.count == 4)
    }

    // MARK: Changing a set

    @Test func anEditKeepsWhatTheScreenDoesNotShow() throws {
        let app = open(), own = UUID(), studied = Date(timeIntervalSince1970: 1_798_500_000)
        app.store.sets[0].folder = own
        app.store.sets[0].lastStudied = studied
        app.store.drafts = [Draft(editing: biology.id, name: "", cover: "", cards: [], notes: ""), Draft.new()]
        let outcome = try app.edit(biology.id) {
            $0.name = " Cells "
            $0.cover = "contours"
            $0.cards.swapAt(0, 3)
        }
        #expect(outcome == .saved(biology.id))
        let store = open().store, set = store.sets[0]
        #expect(store.sets.map(\.id) == [biology.id, history.id])
        #expect(set.name == "Cells" && set.cover == "contours" && set.folder == own && set.lastStudied == studied)
        #expect(set.isStarter && set.made == biology.made)
        #expect(set.cards.map(\.id) == [ids[3], ids[1], ids[2], ids[0]])
        #expect(store.drafts.map(\.editing) == [nil])
    }

    @Test func aSetThatIsGoneIsSavedAsANewOne() throws {
        let app = open(), draft = Draft(editing: biology)
        app.store.deleteSet(biology.id)
        app.store.drafts = [draft, Draft.new()]
        guard case .saved(let id) = app.store.save(draft, now: now) else {
            Issue.record("not saved")
            return
        }
        #expect(id != biology.id && app.store.sets.map(\.id) == [history.id, id])
        #expect(app.store.sets[1].cards.map(\.id) == ids && !app.store.sets[1].isStarter && app.store.sets[1].made == now)
        #expect(app.store.drafts.map(\.editing) == [nil])
    }

    // MARK: Changing a set in the middle of a round

    @Test func aCorrectedTypoLosesNothing() throws {
        do {
            let app = open()
            try app.play(biology.id, false, true)
            let before = try folder.text("progress.json")
            try app.edit(biology.id) { $0.cards[0].card.prompt = "Fixed 0"; $0.cards[2].card.prompt = "Fixed 2" }
            #expect(try folder.text("progress.json") == before)
        }
        let app = open()
        try app.start(app.keeper.continueRound(of: biology.id))
        #expect(app.engine.state.card?.prompt == "Fixed 2")
        #expect(try app.finish() == [ids[2], ids[3]])
        #expect(app.engine.state.score?.right == 3 && app.engine.state.score?.total == 4)
        #expect(app.keeper.newRound(of: biology.id)?.missed == [ids[0]])
        #expect(app.store.progress.cards[ids[0]]?.difficulty == 0.75)
    }

    /// One answered card, the one to ask next and a later one go. The round goes on at the right card, without the new one.
    @Test func deletedCardsLeaveTheOpenRound() throws {
        let cards = history.cards.map(\.id), new = draftCard("New", "true", kind: .trueFalse)
        do {
            let app = open()
            try app.play(history.id, true, false, true)
            try app.edit(history.id) {
                $0.cards.removeAll { [cards[1], cards[3], cards[6]].contains($0.id) }
                $0.cards.append(new)
            }
            let place = try #require(app.store.progress.places.first)
            #expect(place.position == 2 && place.answers.map(\.card) == [cards[0], cards[2]])
            #expect(place.queue.map(\.card) == [cards[0], cards[2], cards[4], cards[5], cards[7]])  // also no practice of card 1
            #expect(app.store.progress.cards[cards[1]] == nil && app.store.progress.cards[cards[0]] != nil)
        }
        let app = open()
        try app.start(app.keeper.continueRound(of: history.id))
        #expect(try app.finish() == [cards[4], cards[5], cards[7]])
        #expect(app.engine.state.score?.total == 5 && app.store.progress.places.isEmpty)
        app.engine.exit()
        #expect(app.keeper.newRound(of: history.id)?.missed == [])
        try app.start(app.keeper.newRound(of: history.id))
        #expect(try Set(app.finish()) == Set([cards[0], cards[2], cards[4], cards[5], cards[7], new.id]))
    }

    /// All cards but the last were studied, and an edit takes that one out. Later edits and new cards count from there.
    @Test(arguments: [false, true])
    func theLastOpenCardIsEditedOut(bySwiping: Bool) throws {
        let app = open()
        func row() -> String? { app.keeper.progress(of: biology.id)?.rowWords }
        if bySwiping {
            let stack = CardStack(app.keeper.flipRound(of: biology.id), keeper: app.keeper, clock: app.clock)
            for _ in 0..<3 { stack.swipe() }
            stack.left()
        } else {
            try app.play(biology.id, true, true, true)
        }
        #expect(row() == "3 of 4 done")
        try app.edit(biology.id) { $0.cards.removeLast() }
        #expect(row() == "3 of 3 done")
        #expect(app.keeper.continueRound(of: biology.id) == nil && app.keeper.progress(of: biology.id)?.button == "Start")
        try app.edit(biology.id) { $0.cards[0] = draftCard("New", "true", kind: .trueFalse) }
        #expect(row() == "2 of 3 done")
        // The next round takes over, and the old one is not counted again.
        try app.start(app.keeper.newRound(of: biology.id))
        #expect(row() == "0 of 3 done" && app.store.progress.places.count == 1)
        #expect(app.store.progress.cards[ids[1]]?.difficulty == (bySwiping ? nil : 0.35))
        _ = try app.finish()
        #expect(row() == "3 of 3 done" && app.store.progress.places.isEmpty)
    }

    /// The round is still played while an edit takes out all its cards left, the one on screen too. The edit counted the answers.
    @Test func allCardsLeftAreEditedOutWhileItIsPlayed() throws {
        let app = open()
        func difficulties() -> [Double?] { ids.map { app.store.progress.cards[$0]?.difficulty } }
        try app.start(app.keeper.newRound(of: biology.id))
        app.tap(false, true)
        try app.edit(biology.id) { $0.cards.removeLast(2) }
        #expect(difficulties() == [0.75, 0.35, nil, nil])
        #expect(app.asked == ids[2])
        app.tap(true)
        #expect(difficulties() == [0.75, 0.35, 0.35, nil])
        #expect(app.keeper.continueRound(of: biology.id) == nil)
        #expect(try app.finish() == [ids[3]])
        app.engine.exit()
        #expect(difficulties() == [0.75, 0.35, 0.35, 0.35])
        #expect(app.keeper.continueRound(of: biology.id) == nil && app.keeper.progress(of: biology.id)?.rowWords == "2 of 2 done")
        try app.start(app.keeper.newRound(of: biology.id))
        #expect(difficulties() == [0.75, 0.35, 0.35, 0.35])
    }

    /// The round ends the way it would by playing: difficulty counts once, and missed stays.
    @Test func withoutACardAheadTheRoundIsOver() throws {
        let app = open()
        try app.play(biology.id, false, true)
        try app.edit(biology.id) { $0.cards.removeLast(2) }
        #expect(app.store.progress.places.map(\.position) == [2] && app.store.progress.places[0].answers.isEmpty)  // only for the row on Sets
        #expect(app.store.progress.cards[ids[0]]?.difficulty == 0.75 && app.store.progress.cards[ids[0]]?.missed == true)
        #expect(app.store.progress.cards[ids[1]]?.difficulty == 0.35 && app.store.progress.cards[ids[1]]?.missed == false)
        #expect(app.keeper.continueRound(of: biology.id) == nil)
        try app.start(app.keeper.newRound(of: biology.id))
        app.engine.chooseScope(onlyMissed: true)
        #expect(try app.finish() == [ids[0]])
        #expect(app.store.sessions.count == 2)
    }

    /// The whole set and the missed cards each have a place. Other sets keep theirs.
    @Test func everyPlaceOfTheSetIsCleaned() throws {
        func place(_ set: StudySet, _ kind: RoundKind, _ cards: [UUID], at position: Int) -> Place {
            let queue = cards.map { QueuedCard(card: $0, isPractice: false, shownAnswers: ["true", "false"], termFirst: true) }
            return Place(set: set.id, kind: kind, queue: queue, position: position, answers: [], activeSeconds: 1, saved: now)
        }
        let app = open()
        app.store.progress.places = [place(biology, .wholeSet, ids, at: 1), place(history, .wholeSet, history.cards.map(\.id), at: 2),
                                     place(biology, .missedOnly, [ids[1]], at: 0)]
        try app.edit(biology.id) { $0.cards.remove(at: 1) }
        #expect(app.store.progress.places.map(\.set) == [biology.id, history.id])
        #expect(app.store.progress.places.map(\.queue.count) == [3, 8] && app.store.progress.places.map(\.position) == [1, 2])
    }

    @Test func anotherTypeInTheOpenRoundIsAskedInItsNewForm() throws {
        let app = open()
        try app.play(biology.id, true)
        try app.edit(biology.id) {
            $0.cards[1].card = Card(id: ids[1], kind: .thisOrThat, prompt: "Bigger?", answer: "A cell", wrong: ["An atom"])
        }
        try app.start(app.keeper.continueRound(of: biology.id))
        #expect(app.asked == ids[1] && Set(app.engine.state.answers) == ["A cell", "An atom"])
    }

    /// The round is still open on Study while the set is changed on Sets. It plays on with the old cards, and Continue repairs it.
    @Test func editedWhileItIsPlayed() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: biology.id))
        app.tap(true)
        try app.edit(biology.id) { $0.cards.remove(at: 1) }
        #expect(app.asked == ids[1])
        app.tap(false)
        app.engine.exit()
        try app.start(app.keeper.continueRound(of: biology.id))
        #expect(try app.finish() == [ids[2], ids[3]])
        #expect(app.engine.state.score?.total == 3)
        #expect(app.keeper.newRound(of: biology.id)?.missed == [])
    }

    // MARK: Damage

    @Test(arguments: [-5, 99])
    func aBrokenPositionDoesNotCrash(position: Int) throws {
        let app = open()
        try app.play(biology.id, true)
        app.store.progress.places[0].position = position
        try app.edit(biology.id) { $0.cards.removeLast() }
        #expect(app.store.progress.places.map(\.position) == (position < 0 ? [0] : [3]))
    }

    @Test func aCardThatIsAlsoInAnotherSetKeepsItsProgress() throws {
        let app = open()
        app.store.sets[1].cards.append(biology.cards[0])
        app.store.progress.cards = [ids[0]: CardProgress(difficulty: 0.9, missed: true), ids[1]: CardProgress()]
        try app.edit(biology.id) { $0.cards.removeFirst(2) }
        #expect(app.store.progress.cards.keys.sorted { $0.uuidString < $1.uuidString } == [ids[0]])
    }

    /// The set was written, but its draft is still there. The two sets may share no card, or they would share its difficulty.
    @Test func aNewSetSavedTwiceSharesNoCards() throws {
        let draft = newDraft(draftCard("Water is wet.", "true", kind: .trueFalse), draftCard("Osmosis", "Water moving"))
        do {
            let app = open()
            app.store.drafts = [draft]
            let old = try folder.text("draft.json")
            _ = app.store.save(draft, now: now)
            try folder.write(old, to: "draft.json")
        }
        let app = open()
        var again = try #require(app.store.drafts.first)
        again.cards.append(draftCard("Cell", "The smallest unit of life"))
        _ = app.store.save(again, now: now)
        let sets = open().store.sets.suffix(2).map(\.cards)
        #expect(sets.map { $0.map(\.prompt) } == [["Water is wet.", "Osmosis"], ["Water is wet.", "Osmosis", "Cell"]])
        #expect(sets.first?.map(\.id) == draft.cards.map(\.id))
        #expect(Set(sets.joined().map(\.id)).count == 5)
        #expect(sets.last?.last?.id == again.cards.last?.id)  // a card in no other set keeps its id
    }

    // MARK: The disk

    /// A new set and an edit, both while sets.json cannot be written.
    private func expectNothingIsLost(_ app: SetsApp, _ kind: FileProblem) throws {
        var edited = Draft(editing: biology)
        edited.name = "Changed"
        edited.cards.removeFirst()
        let new = newDraft(draftCard("Osmosis", "Water moving"))
        app.store.drafts = [new, edited]
        let progress = try folder.text("progress.json"), drafts = try folder.text("draft.json")
        for draft in [new, edited] {
            #expect(app.store.save(draft, now: now) == .notSaved)
            #expect(app.store.sets.map(\.name) == ["Biology", "History"] && app.store.sets[0].cards.count == 4)
            #expect(app.store.drafts.count == 2)
            #expect(try folder.text("progress.json") == progress && folder.text("draft.json") == drafts)
            #expect(app.store.problems.filter { $0.file == "Your sets" }.map(\.kind) == [kind])
        }
    }

    @Test func aFailedWriteIsNoSaveAndALaterOneWorks() throws {
        let app = open()
        try app.play(biology.id, false, true)
        let sets = try folder.text("sets.json")
        try folder.block("sets.json.new")
        try expectNothingIsLost(app, .notSaved)
        #expect(try folder.text("sets.json") == sets)

        try folder.unblock("sets.json.new")
        for draft in app.store.drafts {
            guard case .saved = app.store.save(draft, now: now) else {
                Issue.record("not saved")
                return
            }
        }
        #expect(app.store.problems.isEmpty)
        let again = open()
        #expect(again.store.sets.map(\.name) == ["Changed", "History", "Bus notes"] && again.store.drafts.isEmpty)
        #expect(again.store.progress.cards[ids[0]] == nil)
    }

    @Test func setsThatCouldNotBeOpenedAreNotSavedUntilTheNextStart() throws {
        try open().play(biology.id, false, true)
        let sets = try folder.text("sets.json")
        try folder.unblock("sets.json")  // only removes the file
        try folder.block("sets.json")    // it cannot be opened, and not be kept aside either
        let app = open()
        try expectNothingIsLost(app, .notOpened)

        try folder.unblock("sets.json")
        try folder.write(sets, to: "sets.json")
        let again = open(), draft = try #require(again.store.drafts.first)
        guard case .saved(let id) = again.store.save(draft, now: now) else {
            Issue.record("not saved")
            return
        }
        #expect(open().store.sets.map(\.id) == [biology.id, history.id, id])
    }

    /// The app started over with the starter sets, and those can be written.
    @Test func afterStartingOverASaveWorks() throws {
        try folder.write("{", to: "sets.json")
        let app = open()
        #expect(app.store.problems.map(\.kind) == [.startedOver])
        guard case .saved = app.store.save(newDraft(draftCard("Osmosis", "Water moving")), now: now) else {
            Issue.record("not saved")
            return
        }
        #expect(open().store.sets.count == 3)
    }

    /// The app dies after sets.json: the other files are still the old ones.
    @Test func diedBetweenTheFilesOfAnEdit() throws {
        do {
            let app = open()
            try app.play(biology.id, false, true)
            app.store.drafts = [Draft(editing: biology)]
            let files = try ["progress.json", "draft.json"].map { ($0, try folder.text($0)) }
            try app.edit(biology.id) { $0.cards.removeSubrange(1...2) }
            for (name, text) in files { try folder.write(text, to: name) }
        }
        let app = open()
        #expect(app.store.problems.isEmpty && app.store.sets[0].cards.map(\.id) == [ids[0], ids[3]])
        try app.start(app.keeper.continueRound(of: biology.id))
        #expect(try app.finish() == [ids[3]])
        #expect(app.engine.state.score?.total == 2)
    }
}
