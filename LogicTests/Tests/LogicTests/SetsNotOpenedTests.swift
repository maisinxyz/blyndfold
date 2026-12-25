import Foundation
import Testing
@testable import Logic

/// One run in which sets.json cannot be opened, so the app shows the starter sets. In the next run it opens again, and nothing
/// that belongs to the real sets may be damaged (work/reports/26-saving.md, 6).
@MainActor
struct SetsNotOpenedTests {
    private let folder: TestFolder
    private let clock = FakeClock()
    private let biology = testSet("Biology", cards: 4), history = testSet("History", cards: 3)
    private let own = draftCard("An own card", "true", kind: .trueFalse)
    private let midterms = Folder(id: UUID(), name: "Midterms", made: Date(timeIntervalSince1970: 500))

    init() throws { folder = try TestFolder() }
    private func open() -> SetsApp { SetsApp(folder, [biology, history], clock) }

    /// Biology has an own card in front and lies in an own folder. Two cards were answered: the own one wrong, the next one right.
    private func prepare() throws {
        let app = open()
        try app.edit(biology.id) { $0.cards.insert(own, at: 0) }
        app.store.folders.append(midterms)
        app.store.move(set: biology.id, to: midterms.id)
        try app.play(biology.id, false, true)
    }
    /// The run in which it cannot be opened.
    private func badRun(_ use: (SetsApp) throws -> Void) throws {
        let sets = try folder.text("sets.json")
        try folder.unblock("sets.json")  // only removes the file
        try folder.block("sets.json")
        let app = open()
        #expect(app.store.sets.map(\.cards.count) == [4, 3])
        try use(app)
        try folder.unblock("sets.json")
        try folder.write(sets, to: "sets.json")
    }

    // MARK: Places

    @Test func playingDoesNotChangeThePlace() throws {
        try prepare()
        let progress = try folder.text("progress.json")
        try badRun { app in
            #expect(app.store.problems.map(\.file) == ["Your sets", "Your places and missed cards"])
            #expect(app.store.problems.map(\.kind) == [.notOpened, .notOpened])
            try app.start(app.keeper.continueRound(of: biology.id))
            app.tap(false)
            app.engine.exit()
            #expect(app.store.progress.places.first?.answers.count == 2)  // in memory the round goes on, without the own card
            #expect(try folder.text("progress.json") == progress)
        }
        let app = open()
        #expect(app.store.problems.isEmpty)
        #expect(app.store.progress.places.first?.answers.map(\.card) == [own.id, biology.cards[0].id])
        try app.start(app.keeper.continueRound(of: biology.id))
        #expect(try app.finish() == biology.cards.dropFirst().map(\.id))
        #expect(app.engine.state.score?.total == 5 && app.engine.state.score?.missed == [own.id])
    }

    /// Nothing old is left to protect, so what comes after the reset is saved again.
    @Test func resetStillResets() throws {
        try prepare()
        try badRun { app in
            app.store.resetStats()
            #expect(app.store.problems.map(\.file) == ["Your sets"])
            #expect(open().store.progress.cards.isEmpty)
            try app.play(history.id, false)
        }
        let store = open().store
        #expect(Set(store.progress.cards.keys) == [history.cards[0].id] && store.progress.places.map(\.set) == [history.id])
        #expect(store.sessions.map(\.set) == [history.id])
    }

    /// Then the sets really are new, and nothing is protected.
    @Test func afterStartingOverPlacesAreSaved() throws {
        try folder.write("{", to: "sets.json")
        let app = open()
        #expect(app.store.problems.map(\.kind) == [.startedOver])
        try app.play(biology.id, false)
        #expect(open().store.progress.places.count == 1)
    }

    /// Its own problem is the one the user hears, not both.
    @Test func progressThatHasItsOwnProblem() throws {
        try folder.block("sets.json")
        try folder.block("progress.json")
        #expect(open().store.problems.map(\.file) == ["Your sets", "Your places and missed cards"])
        try folder.unblock("progress.json")
        try folder.write("{", to: "progress.json")
        #expect(open().store.problems.map(\.kind) == [.notOpened, .startedOver])
    }

