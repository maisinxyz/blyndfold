import Foundation

extension SessionKeeper {
    /// The tape came off this answer in One session, so it counts as looked at (D-42, D-105). Putting it back changes nothing.
    func peel(_ row: SessionFacts.Row) {
        guard let index = store.sessions.lastIndex(where: { $0.id == row.session }) else { return }
        var session = store.sessions[index]
        let places = session.answers.indices.filter { session.answers[$0].card == row.card && !session.answers[$0].peeled }
        guard !places.isEmpty else { return }  // every change writes the file
        for place in places { session.answers[place].peeled = true }
        store.sessions[index] = session
    }
}
