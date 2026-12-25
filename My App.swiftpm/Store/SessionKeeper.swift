import Foundation

/// Saves what the session engine hands over. One round can take several sittings, and each sitting gets its own record.
/// This file: the records. SessionKeeper+Progress.swift: places, difficulty and missed cards. SessionKeeper+Rounds.swift: what to start.
@MainActor
final class SessionKeeper: SessionKeeping {
    /// From start or Continue until left or finished.
    struct Sitting {
        var id: UUID
        var start: Date
        var day: String
        var earlier: Int  // how many answers of the round were given in sittings before this one
        var cardsBefore: [UUID: CardProgress]  // difficulty and missed cards when it started
        var wasPlayed = false  // anything was answered, also practice, or a card on Study was swiped
        var isOver = false
    }

    let store: Store
    let date: () -> Date
    private let calendar: () -> Calendar  // asked each time, because the time zone can change while the app runs
    private var sitting: Sitting?

    init(store: Store, date: @escaping () -> Date, calendar: @escaping () -> Calendar) {
        self.store = store
        self.date = date
        self.calendar = calendar
    }

    func keep(_ round: RoundSnapshot, because event: SessionEvent) {
        // Only `started` begins a sitting. The cards on Study can say `left` after the questions have started, and that must not
        // push out the sitting that runs: its next save would take its new answers for old ones.
        if case .started = event, sitting?.id != round.session { sitting = newSitting(round) }
        guard var sitting, sitting.id == round.session, !sitting.isOver else { return }  // the end counts once

        // With no new card left this is the end. So the last answer and `finished` are one write, and a kill cannot come between them.
        var isFinished = !round.queue.dropFirst(round.position).contains { !$0.isPractice }, isStart = false, answer: AnswerRecord?
        switch event {
        case .started:
            isStart = true
            noteStart(of: round, at: sitting.start)
        case .answered(let new):
            answer = new
            sitting.wasPlayed = true
        case .moved:  // practice, a card that keeps its old answer, or a swipe on Study
            if round.kind == .flipping, !sitting.wasPlayed { isStart = true }  // only the first swipe opens the round, not turning a card
            sitting.wasPlayed = true
        case .paused: break
        case .left: sitting.isOver = true
        case .finished: isFinished = true
        }
        if isFinished { sitting.isOver = true }

        // The record first, so no answer is lost if the app dies between the two files. Then the place does not know the last
        // answer: that card is asked again, and Stats counts it twice. If it was the last card, the round is there as finished twice
        // too, but the streak counts days, not rounds. Very rare, and the score and difficulty stay right.
        saveRecord(of: round, sitting, isFinished: isFinished)
        saveProgress(of: round, sitting, isStart: isStart, answer: answer, isFinished: isFinished)
        self.sitting = sitting
    }

    private func newSitting(_ round: RoundSnapshot) -> Sitting {
        let now = date()
        return Sitting(id: round.session, start: now, day: LocalDay(now, calendar: calendar()).name, earlier: round.answers.count,
                       cardsBefore: store.progress.cards)
    }

    /// The set moves to the front of the lists. Picked cards from several sets move all of those, but not the set on Study.
    private func noteStart(of round: RoundSnapshot, at now: Date) {
        let cards = Set(round.queue.map(\.card))
        var sets = store.sets
        for index in sets.indices where sets[index].id == round.set
            || (round.set == nil && sets[index].cards.contains { cards.contains($0.id) }) {
            sets[index].lastStudied = now
        }
        store.sets = sets
        // While the real sets could not be opened, this can be a starter set the user deleted.
        if store.setsWereOpened, let set = round.set, sets.contains(where: { $0.id == set }) { store.appState.currentSet = set }
    }

    // MARK: Records

    private func saveRecord(of round: RoundSnapshot, _ sitting: Sitting, isFinished: Bool) {
        // Only listening and leaving is no session. Flipping never has answers, so there its time decides.
        guard sitting.wasPlayed || isFinished || (round.kind == .flipping && round.sessionSeconds > 0) else { return }
        // Only what was answered now. It can be empty: then the record is there for its time.
        let answers = Array(round.answers.dropFirst(sitting.earlier))
        let now = date(), today = LocalDay(now, calendar: calendar()).name
        var record = SessionRecord(id: sitting.id, set: round.set, kind: round.kind, start: sitting.start, end: max(sitting.start, now),
                                   day: sitting.day, activeSeconds: round.sessionSeconds, answers: answers, finished: isFinished,
                                   finishedDay: isFinished && today != sitting.day ? today : nil)
        if let index = store.sessions.lastIndex(where: { $0.id == sitting.id }) {
            // The tape can come off in the meantime, and the round does not know that.
            let peeled = Set(store.sessions[index].answers.filter(\.peeled).map(\.card))
            for place in record.answers.indices where peeled.contains(record.answers[place].card) { record.answers[place].peeled = true }
            store.sessions[index] = record
        } else {
            store.sessions.append(record)
        }
    }
}
