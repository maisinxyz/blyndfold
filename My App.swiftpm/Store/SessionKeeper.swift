import Foundation

/// Saves what the session engine hands over: one record per sitting, the place, and at the end the difficulty and missed cards.
/// The rounds to start are built in SessionKeeper+Rounds.swift.
@MainActor
final class SessionKeeper: SessionKeeping {
    /// From start or Continue until left or finished.
    private struct Sitting {
        var id: UUID
        var start: Date
        var day: String
        var earlier: Int  // how many answers of the round were given in sittings before this one
        var isOver = false
    }

    let store: Store
    private let date: () -> Date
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

        var isFinished = false
        switch event {
        case .started: noteStart(of: round, at: sitting.start)
        case .answered(let answer): correctEarlier(answer, in: round, sitting)
        case .finished: isFinished = true
        case .moved, .paused, .left: break
        }
        if isFinished { sitting.isOver = true }
        if case .left = event { sitting.isOver = true }

        // The record first: if the app dies between the two files, no answer is lost. At worst the last card is asked again.
        saveRecord(of: round, sitting, isFinished: isFinished)
        saveProgress(of: round, isFinished: isFinished, isOver: sitting.isOver)
        self.sitting = sitting
    }

    private func newSitting(_ round: RoundSnapshot) -> Sitting {
        let now = date()
        return Sitting(id: round.session, start: now, day: LocalDay(now, calendar: calendar()).name, earlier: round.answers.count)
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
        let answers = Array(round.answers.dropFirst(sitting.earlier))
        // Opening a round and leaving at once is no session. Flipping never has answers, so there its time decides.
        guard !answers.isEmpty || isFinished || (round.kind == .flipping && round.sessionSeconds > 0) else { return }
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

    // MARK: Place, difficulty and missed cards

    private func saveProgress(of round: RoundSnapshot, isFinished: Bool, isOver: Bool) {
        // Leaving a picked round ends it, because it has no place to come back to.
        let hasEnded = isFinished || (isOver && round.kind == .picked)
        guard hasEnded || round.kind != .picked else { return }
        // A set has one card number, so flipping moves the place of the whole set.
        let kind = round.kind == .flipping ? .wholeSet : round.kind
        var progress = store.progress
        progress.places.removeAll { $0.set == round.set && $0.kind == kind }
        if hasEnded {
            progress.count(round.answers)  // in the same write as the place, so a crash cannot count them twice
        } else if let set = round.set, store.sets.contains(where: { $0.id == set }) {
            progress.places.append(Place(set: set, kind: kind, queue: round.queue, position: round.position, answers: round.answers,
                                         activeSeconds: round.roundSeconds, saved: date()))  // the newest place is last
        }
        store.progress = progress
    }
}
