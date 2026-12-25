import Foundation
import Testing
@testable import Logic

/// Deleting sets, and bringing the starter sets back (engineering-spec 3.9, ui-spec 4.2).
@MainActor
struct DeletingSetsTests {
    private let folder: TestFolder
    private let clock = FakeClock()
    private let biology = testSet("Biology", cards: 4)
    private let history = testSet("History", cards: 4)

    init() throws { folder = try TestFolder() }
    private func open() -> SetsApp { SetsApp(folder, [biology, history], clock) }

    @Test func everythingOfTheSetGoesButItsSessions() throws {
        do {
            let app = open()
            try app.play(history.id, true)
            try app.play(biology.id, false, true)
            app.store.drafts = [Draft(editing: biology), Draft(editing: history), Draft.new()]
            #expect(app.store.appState.currentSet == biology.id)
            app.store.deleteSet(biology.id)
        }
        let app = open()
        #expect(app.store.problems.isEmpty)
        #expect(app.store.sets.map(\.id) == [history.id])
        #expect(app.store.progress.places.map(\.set) == [history.id])
        #expect(Set(app.store.progress.cards.keys) == [history.cards[0].id])
        #expect(app.store.drafts.map(\.editing) == [history.id, nil])
        #expect(app.store.appState.currentSet == nil)
        #expect(app.store.sessions.map(\.set) == [history.id, biology.id])
        #expect(app.store.sessions[1].answers.count == 2 && app.store.sessions[1].activeSeconds > 0)
        #expect(app.keeper.newRound(of: biology.id) == nil && app.keeper.continueRound(of: biology.id) == nil)
        try app.start(app.keeper.continueRound(of: history.id))
        #expect(try app.finish() == history.cards.dropFirst().map(\.id))
    }

