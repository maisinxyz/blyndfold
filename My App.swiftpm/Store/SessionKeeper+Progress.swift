import Foundation

// Places, difficulty and missed cards (engineering-spec 3.4).
// Missed changes at every answer, so it always follows the newest one, also when another round was played in between.
// Difficulty changes once per round: when it ends, or when a new round takes its place.

extension SessionKeeper {
    func saveProgress(of round: RoundSnapshot, _ sitting: Sitting, answer: AnswerRecord?, isFinished: Bool) {
        // Only turning a card over on Study opens no round: a set with nothing open still asks about its missed cards at Start.
        if round.kind == .flipping, !sitting.wasPlayed, !isFinished { return }
        var progress = store.progress
        if round.kind == .picked {
            // No place can bring a picked round back, so it counts at every save, as if it ended here.
            // Always from the cards as they were at its start, so nothing counts twice.
            progress.cards = sitting.cardsBefore
            progress.count(round.answers)
        } else {
            if let answer { progress.cards[answer.card, default: CardProgress()].missed = answer.result != .right }
            replacePlace(in: &progress, with: round, isFinished: isFinished)
        }
        store.progress = progress  // one write, so a crash cannot count a round and also keep its place
    }

    private func replacePlace(in progress: inout Progress, with round: RoundSnapshot, isFinished: Bool) {
        // A set has one card number, so flipping moves the place of the whole set.
        let kind = round.kind == .flipping ? .wholeSet : round.kind
        let old = progress.places.filter { $0.set == round.set && $0.kind == kind }
        progress.places.removeAll { $0.set == round.set && $0.kind == kind }

        // Continue brings the old answers along. A new round does not, so for those the old round ends here.
        let broughtAlong = Set(round.answers.map(\.card))
        for place in old { progress.end(place.answers.filter { !broughtAlong.contains($0.card) }) }

        if isFinished {
            progress.end(round.answers)
        } else if let set = round.set, store.sets.contains(where: { $0.id == set }) {
            progress.places.append(Place(set: set, kind: kind, queue: round.queue, position: round.position, answers: round.answers,
                                         activeSeconds: round.roundSeconds, saved: date()))  // the newest place is last
        }
    }
}

extension Progress {
    /// A round with a place ends: its answers count for the difficulty. Missed is known already, from the newest answer.
    /// Only a card that is not known takes missed from this round.
    mutating func end(_ answers: [AnswerRecord]) {
        let known = cards
        count(answers)
        for (id, card) in known { cards[id]?.missed = card.missed }
    }
}
