import Foundation
import Testing
@testable import Logic

/// Making, renaming, deleting and filling folders (engineering-spec 3.9, ui-spec 4.2).
@MainActor
struct FolderTests {
    private let folder: TestFolder
    private let starters = [testSet("Biology"), testSet("History")]
    private let day = Date(timeIntervalSince1970: 1_798_000_000.123)

    init() throws { folder = try TestFolder() }

    /// Like opening the app again.
    private func open() -> Store { Store(folder: folder.url, starterSets: starters) }

    @Test func makingAFolder() throws {
        let id = try #require(open().makeFolder(named: "  Midterms \n", now: day))
        let made = try #require(open().folders.last)
        #expect(made.id == id && made.name == "Midterms" && made.made == day)
        #expect(open().setList.folders.map(\.name) == ["Premade sets", "Midterms"])
    }

    @Test func aBlankNameMakesNothing() throws {
        #expect(open().makeFolder(named: "", now: day) == nil)
        #expect(open().makeFolder(named: " \n\t", now: day) == nil)
        #expect(try folder.names().isEmpty)
    }

    @Test func twoFoldersCanHaveTheSameName() {
        let store = open()
        #expect(store.makeFolder(named: "Midterms", now: day) != store.makeFolder(named: "Midterms", now: day))
        #expect(store.folders.map(\.name) == ["Premade sets", "Midterms", "Midterms"])
    }

    @Test func renaming() {
        open().renameFolder(Folder.premade, to: " School ")
        #expect(open().folders.map(\.name) == ["School"])
        #expect(open().folders.map(\.id) == [Folder.premade])
    }

    @Test func whatChangesNothingWritesNothing() throws {
        let store = open()
        store.renameFolder(Folder.premade, to: "  ")
        store.renameFolder(Folder.premade, to: "Premade sets")
        store.renameFolder(UUID(), to: "School")
        store.deleteFolder(UUID())
        store.move(set: starters[0].id, to: UUID())
        store.move(set: starters[0].id, to: Folder.premade)
        store.move(set: UUID(), to: nil)
        #expect(store.folders.map(\.name) == ["Premade sets"])
        #expect(store.sets.map(\.folder) == [Folder.premade, Folder.premade])
        #expect(try folder.names().isEmpty)
    }

    @Test func aSetMovesToOneFolderOrToNone() throws {
        let store = open()
        let midterms = try #require(store.makeFolder(named: "Midterms", now: day))
        store.move(set: starters[0].id, to: midterms)
        #expect(open().setList.sets(in: midterms).map(\.name) == ["Biology"])
        #expect(open().setList.sets(in: Folder.premade).map(\.name) == ["History"])
        store.move(set: starters[0].id, to: nil)
        #expect(open().setList.sets(in: midterms).isEmpty)
        #expect(open().setList.setsInNoFolder.map(\.name) == ["Biology"])
    }

    @Test func deletingAFolderKeepsItsSets() throws {
        let store = open()
        let midterms = try #require(store.makeFolder(named: "Midterms", now: day))
        store.move(set: starters[1].id, to: midterms)
        store.deleteFolder(Folder.premade)
        let again = open()
        #expect(again.folders.map(\.id) == [midterms])
        #expect(again.sets.map(\.name) == ["Biology", "History"])
        #expect(again.sets.map(\.folder) == [nil, midterms])
        #expect(again.sets[0].cards.count == 3)
    }

    @Test func theStatsOfAFolderFollowItsSets() {
        let store = open()
        let answer = AnswerRecord(card: starters[0].cards[0].id, result: .right, seconds: 2, peeled: false, mode: .manual)
        store.sessions = [SessionRecord(id: UUID(), set: starters[0].id, kind: .wholeSet, start: day, end: day, day: "2026-12-23", activeSeconds: 130, answers: [answer], finished: true)]
        #expect(store.stats(ofFolder: Folder.premade) == FolderStats(minutes: 2, percentRight: 100, questions: 1))
        store.move(set: starters[0].id, to: nil)
        #expect(store.stats(ofFolder: Folder.premade) == FolderStats(minutes: 0, percentRight: 0, questions: 0))
    }

    /// On a full phone the sets keep pointing to it, so the folder stays, and a later try works.
    @Test func aFolderStaysWhenTheSetsCannotBeSaved() throws {
        let store = open()
        store.folders = store.folders
        try folder.block("sets.json.new")
        #expect(!store.deleteFolder(Folder.premade) && store.folders.count == 1 && store.sets.allSatisfy { $0.folder == Folder.premade })
        try folder.unblock("sets.json.new")
        #expect(store.deleteFolder(Folder.premade) && store.problems.isEmpty)
        #expect(open().folders.isEmpty && open().sets.allSatisfy { $0.folder == nil })
    }
}
