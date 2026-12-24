import Foundation

/// One card (engineering-spec 4.3).
struct Card: Codable, Identifiable {
    var id: UUID
    var kind: CardKind
    var prompt, answer: String  // true or false: "true" or "false". Flashcard: the term, then the meaning
    var wrong: [String]         // three for multiple choice, one for this or that, else none
}
