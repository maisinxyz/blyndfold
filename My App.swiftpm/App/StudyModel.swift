import Foundation
import Observation

/// What Study shows and what its buttons do. The rules are in `StudyTab`, `CardStack` and `SessionKeeper`.
/// `StudyTabView` makes a new one each time Study opens, also after a session. So the look is picked anew then, and
/// the stack never holds old cards: resets and edits happen on other tabs.
@MainActor @Observable
final class StudyModel {
    /// One card or cover on the screen. Its id is never used twice, so it can move or leave without being mistaken for another.
    struct Shown<Item>: Identifiable {
        let id: Int
        let place: Int  // cards: 0 is on top. Covers: 0 is in the middle, 1 the one to the right
        let item: Item
    }

    private(set) var tab: StudyTab
    /// The stack, the card on top first. Empty in the other looks.
    private(set) var cards: [Shown<StackCard>] = []
    private(set) var isFlipped = false

    private let store: Store, keeper: SessionKeeper
    @ObservationIgnored private var stack: CardStack?
    @ObservationIgnored private var firstCard = 0
    /// Goes up at each next set and down at each previous one. Its rest after dividing is the place in `tab.sets`.
    private(set) var middleCover: Int
    private static let behind = StudySettings().cardsBehind
    @ObservationIgnored private let clock: any SessionClock

    init(store: Store, keeper: SessionKeeper, clock: any SessionClock, isWide: Bool,
         random: inout some RandomNumberGenerator) {
        self.store = store
        self.keeper = keeper
        self.clock = clock
        let tab = StudyTab(sets: store.setList.sets, current: store.appState.currentSet, isWide: isWide, random: &random)
        self.tab = tab
        middleCover = Self.place(in: tab)
        newStack()
    }

    var current: StudySet? { tab.current }
    /// nil: there are no sets.
    var progress: SetProgress? { current.flatMap { keeper.progress(of: $0.id) } }
    /// With one set the arrows would lead to the same set.
    var canChange: Bool { tab.sets.count > 1 }

    // MARK: Which set

    func next() { go { $0.next() } by: { _ in 1 } }
    func previous() { go { $0.previous() } by: { _ in -1 } }

    /// What a swipe on a cover came to: 1, -1 or 0.
    func go(by step: Int) {
        if step > 0 { next() } else if step < 0 { previous() }
    }

    /// A tile. It is one of the next sets in the order, so the covers move on by that many.
    func choose(_ id: UUID) {
        go { $0.select(id) } by: { (Self.place(in: $0) - Self.place(in: self.tab) + $0.sets.count) % $0.sets.count }
    }

    private func go(_ move: (inout StudyTab) -> Void, by steps: (StudyTab) -> Int) {
        var new = tab
        move(&new)
        guard let set = new.current, set.id != tab.current?.id else { return }
        stack?.left()  // before the choice: it still belongs to the old set
        middleCover += steps(new)
        tab = new
        store.choose(set.id)
        newStack()
    }

    /// The cover in the middle, two on each side. The outer ones are off the screen, ready to slide in.
    var covers: [Shown<StudySet>] {
        let count = tab.sets.count
        guard count > 0 else { return [] }
        return (canChange ? -2...2 : 0...0).map { step in
            let id = middleCover + step
            return Shown(id: id, place: step, item: tab.sets[((id % count) + count) % count])
        }
    }

    private static func place(in tab: StudyTab) -> Int { tab.sets.firstIndex { $0.id == tab.current?.id } ?? 0 }

    // MARK: The cards

    func flip() { stack?.tap() }

    /// The card on top was thrown away, to either side.
    func nextCard() {
        guard !cards.isEmpty else { return }
        firstCard += 1  // before the stack tells what shows now
        stack?.swipe()
    }

    private func newStack() {
        stack = nil
        if tab.look == .cards, let set = current {
            let new = CardStack(keeper.flipRound(of: set.id), keeper: keeper, clock: clock)
            new.onChange = { [weak self] in self?.showStack() }
            stack = new
        }
        firstCard += 1 + Self.behind  // past every card that shows now
        showStack()
    }

    private func showStack() {
        cards = (stack?.cards ?? []).enumerated().map { Shown(id: firstCard + $0.offset, place: $0.offset, item: $0.element) }
        isFlipped = stack?.isFlipped ?? false
    }

    // MARK: Leaving

    /// Study or the app is left. The next touch is a sitting of its own.
    func left() { stack?.left() }

    /// What Continue or Start opens. It saves the place of the cards first, so the questions go on where they are.
    func roundToStart() -> RoundRequest? {
        left()
        return current.flatMap { keeper.continueRound(of: $0.id) ?? keeper.newRound(of: $0.id) }
    }

    // MARK: No sets

    /// Brings the starter sets back and gives their folder to open. By its id, so it may have another name.
    /// nil: they could not be saved. `store.problems` says why.
    func starterFolder(bringingBack starterSets: [StudySet]) -> UUID? {
        store.bringBack(starterSets) ? Folder.premade : nil
    }
}
