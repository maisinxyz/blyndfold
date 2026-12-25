import Foundation

/// A card as it is typed (engineering-spec 4.3). It can be half-filled, and `wrong` can hold texts its type does not show.
struct DraftCard: Codable, Identifiable {
    var id: UUID                // always card.id
    var card: Card
    var originalWords: String?  // the line of the notes it came from. Set: it needed the user's help
    var textAnswer: String?     // the typed answer, kept while the card is true or false, so changing the type and back loses nothing
}

/// A set that is not saved yet (engineering-spec 4.3): a new one, or changes to an existing one.
struct Draft: Codable {
    var editing: UUID?  // the set being edited. nil: a new set
    var name, cover: String
    var cards: [DraftCard]
    var notes: String   // the pasted text
    var usedNotes: String?  // the lines the cards were made from, so making cards again only uses new ones. Not in older files
}
