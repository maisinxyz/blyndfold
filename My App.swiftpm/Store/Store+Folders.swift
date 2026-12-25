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
    func deleteFolder(_ id: UUID) {
        guard folders.contains(where: { $0.id == id }) else { return }
        // The sets first: a crash in between leaves an empty folder, which the user sees and can delete again.
        changeFolder(to: nil) { $0.folder == id }
        folders.removeAll { $0.id == id }
    }

    /// nil: to no folder. A folder that does not exist changes nothing.
    func move(set id: UUID, to folder: UUID?) {
        guard folder == nil || folders.contains(where: { $0.id == folder }) else { return }
        changeFolder(to: folder) { $0.id == id }
    }

    /// Writes the file once, and only when a set really moves.
    private func changeFolder(to folder: UUID?, where belongs: (StudySet) -> Bool) {
        var changed = sets
        for index in changed.indices where belongs(changed[index]) { changed[index].folder = folder }
        if changed.map(\.folder) != sets.map(\.folder) { sets = changed }
    }

    private static func trimmed(_ name: String) -> String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
}
