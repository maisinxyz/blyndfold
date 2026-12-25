import Foundation

extension Store {
    /// The user went to this set: an arrow or a tile on Study, or a row on Sets. Call it with the set `StudyTab` shows then, so that
    /// Break and the next opening of Study know it too. A set that is gone changes nothing. It writes only at a change.
    /// While the real sets could not be opened it changes nothing: the choice would be a starter set, not the user's own.
    func choose(_ set: UUID?) {
        guard setsWereOpened, appState.currentSet != set, sets.contains(where: { $0.id == set }) else { return }
        appState.currentSet = set
    }
}
