import Foundation

/// Unfinished sets (engineering-spec 3.8): kept while typing, back when the screen opens again.
extension Store {
    /// For New set and Paste notes: the unfinished one, or a fresh one.
    func newSetDraft() -> Draft { savedDraft(editing: nil) ?? .new() }

    /// For Edit set: the unfinished changes, or the set as it is. nil: the set is gone.
    func draft(editing id: UUID) -> Draft? {
        guard let fresh = freshDraft(editing: id) else { return nil }
        return savedDraft(editing: id) ?? fresh
    }

    /// Call it at every change. A draft nothing was changed in is not kept, nor one of a set that is gone: it could never be opened.
    /// While the real sets could not be opened, only a new set is kept. A draft of the starter set that shows instead would not have
    /// the user's own cards, and saving it later would delete them.
    func keepDraft(_ draft: Draft) {
        guard draft.editing == nil || setsWereOpened else { return }
        guard let fresh = freshDraft(editing: draft.editing), !draft.isUnchanged(from: fresh) else { return discardDraft(editing: draft.editing) }
        var all = drafts
        let index = all.firstIndex { $0.editing == draft.editing } ?? all.count
        all.removeAll { $0.editing == draft.editing }
        all.insert(draft, at: index)
        drafts = all  // once, so the file is written once
    }

    /// `editing` nil: the draft of the new set.
    func discardDraft(editing: UUID?) {
        guard drafts.contains(where: { $0.editing == editing }) else { return }  // else the file is written for nothing
        drafts.removeAll { $0.editing == editing }
    }

    /// What the screen shows without a draft. nil: the set is gone.
    private func freshDraft(editing: UUID?) -> Draft? {
        guard let editing else { return .new() }
        return sets.first { $0.id == editing }.map(Draft.init(editing:))
    }

    private func savedDraft(editing: UUID?) -> Draft? { drafts.first { $0.editing == editing } }
}
