import Foundation

/// The rounds a user can start. nil always means: nothing to play.
extension SessionKeeper {
    /// The whole set from the start. It carries the missed cards, so the engine can ask: whole set or only those.
    func newRound(of set: UUID) -> RoundRequest? {
        guard let set = store.sets.first(where: { $0.id == set }) else { return nil }
        // As if the open rounds of this set had ended. It is only a copy: the count is saved when the new round starts.
        var progress = store.progress
        for place in progress.places where place.set == set.id { progress.end(place.answers) }
        var request = request(set.cards, kind: .wholeSet, set: set, progress: progress)
        request?.missed = Set(set.cards.map(\.id).filter { progress.cards[$0]?.missed == true })
        request?.inSetOrder = isFirstTime(through: set.id)
        return request
    }

    func isFirstTime(through set: UUID) -> Bool {
        !store.sessions.contains { $0.set == set && ($0.kind == .wholeSet || $0.kind == .flipping) && $0.finished }
    }

    /// Continue: the newest place of the set, or of one kind of round. The place can hold cards that are gone, so the card picker must repair it.
    func continueRound(of set: UUID, kind: RoundKind? = nil) -> RoundRequest? {
        guard let set = store.sets.first(where: { $0.id == set }) else { return nil }
        let cards = Set(set.cards.filter(SessionRound.canBeAsked).map(\.id))
        // A place whose new cards still to come are all deleted or cannot be asked is finished.
        guard let place = store.progress.places.last(where: { place in
            place.set == set.id && (kind == nil || place.kind == kind) && place.queue.enumerated().contains { index, queued in
                index >= place.position && !queued.isPractice && cards.contains(queued.card)
            }
        }) else { return nil }
        var request = request(set.cards, kind: place.kind, set: set)
        request?.place = place
        request?.inSetOrder = place.kind == .wholeSet && isFirstTime(through: set.id)
        return request
    }

    /// Cards chosen in Stats or One session, from one or several sets.
    func pickedRound(of cards: Set<UUID>) -> RoundRequest? {
        let sets = store.sets.filter { $0.cards.contains { cards.contains($0.id) } }
        return request(sets.flatMap(\.cards).filter { cards.contains($0.id) }, kind: .picked, set: sets.count == 1 ? sets[0] : nil)
    }

    func nextRound(after round: RoundSnapshot, onlyMissed: Bool) -> RoundRequest? {
        // The missed cards of this round, the ones Set finished shows. Not everything ever missed in the set.
        let missed = Set(round.answers.filter { $0.result != .right }.map(\.card))
        // Picked stays picked. As a missed round of the set it would replace the place of a real one.
        if round.kind == .picked { return pickedRound(of: onlyMissed ? missed : Set(round.queue.map(\.card))) }
        guard let id = round.set else { return nil }
        guard onlyMissed else {
            // After only the missed, an open round of the whole set goes on. A new one would throw its place away.
            return (round.kind == .missedOnly ? continueRound(of: id, kind: .wholeSet) : nil) ?? newRound(of: id)
        }
        guard let set = store.sets.first(where: { $0.id == id }) else { return nil }
        return request(set.cards.filter { missed.contains($0.id) }, kind: .missedOnly, set: set)
    }

    private func request(_ cards: [Card], kind: RoundKind, set: StudySet?, progress: Progress? = nil) -> RoundRequest? {
        guard !cards.isEmpty else { return nil }
        let known = (progress ?? store.progress).cards
        let difficulty = cards.compactMap { card in known[card.id].map { (card.id, $0.difficulty) } }
        return RoundRequest(set: set?.id, name: set?.name ?? "Missed cards", kind: kind, cards: cards, missed: [], inSetOrder: false,
                            difficulty: Dictionary(difficulty, uniquingKeysWith: { first, _ in first }),
                            optionCount: store.settings.optionCount, place: nil)
    }
}
