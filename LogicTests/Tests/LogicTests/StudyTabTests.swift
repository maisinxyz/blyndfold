import Foundation
import Testing
@testable import Logic

struct StudyTabTests {
    private let sets = ["Biology", "Chemistry", "Physics", "History", "Art"].map { testSet($0) }

    private func tab(_ sets: [StudySet], current: UUID? = nil, isWide: Bool = false, random: UInt64 = 1) -> StudyTab {
        var random = RepeatingRandom(state: random)
        return StudyTab(sets: sets, current: current, isWide: isWide, random: &random)
    }
    private func set(flashcards: Int, others: Int) -> StudySet {
        var set = testSet("Mixed", cards: flashcards + others)
        for index in 0..<flashcards { set.cards[index].kind = .flashcard }
        return set
    }

    // MARK: The look

    @Test func anyLookCanCome() {
        #expect(Set((1...50).map { tab(sets, random: $0).look }) == Set(StudyLook.allCases))
    }

    @Test func aSetOfMostlyFlashcardsOpensWithTheStack() {
        for random in UInt64(1)...30 { #expect(tab([set(flashcards: 3, others: 2)], random: random).look == .cards) }
        #expect((1...50).contains { tab([set(flashcards: 2, others: 2)], random: $0).look != .cards })  // half is not more than half
        // The set that shows decides, not the first one.
        #expect((1...50).contains { tab([set(flashcards: 3, others: 0), sets[0]], current: sets[0].id, random: $0).look != .cards })
    }

    @Test func aWideScreenAlwaysShowsTheCover() {
        for random in UInt64(1)...30 { #expect(tab([set(flashcards: 3, others: 0)], isWide: true, random: random).look == .cover) }
    }

    @Test func theLookStaysWhileGoingThroughTheSets() {
        var tab = tab(sets)
        let look = tab.look
        for _ in 0..<5 { tab.next(); #expect(tab.look == look) }
    }

    // MARK: The arrows and the tiles

    @Test func theArrowsGoRoundInTheGivenOrder() {
        var tab = tab(sets, current: sets[3].id)
        var names: [String?] = []
        for _ in 0..<5 { names.append(tab.current?.name); tab.next() }
        #expect(names == ["History", "Art", "Biology", "Chemistry", "Physics"] && tab.current?.name == "History")
        tab.select(sets[0].id)
        tab.previous()
        #expect(tab.current?.name == "Art")
    }

    @Test func theTilesAreTheNextThree() {
        #expect(tab(sets, current: sets[3].id).tiles.map(\.name) == ["Art", "Biology", "Chemistry"])
        #expect(tab(Array(sets.prefix(4))).tiles.map(\.name) == ["Chemistry", "Physics", "History"])
        #expect(tab(Array(sets.prefix(3))).tiles.map(\.name) == ["Chemistry", "Physics"])
        #expect(tab([sets[0]]).tiles.isEmpty)
    }

    @Test func aCurrentSetThatIsGoneGivesTheFirst() {
        #expect(tab(sets, current: UUID()).current?.name == "Biology")
        #expect(tab(sets).current?.name == "Biology")
        var tab = tab(sets, current: sets[1].id)
        tab.select(UUID())
        #expect(tab.current?.name == "Chemistry")
    }

    @Test func withoutSets() {
        var empty = tab([], current: UUID())
        empty.next()
        empty.previous()
        #expect(empty.current == nil && empty.tiles.isEmpty)
        empty.update(sets: sets)  // the starter sets were brought back
        #expect(empty.current?.name == "Biology")
        empty.update(sets: [])
        #expect(empty.current == nil && empty.sets.isEmpty)
    }

    /// Studying Physics moves it to the front of the lists, but not here.
    @Test func freshSetsKeepTheOrder() {
        var tab = tab(sets, current: sets[2].id)
        var fresh = [sets[2], sets[0], testSet("New"), sets[3], sets[4]]  // Chemistry was deleted
        fresh[0].name = "Physics 2"
        tab.update(sets: fresh)
        #expect(tab.sets.map(\.name) == ["Biology", "Physics 2", "History", "Art", "New"] && tab.current?.name == "Physics 2")
        tab.update(sets: fresh.filter { $0.id != sets[2].id })
        #expect(tab.current?.name == "Biology")
    }

    @Test func aFileWithTheSameSetTwiceShowsItOnce() {
        #expect(tab([sets[0], sets[0], sets[1]]).sets.map(\.name) == ["Biology", "Chemistry"])
    }
}
