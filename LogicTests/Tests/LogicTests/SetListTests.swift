import Foundation
import Testing
@testable import Logic

/// The order of sets and what a folder shows (engineering-spec 3.9, ui-spec 3.12, 4.2).
struct SetListTests {
    private let midterms = Folder(id: UUID(), name: "Midterms", made: Date(timeIntervalSince1970: 500))
    private var folders: [Folder] { [midterms, Folder.premadeSets] }

    private func set(_ name: String, folder: UUID? = nil, made: Double = 0, studied: Double? = nil, cards: Int = 1) -> StudySet {
        var set = testSet(name, cards: cards)
        set.folder = folder
        set.cover = "cover of \(name)"
        set.made = Date(timeIntervalSince1970: made)
        set.lastStudied = studied.map(Date.init(timeIntervalSince1970:))
        return set
    }

    @Test func lastStudiedFirstThenNeverStudiedNewestFirst() {
        let sets = [set("new, old", made: 10), set("studied long ago", made: 900, studied: 100), set("new, newest", made: 999), set("just studied", made: 1, studied: 200)]
        #expect(SetList(sets: sets, folders: []).sets.map(\.name) == ["just studied", "studied long ago", "new, newest", "new, old"])
    }

    @Test func tiesStayInTheOrderOfTheFile() {
        let new = (0..<40).map { set("new \($0)", made: 5) }
        let studied = (0..<40).map { set("studied \($0)", made: Double($0), studied: 7) }
        #expect(SetList(sets: new + studied, folders: []).sets.map(\.id) == (studied + new).map(\.id))
    }

    @Test func foldersOldestFirst() {
        let newer = Folder(id: UUID(), name: "Finals", made: Date(timeIntervalSince1970: 600))
        let twin = Folder(id: UUID(), name: "Midterms", made: midterms.made)
        let list = SetList(sets: [], folders: [newer, midterms, twin, Folder.premadeSets])
        #expect(list.folders.map(\.id) == [Folder.premade, midterms.id, twin.id, newer.id])
    }

    @Test func setsAreInTheirFolderOrInNone() {
        let gone = UUID()
        let sets = [set("a", folder: midterms.id, made: 1), set("b"), set("c", folder: gone), set("d", folder: midterms.id, made: 2)]
        let list = SetList(sets: sets, folders: folders)
        #expect(list.sets(in: midterms.id).map(\.name) == ["d", "a"])
        #expect(list.sets(in: Folder.premade).isEmpty)
        #expect(list.setsInNoFolder.map(\.name) == ["b", "c"])  // a folder that is gone counts as none
        #expect(list.sets(in: gone).isEmpty)                    // so c is not shown twice
    }

    @Test func theSizeInWords() {
        #expect(FolderSize([]).words == "0 sets, 0 cards")
        #expect(FolderSize([set("a", cards: 1)]).words == "1 set, 1 card")
        #expect(FolderSize([set("a", cards: 0)]).words == "1 set, 0 cards")
        #expect(FolderSize((0..<5).map { set("\($0)", cards: 15) }).words == "5 sets, 75 cards")
    }

    @Test @MainActor func oneCardIsNotCards() {
        let card = Bench.card(.trueFalse, 1)
        #expect(Bench.request([card]).startWords == "Start, 1 card")
        #expect(Bench.request([card, Bench.card(.trueFalse, 2)]).startWords == "Start, 2 cards")
        var state = SessionState()
        (state.phase, state.name, state.total, state.missedCount) = (.askingScope, "Biology", 1, 1)
        #expect(state.page?.text == ["Biology, 1 card"])
    }

    @Test(arguments: [(0, 0, 0), (2, 2, 0), (3, 3, 0), (4, 3, 1), (5, 3, 2)])
    func threeCoversAndHowManyMore(sets: Int, shown: Int, more: Int) {
        let covers = FolderCovers((0..<sets).map { set("\($0)") })
        #expect(covers.shown == (0..<shown).map { "cover of \($0)" })
        #expect(covers.more == more)
    }
}
