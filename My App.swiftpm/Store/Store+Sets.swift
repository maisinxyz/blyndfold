import Foundation

/// What came of tapping Save.
enum SaveOutcome: Equatable {
    case saved(UUID)              // the id of the set
    case notReady                 // no name or no full card: the button is off
    case waits([HalfFilledCard])  // these need filling in first
}

// Saving and deleting sets (engineering-spec 3.8, 3.9).
// The sets are always written first. If the app dies before the next file, places, progress or a draft of something that is
// gone stay behind. Continue and the card picker can take that. The other way round, a set that is still there would lose them.

extension Store {
    /// Saves a new set, or the changes to an existing one, and throws the draft away. Unless it is `saved`, nothing changes.
    func save(_ draft: Draft, now: Date) -> SaveOutcome {
        guard draft.canSave else { return .notReady }
        let halfFilled = draft.halfFilled
        guard halfFilled.isEmpty else { return .waits(halfFilled) }

        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines), cards = draft.finishedCards
        let id: UUID
        if let index = sets.firstIndex(where: { $0.id == draft.editing }) {
            var set = sets[index]
            id = set.id
            let gone = Set(set.cards.map(\.id)).subtracting(cards.map(\.id))
            set.name = name
            set.cover = draft.cover
            set.cards = cards
            sets[index] = set
            // Cards that stay keep their id, so their difficulty, missed mark and place in an open round need nothing.
            if !gone.isEmpty { progress.remove(gone, from: id, unused: unused(gone)) }
        } else {  // also when the set that was edited is gone, so nothing typed is lost
            id = UUID()
            sets.append(StudySet(id: id, name: name, cover: draft.cover, folder: nil, cards: cards, isStarter: false, made: now, lastStudied: nil))
        }
        discardDraft(editing: draft.editing)
        return .saved(id)
    }

    /// Its sessions stay, so study time and streak stay true.
    func deleteSet(_ id: UUID) {
        let deleted = sets.filter { $0.id == id }
        guard !deleted.isEmpty else { return }
        sets.removeAll { $0.id == id }
        progress.removeSet(id, unused: unused(Set(deleted.flatMap(\.cards).map(\.id))))
        discardDraft(editing: id)
        if appState.currentSet == id { appState.currentSet = nil }
    }

    /// Adds the starter sets that were deleted. One that is still there stays as the user changed it.
    func bringBack(_ starterSets: [StudySet]) {
        let there = Set(sets.map(\.id))
        var missing = starterSets.filter { !there.contains($0.id) }
        guard !missing.isEmpty else { return }
        for index in missing.indices { missing[index].folder = Folder.premade }
        // The folder first: an empty folder is a smaller loss than sets that are in none.
        if !folders.contains(where: { $0.id == Folder.premade }) { folders.append(Folder.premadeSets) }
        sets += missing
    }

    /// The ones that are in no set. A damaged file can have the same card in two.
    private func unused(_ cards: Set<UUID>) -> Set<UUID> {
        cards.subtracting(sets.flatMap(\.cards).map(\.id))
    }
}
