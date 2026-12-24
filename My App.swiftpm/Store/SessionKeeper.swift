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
        var position: Int
        var wasPlayed = false  // anything was answered: a new card, practice or a correction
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
        var sitting = sitting ?? newSitting(round)
        if sitting.id != round.session { sitting = newSitting(round) }
        guard !sitting.isOver else { return }  // the end counts once

        var isFinished = false, answer: AnswerRecord?
        switch event {
        case .started: noteStart(of: round, at: sitting.start)
        case .answered(let new):
            answer = new
            sitting.wasPlayed = true
            correctEarlier(new, in: round, sitting)
        case .moved:  // forward: practice, or a card that keeps its old answer. Backward: only Previous question
            if round.position > sitting.position { sitting.wasPlayed = true }
        case .paused: break
        case .left: sitting.isOver = true
        case .finished:
            isFinished = true
            sitting.isOver = true
        }
        sitting.position = round.position

        // The record first, so no answer is lost if the app dies between the two files. Then the place does not know the last
        // answer: that card is asked again, and Stats counts it twice. Very rare, and the score and difficulty stay right.
        saveRecord(of: round, sitting, isFinished: isFinished)
        saveProgress(of: round, sitting, answer: answer, isFinished: isFinished)
        self.sitting = sitting
    }

    private func newSitting(_ round: RoundSnapshot) -> Sitting {
        let now = date()
        return Sitting(id: round.session, start: now, day: LocalDay(now, calendar: calendar()).name, earlier: round.answers.count,
                       cardsBefore: store.progress.cards, position: round.position)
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
        if let set = round.set, sets.contains(where: { $0.id == set }) { store.appState.currentSet = set }
    }

    // MARK: Records

    /// A corrected answer from a sitting before this one belongs in the record of that sitting. After a reset that is gone.
    private func correctEarlier(_ answer: AnswerRecord, in round: RoundSnapshot, _ sitting: Sitting) {
        guard round.answers.prefix(sitting.earlier).contains(where: { $0.card == answer.card }) else { return }
        // The newest record with this card is the one of this round: a card has one first try per round.
        for index in store.history.sessions.indices.reversed() {
            let record = store.history.sessions[index]
            guard record.set == round.set, record.kind == round.kind,
                  let place = record.answers.firstIndex(where: { $0.card == answer.card }) else { continue }
            store.history.sessions[index].answers[place] = answer
            return
        }
    }

    private func saveRecord(of round: RoundSnapshot, _ sitting: Sitting, isFinished: Bool) {
        // Only listening and leaving is no session. Flipping never has answers, so there its time decides.
        guard sitting.wasPlayed || isFinished || (round.kind == .flipping && round.sessionSeconds > 0) else { return }
        // Only what was answered now. It can be empty: then the record is there for its time.
        let answers = Array(round.answers.dropFirst(sitting.earlier))
        let record = SessionRecord(id: sitting.id, set: round.set, kind: round.kind, start: sitting.start, end: max(sitting.start, date()),
                                   day: sitting.day, activeSeconds: round.sessionSeconds, answers: answers)
        var history = store.history
        if let index = history.sessions.lastIndex(where: { $0.id == sitting.id }) {
            history.sessions[index] = record
        } else {
            history.sessions.append(record)
        }
        if isFinished { history.finished.insert(sitting.id) }
        store.history = history
    }
}
