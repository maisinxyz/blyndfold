import Foundation

/// Folders (engineering-spec 3.9). Premade sets is a folder like the others: it can be renamed and deleted.
extension Store {
    /// For every screen that shows sets or folders.
    var setList: SetList { SetList(sets: sets, folders: folders) }

    func stats(ofFolder id: UUID) -> FolderStats {
        FolderStats(of: setList.sets(in: id), allSets: sets, sessions: sessions)
    }

    /// Returns the id of the new folder. nil: the name is blank, so nothing was made.
    @discardableResult
    func makeFolder(named name: String, now: Date) -> UUID? {
        let name = Self.trimmed(name)
        guard !name.isEmpty else { return nil }
        let folder = Folder(id: UUID(), name: name, made: now)
        folders.append(folder)
        return folder.id
    }

    /// A blank name keeps the old one.
    func renameFolder(_ id: UUID, to name: String) {
        let name = Self.trimmed(name)
        guard !name.isEmpty, let index = folders.firstIndex(where: { $0.id == id }), folders[index].name != name else { return }
        folders[index].name = name
    }

    /// Its sets stay, in no folder.
    /// False: that did not reach the disk, where the sets would still point to the folder, so it stays. One that is gone already is fine.
    @discardableResult
    func deleteFolder(_ id: UUID) -> Bool {
        guard folders.contains(where: { $0.id == id }) else { return true }
        // The sets first: a crash in between leaves an empty folder, which the user sees and can delete again.
        let changed = inFolder(nil) { $0.folder == id }
        // Also when no set moves but the disk is behind: sets the app cannot see now can be in the folder.
        if changed.map(\.folder) != sets.map(\.folder) || !setsAreOnDisk {
            guard write(changed) else { return false }
        }
        folders.removeAll { $0.id == id }
        return true
    }

    /// nil: to no folder. A folder that does not exist changes nothing.
    func move(set id: UUID, to folder: UUID?) {
        guard folder == nil || folders.contains(where: { $0.id == folder }) else { return }
        let changed = inFolder(folder) { $0.id == id }
        if changed.map(\.folder) != sets.map(\.folder) { sets = changed }  // the file is written only when it really moves
    }

    private func inFolder(_ folder: UUID?, where belongs: (StudySet) -> Bool) -> [StudySet] {
        sets.map { set in
            var set = set
            if belongs(set) { set.folder = folder }
            return set
        }
    }

    private static func trimmed(_ name: String) -> String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
}
