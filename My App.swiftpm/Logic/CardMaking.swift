import Foundation

// Notes to cards: what the parts say to each other (engineering-spec 3.8, 4.2).
// Protocols, so a fake can stand in during tests and Apple's frameworks stay out of the logic.

/// What came out of the notes.
struct MadeCards {
    var cards: [DraftCard]  // the ones that need the user's help first
    var skipped: [String]   // the original lines, in the order of the notes
}

/// A method that makes cards: the rules, or a model on the phone.
protocol CardMaking: Sendable {
    func cards(from notes: String) async throws -> MadeCards
}

/// What the rules must know about language. NaturalLanguage in the app, a plain one of our own where that is missing.
protocol NoteLanguage: Sendable {
    func sentences(in line: String) -> [String]
    /// 0: the same meaning. 2: nothing in common. Like the cosine distance of NLEmbedding.
    func distance(_ a: String, _ b: String) -> Double
}
