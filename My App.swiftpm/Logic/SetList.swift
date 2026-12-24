import Foundation

struct SetListSettings {
    var coversOnFolder = 3  // small covers on a folder card, before "+2" (ui-spec 4.2)
}

/// The sets and folders in the order every screen shows them (engineering-spec 3.9, ui-spec 3.12).
/// Also the arrows on Study use it, so no screen sorts by itself.
struct SetList {
    /// All sets: last studied first, then never studied, newest first.
    let sets: [StudySet]
    /// Oldest first, so Premade sets stays in front.
    let folders: [Folder]

    init(sets: [StudySet], folders: [Folder]) {
        self.sets = Self.sorted(sets) { a, b in
            switch (a.lastStudied, b.lastStudied) {
            case (let a?, let b?): a > b
            case (nil, nil): a.made > b.made
            case (let studied, _): studied != nil
            }
        }
        self.folders = Self.sorted(folders) { $0.made < $1.made }
    }

    /// Empty for a folder that is gone: its sets are in `setsInNoFolder`, and would show twice.
    func sets(in folder: UUID) -> [StudySet] {
        folders.contains { $0.id == folder } ? sets.filter { $0.folder == folder } : []
    }

    var setsInNoFolder: [StudySet] {
        let known = Set(folders.map(\.id))
        return sets.filter { set in set.folder.map { !known.contains($0) } ?? true }
    }

    /// Ties keep the order of the file. Swift does not promise that for its own sort, and rows must never swap by themselves.
    private static func sorted<Item>(_ items: [Item], by isBefore: (Item, Item) -> Bool) -> [Item] {
        items.enumerated().sorted { a, b in
            if isBefore(a.element, b.element) { return true }
            if isBefore(b.element, a.element) { return false }
            return a.offset < b.offset
        }.map(\.element)
    }
}

/// How much is in a folder.
struct FolderSize: Equatable {
    var sets, cards: Int

    init(_ inFolder: [StudySet]) {
        sets = inFolder.count
        cards = inFolder.reduce(0) { $0 + $1.cards.count }
    }

    /// "5 sets, 75 cards"
    var words: String { "\(sets) \(sets == 1 ? "set" : "sets"), \(cards) \(cards == 1 ? "card" : "cards")" }
}

/// The small pictures on a folder card.
struct FolderCovers: Equatable {
    var shown: [String]  // names of covers
    var more: Int        // sets without a picture: "+2". 0: say nothing

    /// The sets as `SetList` orders them.
    init(_ inFolder: [StudySet], settings: SetListSettings = SetListSettings()) {
        shown = inFolder.prefix(settings.coversOnFolder).map(\.cover)
        more = inFolder.count - shown.count
    }
}
