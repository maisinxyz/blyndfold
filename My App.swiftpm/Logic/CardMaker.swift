import Foundation

/// Chooses how notes become cards (engineering-spec 3.8): the model on the phone where there is one, else the rules.
/// The rules also step in when the model fails, or when none of its cards passes the check.
struct CardMaker: CardMaking {
    private let model: (any CardMaking)?
    private let rules: any CardMaking

    /// `model` is nil where the phone has none, or it is off.
    init(model: (any CardMaking)?, rules: any CardMaking) {
        self.model = model
        self.rules = rules
    }

    /// Throws CancellationError when the user cancelled. Then the rules never start, whatever the model did.
    func cards(from notes: String) async throws -> MadeCards {
        try Task.checkCancellation()
        if let model {
            let made = try? await model.cards(from: notes)  // its error does not matter: the rules do the work then
            try Task.checkCancellation()
            if let made {
                let good = MadeCardCheck(notes: notes).passed(made.cards)
                if !good.isEmpty { return MadeCards(cards: good, skipped: made.skipped) }
            }
        }
        let made = try await rules.cards(from: notes)
        try Task.checkCancellation()
        return made
    }
}
