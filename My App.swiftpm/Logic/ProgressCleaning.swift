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
            var place = place.without(gone)
            if !place.hasNewCardAhead {  // nothing left to ask, so the round is over
                end(place.answers)
                // Of the whole set, the place stays: it tells the row on Sets which cards are done. Its answers are counted now.
                guard place.kind == .wholeSet, place.position > 0 else { continue }
                place.answers = []
            }
            places.append(place)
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

extension Place {
    /// False when the round cannot go on: an edit took out all its cards left. A damaged file can hold any position.
    var hasNewCardAhead: Bool { queue.dropFirst(max(0, position)).contains { !$0.isPractice } }

    /// Counts instead of cutting at `position`: in a damaged file it can lie outside the queue.
    fileprivate func without(_ gone: Set<UUID>) -> Place {
        let stays = queue.map { !gone.contains($0.card) }
        var place = self
        place.queue = zip(queue, stays).filter(\.1).map(\.0)
        place.position = stays.enumerated().filter { $0.offset < position && $0.element }.count
        place.answers.removeAll { gone.contains($0.card) }
        return place
    }
}
