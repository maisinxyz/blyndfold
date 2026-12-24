/// A card in the pieces the voice test page reads: the question, then one option at a time (D-23).
/// shortcut: words for one card of each kind only, remove with the page when Vince has decided.
struct VoiceTestCard {
    struct Turn {
        var text: String
        var isOption = false
        var ear: Ear?  // nil: the ear chosen on the page
    }

    var kind: CardKind
    var turns: [Turn]

    /// How an answer is said as an option. The same words as in the samples Vince chose from. Anything else is said as written.
    private static let said = ["Nucleus": "the nucleus", "Mitochondria": "mitochondria", "Ribosome": "a ribosome",
                               "A virus": "a virus", "A bacterium": "a bacterium"]

    static func oneOfEachKind(in cards: [Card]) -> [VoiceTestCard] {
        [CardKind.multipleChoice, .trueFalse, .thisOrThat].compactMap { kind in
            cards.first { $0.kind == kind }.map(VoiceTestCard.init)
        }
    }

    private init(_ card: Card) {
        kind = card.kind
        turns = [Turn(text: card.prompt)]
        guard card.kind != .trueFalse else { return }  // "true" and "false" are never read
        // A wrong answer first, so the right one is not always in the same place.
        let answers = [card.wrong[0], card.answer] + card.wrong.dropFirst().prefix(1)
        for (number, answer) in answers.enumerated() {
            let words = Self.said[answer] ?? answer, isLast = number == answers.count - 1
            turns.append(Turn(text: isLast ? "or \(words)?" : "\(words),", isOption: true,
                              ear: card.kind == .thisOrThat ? (isLast ? .right : .left) : nil))
        }
    }
}
