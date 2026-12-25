import Foundation

/// What Study and the rows on Sets need to know about a set.
extension SessionKeeper {
    /// nil if the set is gone.
    func progress(of set: UUID) -> SetProgress? {
        guard store.sets.contains(where: { $0.id == set }) else { return nil }
        // Turning cards over without a swipe leaves its time, but nothing was studied.
        let wasStudied = store.progress.places.contains { $0.set == set }
            || store.sessions.contains { $0.set == set && ($0.kind != .flipping || $0.finished) }
        // Only used when no round of the whole set can go on. A place that was moved then means: its last open cards were deleted,
        // so what is left of the set is through.
        let isThrough = store.progress.places.contains { $0.set == set && $0.kind == .wholeSet && $0.position > 0 }
        return SetProgress(open: continueRound(of: set), openWhole: continueRound(of: set, kind: .wholeSet), new: newRound(of: set),
                           isNew: !wasStudied, wasFinished: isThrough || !isFirstTime(through: set))
    }

    /// What the card stack goes through: the open round of the whole set, or a new one. Never only the missed cards.
    func flipRound(of set: UUID) -> RoundRequest? {
        guard var open = continueRound(of: set, kind: .wholeSet) else { return newRound(of: set) }
        open.missed = Set(open.cards.map(\.id).filter { store.progress.cards[$0]?.missed == true })
        return open
    }
}
