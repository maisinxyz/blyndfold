import Foundation
import Testing
@testable import Logic

/// Drafts are kept as they are typed (engineering-spec 3.8).
@MainActor
struct DraftStoreTests {
    private let folder: TestFolder
    private let starters = [testSet("Biology"), testSet("History")]

    init() throws { folder = try TestFolder() }

    /// Like opening the app again.
    private func open() -> Store { Store(folder: folder.url, starterSets: starters) }

    @Test func aNewSetComesBackAsItWasTyped() {
        let store = open()
        var draft = store.newSetDraft()
        #expect(draft.cards.count == 3 && store.drafts.isEmpty)
        draft.name = "Bus notes"
        store.keepDraft(draft)
        draft.cards[0][.prompt] = "Osmosis"
        store.keepDraft(draft)
        let again = open()
        #expect(again.drafts.count == 1)
        #expect(again.newSetDraft().name == "Bus notes" && again.newSetDraft().cards.map(\.id) == draft.cards.map(\.id))
        #expect(again.newSetDraft().cards[0].card.prompt == "Osmosis")
    }

    @Test func notesWithoutCardsAreKept() {
        let store = open()
        var draft = store.newSetDraft()
        draft.notes = "Osmosis:"
        store.keepDraft(draft)
        #expect(open().newSetDraft().notes == "Osmosis:")
    }

    @Test func anUntouchedDraftIsNotKept() throws {
        let store = open()
        store.keepDraft(store.newSetDraft())
        store.keepDraft(try #require(store.draft(editing: starters[0].id)))
        #expect(store.drafts.isEmpty)
        #expect(try folder.names().isEmpty)  // nothing is written for it either
    }

    @Test func aDraftThatWasEmptiedAgainGoes() {
        let store = open()
        var draft = store.newSetDraft()
        draft.cards[0][.prompt] = "Osmosis"
        draft.cards[0][.wrong(0)] = "x"
        store.keepDraft(draft)
        #expect(store.drafts.count == 1)
        draft.cards[0][.prompt] = ""
        draft.cards[0][.wrong(0)] = ""
        store.keepDraft(draft)
        #expect(store.drafts.isEmpty && open().drafts.isEmpty)
    }

    @Test func smallChangesAreKept() throws {
        let store = open()
        var cover = store.newSetDraft()
        cover.cover = "rays"
        store.keepDraft(cover)
        var kind = try #require(store.draft(editing: starters[0].id))
        kind.cards[0].changeKind(to: .flashcard)
        store.keepDraft(kind)
        var order = try #require(store.draft(editing: starters[1].id))
        order.moveCard(order.cards[0].id, to: 2)
        store.keepDraft(order)
        #expect(open().drafts.map(\.editing) == [nil, starters[0].id, starters[1].id])
    }

    @Test func eachEditHasItsOwnDraft() throws {
        let store = open()
        var new = store.newSetDraft()
        new.name = "Bus notes"
        store.keepDraft(new)
        var edit = try #require(store.draft(editing: starters[0].id))
        #expect(edit.name == "Biology" && edit.cards.map(\.id) == starters[0].cards.map(\.id))
        edit.name = "My biology"
        store.keepDraft(edit)

        let again = open()
        #expect(again.newSetDraft().name == "Bus notes")
        #expect(again.draft(editing: starters[0].id)?.name == "My biology")
        #expect(again.draft(editing: starters[1].id)?.name == "History")
        #expect(again.sets.map(\.name) == ["Biology", "History"])  // the set itself only changes on Save

        again.discardDraft(editing: starters[0].id)
        #expect(again.draft(editing: starters[0].id)?.name == "Biology" && again.newSetDraft().name == "Bus notes")
        again.discardDraft(editing: nil)
        #expect(open().drafts.isEmpty)
    }

    @Test func aDeletedSetCannotBeEdited() throws {
        let store = open()
        var draft = try #require(store.draft(editing: starters[0].id))
        draft.name = "My biology"
        store.keepDraft(draft)
        store.sets.removeFirst()
        #expect(store.draft(editing: starters[0].id) == nil)
        #expect(store.draft(editing: UUID()) == nil)
        store.keepDraft(draft)  // could never be opened again
        #expect(store.drafts.isEmpty)
    }

    @Test func twoDraftsForOneSetBecomeOne() {
        let store = open()
        var draft = Draft.new()
        draft.name = "First"
        store.drafts = [draft, draft]
        draft.name = "Second"
        store.keepDraft(draft)
        #expect(store.drafts.map(\.name) == ["Second"])
    }

    // MARK: The notes that already became cards

    private var made: DraftCard { DraftCard(Card(id: UUID(), kind: .flashcard, prompt: "Osmosis", answer: "Water moving", wrong: [])) }

    @Test func usedNotesSurviveClosingTheApp() {
        let store = open()
        var draft = store.newSetDraft()
        draft.notes = "Osmosis: water moving"
        draft.addCards([made])
        store.keepDraft(draft)
        var again = open().newSetDraft()
        #expect(again.notesToUse.isEmpty)
        again.notes += "\nCell: small"
        #expect(again.notesToUse == "Cell: small")
    }

    @Test func aDraftWithNotesAndCardsRemovedIsNotKept() {
        let store = open()
        var draft = store.newSetDraft()
        draft.notes = "Osmosis: water moving"
        draft.addCards([made])
        store.keepDraft(draft)
        draft.notes = ""
        draft.cards = Draft.new().cards
        store.keepDraft(draft)
        #expect(store.drafts.isEmpty)
    }

    /// Written before there was `usedNotes`.
    @Test func anOldDraftFileStillLoads() throws {
        let id = UUID()
        try folder.write("""
            {"version":1,"content":[{"name":"Bus notes","cover":"rays","notes":"Osmosis: water",
             "cards":[{"id":"\(id)","card":{"id":"\(id)","kind":"flashcard","prompt":"Osmosis","answer":"Water","wrong":[]}}]}]}
            """, to: "draft.json")
        let store = open()
        #expect(store.problems.isEmpty)
        let draft = store.newSetDraft()
        #expect(draft.name == "Bus notes" && draft.cards.map(\.id) == [id])
        #expect(draft.usedNotes == nil && draft.notesToUse == "Osmosis: water")
    }
}
