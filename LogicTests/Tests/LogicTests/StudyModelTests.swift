import Foundation
import Testing
@testable import Logic

/// Study with the real engine, keeper and files.
@MainActor
struct StudyModelTests {
    private let folder: TestFolder, clock = FakeClock(), app: StudyBench
    private let sets = [flashcards("Biology"), flashcards("Chemistry"), flashcards("Physics"), testSet("History", cards: 5)]

    init() throws {
        folder = try TestFolder()
        app = StudyBench(folder, sets, clock)
        app.store.choose(sets[0].id)
    }
    /// Mostly flashcards, so it opens with the stack.
    private static func flashcards(_ name: String) -> StudySet {
        var set = testSet(name, cards: 5)
        for index in 0..<4 { set.cards[index].kind = .flashcard }
        return set
    }
    private func open(isWide: Bool = false) -> StudyModel {
        var random = RepeatingRandom(state: 1)
        return StudyModel(store: app.store, keeper: app.keeper, clock: clock, isWide: isWide, random: &random)
    }
    private func swipe(_ model: StudyModel, _ times: Int) {
        for _ in 0..<times {
            clock.advance(2)
            model.nextCard()
        }
    }

    // MARK: The cards

    @Test func aCardKeepsItsIdWhileItRises() {
        let model = open()
        let before = model.cards
        #expect(before.map(\.place) == [0, 1, 2] && before.map(\.item.number) == [1, 2, 3])
        swipe(model, 1)
        #expect(model.cards.map(\.item.number) == [2, 3, 4])
        #expect(model.cards.prefix(2).map(\.id) == before.suffix(2).map(\.id) && model.cards.map(\.place) == [0, 1, 2])
    }

    @Test func afterTheLastCardTheStackBeginsAgainWithNewIds() {
        let model = open()
        var used = Set(model.cards.map(\.id))
        swipe(model, 4)
        #expect(model.cards.map(\.item.number) == [5])
        used.formUnion(model.cards.map(\.id))
        swipe(model, 1)
        #expect(model.cards.map(\.item.number) == [1, 2, 3] && used.isDisjoint(with: model.cards.dropLast(3).map(\.id)))
        #expect(!used.contains(model.cards[0].id) && app.streak() == 1)
    }

    @Test func flippingShowsAndGoesBackWithTheNextCard() {
        let model = open()
        model.flip()
        #expect(model.isFlipped)
        swipe(model, 1)
        #expect(!model.isFlipped)
    }

    // MARK: Leaving the stack

    @Test func theQuestionsGoOnAtTheCardOnTop() throws {
        let model = open()
        swipe(model, 3)
        app.engine.start(try #require(model.roundToStart()))
        #expect(app.engine.state.card?.id == sets[0].cards[3].id)
        let sessions = app.store.sessions
        #expect(sessions.count == 1 && sessions[0].kind == .flipping && sessions[0].activeSeconds > 0)
        model.left()  // Study goes away after the questions began
        #expect(app.store.sessions.count == 1)
    }

    @Test func anotherSetSavesTheOldStackFirst() {
        let model = open()
        swipe(model, 2)
        model.next()
        #expect(model.current?.name == "Chemistry" && app.store.appState.currentSet == sets[1].id && model.cards[0].item.number == 1)
        clock.advance(60)
        #expect(app.store.sessions.count == 1)
        model.previous()
        #expect(model.cards[0].item.number == 3 && app.store.appState.currentSet == sets[0].id)
        swipe(model, 1)
        #expect(app.store.sessions.count == 2)  // a sitting of its own
    }

    @Test func leavingTheAppAndComingBack() {
        let model = open()
        swipe(model, 1)
        model.left()
        clock.advance(500)
        swipe(model, 1)
        #expect(app.store.sessions.count == 2 && model.cards[0].item.number == 3)
        #expect(app.store.sessions.allSatisfy { $0.activeSeconds <= 30 })
    }

    @Test func afterASessionANewOneShowsItsPlace() throws {
        app.engine.start(try #require(open().roundToStart()))
        app.engine.exit()
        #expect(open().cards.first?.item.number == app.keeper.progress(of: sets[0].id)?.card)
    }

    // MARK: Sets and covers

    @Test func theLookOfAWideScreenHasNoStack() {
        let model = open(isWide: true)
        #expect(model.tab.look == .cover && model.cards.isEmpty && !model.covers.isEmpty)
        model.flip()
        model.nextCard()
        #expect(app.store.sessions.isEmpty)
    }

    @Test func theCoversMoveOnAndGoAround() {
        let model = open(isWide: true)
        func names() -> [String] { model.covers.map(\.item.name) }
        let start = names()
        #expect(model.covers.map(\.place) == [-2, -1, 0, 1, 2] && start[2] == model.current?.name)
        let middle = model.covers[2].id
        model.previous()
        #expect(model.covers[2].id == middle - 1 && names()[2] == start[1] && model.current?.name == start[1])
        for _ in 0..<9 {
            model.next()
            #expect(names()[2] == model.current?.name && names()[3] == model.tab.tiles[0].name)
        }
    }

    @Test func aSwipeOnACoverThatWasTooShortChangesNothing() {
        let model = open(isWide: true), first = model.middleCover
        model.go(by: 0)
        #expect(model.middleCover == first && model.current?.id == sets[0].id)
        model.go(by: 1)
        #expect(model.middleCover == first + 1 && app.store.appState.currentSet == model.current?.id)
        model.go(by: -1)
        #expect(model.current?.id == sets[0].id)
    }

    @Test func aTileIsTheCurrentSetThen() throws {
        let model = open(isWide: true)
        let tile = try #require(model.tab.tiles.last), middle = model.covers[2].id
        model.choose(tile.id)
        #expect(model.current?.id == tile.id && model.covers[2].item.id == tile.id && model.covers[2].id == middle + 3)
        #expect(app.store.appState.currentSet == tile.id)
        model.choose(UUID())
        #expect(model.current?.id == tile.id)
    }

    @Test func oneSetStaysWhereItIs() {
        for set in sets.dropFirst() { app.store.deleteSet(set.id) }
        let model = open()
        swipe(model, 1)
        let cards = model.cards.map(\.id)
        model.next()
        #expect(!model.canChange && model.covers.count == 1 && model.cards.map(\.id) == cards)
    }

    @Test func aSetWithNothingToAskHasNoCardsAndNoRound() {
        app.store.sets.append(testSet("Empty", cards: 0))
        let model = open(isWide: true)
        model.choose(app.store.sets[4].id)
        #expect(model.current?.name == "Empty" && model.progress?.canStart == false && model.roundToStart() == nil)
    }

    // MARK: No sets

    @Test func theStarterSetsComeBackInTheirFolder() {
        for set in sets { app.store.deleteSet(set.id) }
        app.store.deleteFolder(Folder.premade)
        let model = open()
        #expect(model.current == nil && model.progress == nil && model.cards.isEmpty && model.covers.isEmpty && model.roundToStart() == nil)
        model.next()
        #expect(model.starterFolder(bringingBack: sets) == Folder.premade)
        #expect(app.store.setList.sets(in: Folder.premade).count == 4)
    }

    @Test func aFolderWithAnotherNameIsFoundToo() {
        app.store.renameFolder(Folder.premade, to: "School")
        for set in sets { app.store.deleteSet(set.id) }
        #expect(open().starterFolder(bringingBack: sets) == Folder.premade)
        #expect(app.store.folders.map(\.name) == ["School"])
    }
}
