import Foundation
import Testing
@testable import Logic

/// folders.json, draft.json and version 2 of sets.json (engineering-spec 3.8, 3.9, 4.3).
@MainActor
struct StoreFoldersAndDraftsTests {
    private let folder: TestFolder
    private let starters = [testSet("Biology"), testSet("History")]
    private let day = Date(timeIntervalSince1970: 1_798_000_000.123)

    init() throws { folder = try TestFolder() }

    /// Like opening the app again.
    private func open() -> Store { Store(folder: folder.url, starterSets: starters) }

    // MARK: A new user

    @Test func aNewUserHasOneFolderWithTheStarterSets() throws {
        let store = open()
        #expect(store.folders.map(\.id) == [Folder.premade] && store.folders.map(\.name) == ["Premade sets"])
        #expect(store.sets.map(\.folder) == [Folder.premade, Folder.premade])
        #expect(store.drafts.isEmpty)
        #expect(store.problems.isEmpty)
        #expect(try folder.names().isEmpty)  // nothing is written until something changes
    }

    /// The id is in the files of every user, so it can never change.
    @Test func theIdOfPremadeSetsIsFixed() {
        #expect(Folder.premade.uuidString == "A1000000-0000-0000-0000-000000000000")
    }

    // MARK: Saving

    @Test func foldersAreSavedAtOnce() throws {
        let midterms = Folder(id: UUID(), name: "Midterms", made: day)
        open().folders.append(midterms)
        #expect(try folder.names() == ["folders.json"])
        let again = open()
        #expect(again.folders.map(\.id) == [Folder.premade, midterms.id])
        #expect(again.folders.last?.name == "Midterms" && again.folders.last?.made == day)
        #expect(again.problems.isEmpty)
    }

    @Test func allFoldersDeletedStaysThatWay() {
        open().folders = []
        #expect(open().folders.isEmpty)
    }

    @Test func draftsAreSavedAtOnce() throws {
        let card = Card(id: UUID(), kind: .trueFalse, prompt: "Osmosis", answer: "true", wrong: ["", "Half typed"])
        let cards = [DraftCard(id: card.id, card: card, originalWords: "Osmosis:", textAnswer: "Water moving")]
        open().drafts = [Draft(editing: nil, name: "Bus notes", cover: "contours", cards: cards, notes: "Osmosis:\n"),
                         Draft(editing: starters[0].id, name: "Biology", cover: "waves", cards: [], notes: "")]
        #expect(try folder.names() == ["draft.json"])
        let again = open()
        #expect(again.problems.isEmpty)
        #expect(again.drafts.map(\.editing) == [nil, starters[0].id])
        let new = try #require(again.drafts.first)
        #expect(new.name == "Bus notes" && new.cover == "contours" && new.notes == "Osmosis:\n")
        let saved = try #require(new.cards.first)
        #expect(saved.id == card.id && saved.originalWords == "Osmosis:" && saved.textAnswer == "Water moving")
        #expect(saved.card.id == card.id && saved.card.kind == .trueFalse && saved.card.wrong == ["", "Half typed"])
    }

    // MARK: Broken files

    @Test func brokenFoldersAndDraftsStartFreshAndTheSetsStay() throws {
        open().sets[0].name = "My biology"
        try folder.write("{", to: "folders.json")
        try folder.write("{", to: "draft.json")
        let store = open()
        #expect(store.folders.map(\.id) == [Folder.premade] && store.drafts.isEmpty)
        #expect(store.sets.map(\.name) == ["My biology", "History"])
        #expect(store.problems.map(\.file) == ["Your folders", "Your unfinished sets"])
        #expect(store.problems.map(\.kind) == [.startedOver, .startedOver])
        #expect(try folder.names() == ["draft-unreadable-1.json", "folders-unreadable-1.json", "sets.json"])
        #expect(open().problems.isEmpty)  // told once
    }

    @Test func brokenSetsStartFreshInPremadeSets() throws {
        try folder.write("{", to: "sets.json")
        let store = open()
        #expect(store.problems.map(\.kind) == [.startedOver])
        #expect(store.sets.map(\.folder) == [Folder.premade, Folder.premade])
    }

    // MARK: Version 1 of sets.json, from before there were folders

    private func oldSet(_ name: String, isStarter: Bool, folder: String = "") -> String {
        """
        {"id":"\(UUID())","name":"\(name)","cover":"waves",\(folder)"isStarter":\(isStarter),"made":819692800.123,"lastStudied":819692860.5,
         "cards":[{"id":"\(UUID())","kind":"thisOrThat","prompt":"Größe?","answer":"A","wrong":["B"]}]}
        """
    }

    @Test func starterSetsOfAnEarlierBuildGoIntoPremadeSets() throws {
        let own = UUID()
        let sets = [oldSet("Biology", isStarter: true), oldSet("Empty", isStarter: true, folder: "\"folder\":null,"),
                    oldSet("Moved", isStarter: true, folder: "\"folder\":\"\(own)\","), oldSet("Mine", isStarter: false)]
        let old = "{\"version\":1,\"content\":[\(sets.joined(separator: ","))]}"
        try folder.write(old, to: "sets.json")

        let store = open()
        #expect(store.problems.isEmpty)
        #expect(store.sets.map(\.name) == ["Biology", "Empty", "Moved", "Mine"])
        #expect(store.sets.map(\.folder) == [Folder.premade, Folder.premade, own, nil])
        #expect(store.sets.map(\.isStarter) == [true, true, true, false])
        #expect(store.sets[0].made == Date(timeIntervalSinceReferenceDate: 819_692_800.123))
        #expect(store.sets[0].lastStudied == Date(timeIntervalSinceReferenceDate: 819_692_860.5))
        #expect(store.sets[0].cards.first?.prompt == "Größe?" && store.sets[0].cards.first?.wrong == ["B"])
        #expect(try folder.names() == ["sets.json"] && folder.text("sets.json") == old)  // only read, not written
    }

    /// The step runs once: a starter set taken out of the folder later stays out.
    @Test func aStarterSetTakenOutOfTheFolderStaysOut() throws {
        try folder.write("{\"version\":1,\"content\":[\(oldSet("Biology", isStarter: true))]}", to: "sets.json")
        open().sets[0].folder = nil
        #expect(try folder.text("sets.json").contains("\"version\":2"))
        let again = open()
        #expect(again.sets.map(\.name) == ["Biology"] && again.sets.map(\.folder) == [nil])
        #expect(again.problems.isEmpty)
    }

    @Test(arguments: ["{}", "[1]", "[{\"isStarter\":true}]"])
    func damagedOldSetsStartFresh(content: String) throws {
        try folder.write("{\"version\":1,\"content\":\(content)}", to: "sets.json")
        let store = open()
        #expect(store.problems.map(\.kind) == [.startedOver])
        #expect(store.sets.map(\.name) == ["Biology", "History"])
        #expect(try folder.names() == ["sets-unreadable-1.json"])
    }
}