    // MARK: The other files

    /// The folder looks empty in this run, but the real sets are still in it.
    @Test func aFolderCannotBeDeleted() throws {
        try prepare()
        try badRun { app in
            app.store.deleteFolder(midterms.id)
            app.store.deleteFolder(Folder.premade)
            #expect(app.store.folders.map(\.id) == [Folder.premade, midterms.id])
            #expect(app.store.sets.allSatisfy { $0.folder == Folder.premade })
        }
        #expect(open().store.setList.sets(in: midterms.id).map(\.id) == [biology.id])
    }

    /// Its cards would be those of the starter set, and saving it in a later run would delete the own card.
    @Test func changesToASetAreNotKeptAsADraft() throws {
        try prepare()
        try badRun { app in
            var draft = try #require(app.store.draft(editing: biology.id))
            draft.name = "Changed"
            app.store.keepDraft(draft)
        }
        #expect(open().store.draft(editing: biology.id)?.cards.count == 5)
    }

    /// A draft from before stays, also when it is the same as the starter set or its set does not show.
    @Test func draftsFromBeforeStay() throws {
        try prepare()
        let app = open()
        guard case .saved(let id) = app.store.save(Draft(editing: nil, name: "Own", cover: "waves", cards: [own], notes: ""), now: Date(timeIntervalSince1970: 0)) else {
            Issue.record("not saved")
            return
        }
        for set in [biology.id, id] {
            var draft = try #require(app.store.draft(editing: set))
            draft.name = "Changed"
            app.store.keepDraft(draft)
        }
        let before = app.store.drafts
        try badRun { app in
            app.store.keepDraft(Draft(editing: biology))
            app.store.keepDraft(before[1])
        }
        #expect(open().store.drafts.map(\.name) == ["Changed", "Changed"])
    }

    /// A deleted starter set shows again in this run and can be played. The set on Study stays the real one.
    @Test func theSetOnStudyStays() throws {
        try prepare()
        open().store.deleteSet(history.id)
        try badRun { try $0.play(history.id, true) }
        #expect(open().store.appState.currentSet == biology.id)
    }

    /// The same when the user picks a set there with an arrow or a tile (work/reports/40-review.md, 1).
    @Test func choosingASetDoesNotReplaceTheRealChoice() throws {
        try prepare()
        open().store.choose(history.id)
        try badRun { $0.store.choose(biology.id) }
        #expect(open().store.appState.currentSet == history.id)
    }

    /// A new set is typed with nothing underneath, so it is kept, and saved in the next run.
    @Test func aNewSetIsStillKept() throws {
        try prepare()
        try badRun { app in
            var draft = app.store.newSetDraft()
            draft.name = "Bus notes"
            draft.cards = [draftCard("Osmosis", "Water moving")]
            app.store.keepDraft(draft)
            #expect(app.store.save(draft, now: Date(timeIntervalSince1970: 0)) == .notSaved)
        }
        let store = open().store
        guard case .saved = store.save(store.newSetDraft(), now: Date(timeIntervalSince1970: 0)) else {
            Issue.record("not saved")
            return
        }
        #expect(open().store.sets.map(\.name) == ["Biology", "History", "Bus notes"])
    }

    @Test func deletingAndBringingBackChangeNothing() throws {
        try prepare()
        let app = open()
        app.store.deleteSet(history.id)
        let names = ["app-state.json", "folders.json", "progress.json", "sessions.json"]
        let before = try names.map { try folder.text($0) }
        try badRun { app in
            #expect(!app.store.deleteSet(biology.id) && app.store.bringBack([biology, history]))  // both show in this run
        }
        #expect(try names.map { try folder.text($0) } == before)
        let store = open().store
        #expect(store.sets.map(\.id) == [biology.id] && store.sets[0].cards.count == 5 && store.appState.currentSet == biology.id)
        #expect(store.bringBack([biology, history]) && store.sets.count == 2)
    }
}
