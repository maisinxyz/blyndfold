import Foundation

/// Takes deleted cards and sets out of the places, the difficulty and the missed cards.
extension Progress {
    /// `gone` left this set. `unused` are in no set at all any more: only those lose their difficulty and missed mark.
    mutating func remove(_ gone: Set<UUID>, from set: UUID, unused: Set<UUID>) {
        let old = places
        places = []
        for place in old {
            guard place.set == set else {
                places.append(place)
                continue
            }
            let place = place.without(gone)
            if place.hasNewCardAhead { places.append(place) } else { end(place.answers) }  // nothing left to ask, so the round is over
        }
        forget(unused)
    }

    /// The set itself is gone, and its open rounds with it.
    mutating func removeSet(_ set: UUID, unused: Set<UUID>) {
        places.removeAll { $0.set == set }
        forget(unused)
    }

    private mutating func forget(_ unused: Set<UUID>) {
        for card in unused { cards[card] = nil }
    }
}

private extension Place {
    /// Counts instead of cutting at `position`: in a damaged file it can lie outside the queue.
    func without(_ gone: Set<UUID>) -> Place {
        let stays = queue.map { !gone.contains($0.card) }
        var place = self
        place.queue = zip(queue, stays).filter(\.1).map(\.0)
        place.position = stays.enumerated().filter { $0.offset < position && $0.element }.count
        place.answers.removeAll { gone.contains($0.card) }
        return place
    }

    var hasNewCardAhead: Bool { queue.dropFirst(position).contains { !$0.isPractice } }
}
