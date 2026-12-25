import Foundation

/// What came of tapping Save.
enum SaveOutcome: Equatable {
    case saved(UUID)              // the id of the set
    case notReady                 // no name or no full card: the button is off
    case waits([HalfFilledCard])  // these need filling in first
    case notSaved                 // it did not reach the disk. The draft is kept, and Store.problems says why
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

        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        var all = sets, cards = draft.finishedCards, gone = Set<UUID>()
        let id: UUID
        if let index = all.firstIndex(where: { $0.id == draft.editing }) {
            var set = all[index]
            id = set.id
            gone = Set(set.cards.map(\.id)).subtracting(cards.map(\.id))
            set.name = name
            set.cover = draft.cover
            set.cards = cards
            all[index] = set
        } else {  // also when the set that was edited is gone, so nothing typed is lost
            id = UUID()
            // If the app died before the draft was thrown away, its cards are in a set already. Two sets must not share difficulty.
            let taken = Set(sets.flatMap(\.cards).map(\.id))
            for index in cards.indices where taken.contains(cards[index].id) { cards[index].id = UUID() }
            all.append(StudySet(id: id, name: name, cover: draft.cover, folder: nil, cards: cards, isStarter: false, made: now, lastStudied: nil))
        }
        guard write(all) else { return .notSaved }
        // Cards that stay keep their id, so their difficulty, missed mark and place in an open round need nothing.
        if !gone.isEmpty { progress.remove(gone, from: id, unused: unused(gone)) }
        discardDraft(editing: draft.editing)
        return .saved(id)
    }

    /// Its sessions stay, so study time and streak stay true.
    /// False: it did not reach the disk, and everything is as it was. A set that is gone already is fine.
    @discardableResult
    func deleteSet(_ id: UUID) -> Bool {
        let deleted = sets.filter { $0.id == id }
        guard !deleted.isEmpty else { return true }
        guard write(sets.filter { $0.id != id }) else { return false }
        progress.removeSet(id, unused: unused(Set(deleted.flatMap(\.cards).map(\.id))))
        discardDraft(editing: id)
        if appState.currentSet == id { appState.currentSet = nil }
        return true
    }

    /// Adds the starter sets that were deleted. One that is still there stays as the user changed it.
    /// False: they did not reach the disk, and everything is as it was. Nothing to bring back is fine.
    @discardableResult
    func bringBack(_ starterSets: [StudySet]) -> Bool {
        let there = Set(sets.map(\.id))
        var missing = starterSets.filter { !there.contains($0.id) }
        guard !missing.isEmpty else { return true }
        for index in missing.indices { missing[index].folder = Folder.premade }
        // The folder first: an empty folder is a smaller loss than sets that are in none.
        let foldersBefore = folders, needsFolder = !folders.contains(where: { $0.id == Folder.premade })
        if needsFolder { folders.append(Folder.premadeSets) }
        guard write(sets + missing) else {
            if needsFolder { folders = foldersBefore }
            return false
        }
        return true
    }

    /// False: the change did not reach the disk, and the sets are back as they were.
    private func write(_ new: [StudySet]) -> Bool {
        let before = sets
        sets = new
        if setsAreOnDisk { return true }
        sets = before
        return false
    }

    /// The ones that are in no set. A damaged file can have the same card in two.
    private func unused(_ cards: Set<UUID>) -> Set<UUID> {
        cards.subtracting(sets.flatMap(\.cards).map(\.id))
    }
}