    @Test func studyTimeAndStreakStay() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: biology.id))
        _ = try app.finish()
        app.engine.exit()
        let before = StudyDays(sessions: app.store.sessions)
        app.store.deleteSet(biology.id)
        let after = StudyDays(sessions: app.store.sessions), day = try #require(LocalDay(name: app.store.sessions[0].day))
        #expect(after.streak(today: day) == 1 && after.seconds(on: day) == before.seconds(on: day) && after.seconds(on: day) > 0)
    }

    /// What the screens of Stats get: the row stays without a name, and its cards are not offered.
    @Test func statsOfADeletedSet() throws {
        let app = open()
        try app.play(biology.id, false, true)
        app.store.deleteSet(biology.id)
        let sets = app.store.sets
        let setOfCard = Dictionary(sets.flatMap { set in set.cards.map { ($0.id, set.id) } }, uniquingKeysWith: { first, _ in first })
        let stats = Stats(sessions: app.store.sessions, setOfCard: setOfCard, calendar: Calendar(identifier: .gregorian))
        let today = try #require(LocalDay(name: app.store.sessions[0].day))
        #expect(stats.topSets(in: .allTime, today: today).map(\.set) == [biology.id])
        #expect(stats.missedCards(in: .allTime, today: today).isEmpty)
    }

    @Test func anotherCurrentSetStays() throws {
        let app = open()
        try app.play(history.id, true)
        app.store.deleteSet(biology.id)
        #expect(app.store.appState.currentSet == history.id)
    }

    @Test func anUnknownSetChangesNothing() throws {
        open().store.deleteSet(UUID())
        #expect(try folder.names().isEmpty)
    }

    @Test func theLastSetCanGo() {
        let app = open()
        app.store.deleteSet(biology.id)
        app.store.deleteSet(history.id)
        #expect(open().store.sets.isEmpty)
    }

    @Test func aCardThatIsAlsoInAnotherSetKeepsItsProgress() {
        let app = open(), shared = biology.cards[0]
        app.store.sets[1].cards.append(shared)
        app.store.progress.cards = [shared.id: CardProgress(difficulty: 0.9, missed: true), biology.cards[1].id: CardProgress()]
        app.store.deleteSet(biology.id)
        #expect(Array(app.store.progress.cards.keys) == [shared.id])
    }

    /// The round is still open on Study while the set is deleted on Sets.
    @Test func deletedWhileItIsPlayed() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: biology.id))
        app.tap(true)
        app.store.deleteSet(biology.id)
        app.tap(false)
        app.engine.exit()
        #expect(app.store.progress.places.isEmpty && app.store.appState.currentSet == nil)
        #expect(app.store.sessions.map(\.answers.count) == [2])
    }

    /// The app dies after sets.json: the other files are still the old ones.
    @Test func diedBetweenTheFiles() throws {
        do {
            let app = open()
            try app.play(biology.id, false)
            app.store.drafts = [Draft(editing: biology)]
            let files = try ["progress.json", "draft.json", "app-state.json"].map { ($0, try folder.text($0)) }
            app.store.deleteSet(biology.id)
            for (name, text) in files { try folder.write(text, to: name) }
        }
        let app = open()
        #expect(app.store.problems.isEmpty && app.store.sets.map(\.id) == [history.id])
        #expect(app.keeper.continueRound(of: biology.id) == nil)
        try app.start(app.keeper.newRound(of: history.id))
        #expect(try app.finish().count == 4)
    }

    // MARK: Bring back

    @Test func onlyTheDeletedStarterSetsComeBack() throws {
        let app = open()
        try app.play(biology.id, false)
        try app.edit(history.id) { $0.name = "My history"; $0.cards.removeLast() }
        app.store.sets[1].folder = nil
        app.store.deleteSet(biology.id)
        app.store.folders = []
        app.store.bringBack([biology, history])
        let again = open()
        #expect(again.store.sets.map(\.name) == ["My history", "Biology"])
        #expect(again.store.sets.map(\.folder) == [nil, Folder.premade])
        #expect(again.store.sets[0].cards.count == 3 && again.store.sets[1].cards.map(\.id) == biology.cards.map(\.id))
        #expect(again.store.sets[1].isStarter && again.store.sets[1].lastStudied == nil)
        #expect(again.store.folders.map(\.id) == [Folder.premade] && again.store.folders.map(\.name) == ["Premade sets"])
        #expect(again.keeper.continueRound(of: biology.id) == nil && again.keeper.newRound(of: biology.id)?.missed == [])
    }

    @Test func aRenamedFolderStaysAsItIs() {
        let app = open()
        app.store.folders[0].name = "School"
        app.store.deleteSet(biology.id)
        app.store.bringBack([biology, history])
        #expect(app.store.folders.map(\.name) == ["School"] && app.store.sets.count == 2)
    }

    @Test func withNothingMissingNothingChanges() throws {
        open().store.bringBack([biology, history])
        #expect(try folder.names().isEmpty)
    }

    // MARK: The disk

    /// The files that may not be written at all, so their text must stay the same. Not the ones that block sets.json.
    private func files() throws -> [String: String] {
        let names = try folder.names().filter { !$0.hasPrefix("sets.json") && $0 != "folders.json" }
        return try Dictionary(uniqueKeysWithValues: names.map { ($0, try folder.text($0)) })
    }

    /// bringBack writes this one and puts it back. The order of the keys can change then, so this compares what it says.
    private func foldersFile() throws -> NSDictionary {
        try #require(JSONSerialization.jsonObject(with: Data(folder.text("folders.json").utf8)) as? NSDictionary)
    }

    /// Biology is there and was played, History and the folder are gone. Then sets.json cannot be written.
    private func expectNothingChanges(_ app: SetsApp) throws {
        let before = try files(), foldersBefore = try foldersFile()
        #expect(before.keys.sorted() == ["app-state.json", "draft.json", "progress.json", "sessions.json"])
        #expect(!app.store.deleteSet(biology.id))
        #expect(!app.store.bringBack([biology, history]))
        #expect(app.store.sets.map(\.id) == [biology.id] && app.store.folders.isEmpty)
        #expect(app.store.progress.places.map(\.set) == [biology.id] && app.store.progress.cards.count == 1)
        #expect(app.store.drafts.map(\.editing) == [biology.id] && app.store.appState.currentSet == biology.id)
        #expect(try files() == before && foldersFile() == foldersBefore)
        // Nothing to do is no failure.
        #expect(app.store.deleteSet(UUID()) && app.store.bringBack([biology]))
    }
    private func prepare(_ app: SetsApp) throws {
        try app.play(biology.id, false)
        app.store.drafts = [Draft(editing: biology)]
        #expect(app.store.deleteSet(history.id))
        app.store.folders = []
    }
    private func expectItWorks(_ app: SetsApp) {
        #expect(app.store.deleteSet(biology.id) && app.store.bringBack([history]))
        let store = open().store
        #expect(store.sets.map(\.id) == [history.id] && store.folders.map(\.id) == [Folder.premade])
        #expect(store.progress.cards.isEmpty && store.drafts.isEmpty && store.appState.currentSet == nil)
    }

    @Test func aFailedWriteChangesNothingAndALaterOneWorks() throws {
        let app = open()
        try prepare(app)
        try folder.block("sets.json.new")
        try expectNothingChanges(app)
        try folder.unblock("sets.json.new")
        expectItWorks(app)
    }

    @Test func setsThatCouldNotBeOpenedStayUntilTheNextStart() throws {
        try prepare(open())
        let sets = try folder.text("sets.json")
        try folder.unblock("sets.json")  // only removes the file
        try folder.block("sets.json")    // it cannot be opened, and not be kept aside either
        // Without the file the app shows the starter sets. Here that is only Biology.
        try expectNothingChanges(SetsApp(folder, [biology], clock))
        try folder.unblock("sets.json")
        try folder.write(sets, to: "sets.json")
        expectItWorks(open())
    }
}
