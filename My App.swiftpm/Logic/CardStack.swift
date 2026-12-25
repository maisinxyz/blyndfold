import Foundation

/// One card of the stack on Study.
struct StackCard: Identifiable, Equatable {
    let id: UUID  // of the card
    let words: CardWords
    let number, total: Int
    let wasMissed: Bool  // the last time it was asked

    var numberWords: String { SetProgress.words(card: number, of: total) }
}

/// The cards on Study: the round of the whole set, turned and swiped by hand (engineering-spec 3.9, D-132).
/// It gives no answers, but it moves the place that Continue uses, and the time counts.
/// Make a new one each time Study opens, another set is chosen, a session ended or the sets changed. Call `left` before.
@MainActor
final class CardStack {
    private struct Round {
        var place: Place
        let cards: [UUID: Card]
        let missed: Set<UUID>
    }

    private(set) var isFlipped = false
    /// Called after every touch.
    var onChange: () -> Void = {}

    private let keeper: any SessionKeeping, clock: any SessionClock
    private var picker: any CardPicking
    private let settings: StudySettings
    private var round: Round?
    private var finished: Round?  // the round before this one, back at its last card. Until this one is swiped
    private var sitting: UUID?    // from the first touch until the user leaves or the round ends
    private var time = FlipTime()

    /// `request` is `SessionKeeper.flipRound`. Without one, or without a card that can be asked, the stack is empty.
    init(_ request: RoundRequest?, keeper: any SessionKeeping, clock: any SessionClock, picker: any CardPicking = CardPicker(),
         settings: StudySettings = StudySettings()) {
        self.keeper = keeper
        self.clock = clock
        self.picker = picker
        self.settings = settings
        round = open(request)
    }

    /// The card on top and the ones behind it. Fewer near the end of the round, none when there is nothing to study.
    var cards: [StackCard] {
        guard let round else { return [] }
        let new = round.place.queue.enumerated().filter { !$0.element.isPractice }
        return new.enumerated().filter { $0.element.offset >= round.place.position }.prefix(1 + settings.cardsBehind)
            .compactMap { index, entry in
                let turn = entry.element
                return round.cards[turn.card].map { card in
                    StackCard(id: card.id, words: CardWords(card, shownAnswers: turn.shownAnswers), number: index + 1, total: new.count,
                              wasMissed: round.missed.contains(card.id))
                }
            }
    }

    // MARK: Touches

    /// Turns the card on top over, or back. Only this opens no round, so Start still asks about the missed cards. [P]
    func tap() {
        guard round != nil else { return }
        touch()
        isFlipped.toggle()
        save(.paused)
        onChange()
    }

    /// Either way: the next card. After the last one the round is finished, and the stack begins again. [P]
    func swipe() {
        guard let round else { return }
        touch()
        finished = nil
        move(to: round.place.flipped(forward: true))
        onChange()
    }

    /// The card before. Right after the end, the last card of the finished round. No screen has a control for it yet. [P]
    func back() {
        guard let place = (finished ?? round)?.place else { return }
        let new = finished == nil ? place.flipped(forward: false) : place
        guard finished != nil || new.position != place.position else { return }  // the first card stays
        round = finished ?? round
        finished = nil
        touch()
        move(to: new)
        onChange()
    }

    /// The user leaves Study, the app or these cards, or starts the questions. The next touch is a sitting of its own.
    func left() {
        guard sitting != nil else { return }
        time.stopped(at: clock.now)
        save(.left)
        endSitting()
    }

    // MARK: Inside

    private func touch() {
        time.touched(at: clock.now)
        guard sitting == nil else { return }
        sitting = UUID()
        save(.started)
    }

    private func move(to place: Place) {
        round?.place = place
        isFlipped = false
        save(.moved)
        guard place.isThrough, let snapshot else { return }
        save(.finished)
        endSitting()
        finished = round
        finished?.place = place.flipped(forward: false)
        // Its answers are counted now. If the user goes back into it, they must not count again.
        finished?.place.answers = []
        finished?.place.activeSeconds = 0
        round = open(keeper.nextRound(after: snapshot, onlyMissed: false))
    }

    private func endSitting() {
        round?.place.activeSeconds += time.seconds(at: clock.now)
        sitting = nil
        time = FlipTime()
    }

    private func open(_ request: RoundRequest?) -> Round? {
        guard let request, let set = request.set else { return nil }
        let round = SessionRound(of: request, picker: &picker)
        guard !round.isOver else { return nil }
        // `saved` is a stand-in: the keeper writes the real one.
        let place = Place(set: set, kind: .wholeSet, queue: round.queue, position: round.position, answers: round.answers,
                          activeSeconds: round.time.earlier, saved: request.place?.saved ?? .distantPast)
        return Round(place: place, cards: round.cards, missed: request.missed)
    }

    private var snapshot: RoundSnapshot? {
        guard let round, let sitting else { return nil }
        let place = round.place, seconds = time.seconds(at: clock.now)
        return RoundSnapshot(session: sitting, set: place.set, kind: .flipping, queue: place.queue, position: place.position, answers: place.answers,
                             roundSeconds: place.activeSeconds + seconds, sessionSeconds: seconds)
    }
    private func save(_ event: SessionEvent) {
        if let snapshot { keeper.keep(snapshot, because: event) }
    }
}
