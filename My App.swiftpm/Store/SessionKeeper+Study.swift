import Foundation

/// What Study and the rows on Sets need to know about a set.
extension SessionKeeper {
    /// nil if the set is gone.
    func progress(of set: UUID) -> SetProgress? {
        guard store.sets.contains(where: { $0.id == set }) else { return nil }
        // Turning cards over without a swipe leaves its time, but nothing was studied.
        let wasStudied = store.progress.places.contains { $0.set == set }
            || store.sessions.contains { $0.set == set && ($0.kind != .flipping || $0.finished) }
        // The cards the round of the whole set is past. It matters when its open cards were deleted, so that it cannot go on.
        // Practice does not count, and a damaged file can hold any position.
        let place = store.progress.places.last { $0.set == set && $0.kind == .wholeSet }
        let passed = place.map { Set($0.queue.prefix(max(0, $0.position)).filter { !$0.isPractice }.map(\.card)) }
        return SetProgress(open: continueRound(of: set), openWhole: continueRound(of: set, kind: .wholeSet), new: newRound(of: set),
                           isNew: !wasStudied, passed: passed, wasFinished: !isFirstTime(through: set))
    }

    /// What the card stack goes through: the open round of the whole set, or a new one. Never only the missed cards.
    func flipRound(of set: UUID) -> RoundRequest? {
        guard var open = continueRound(of: set, kind: .wholeSet) else { return newRound(of: set) }
        open.missed = Set(open.cards.map(\.id).filter { store.progress.cards[$0]?.missed == true })
        return open
    }
}
