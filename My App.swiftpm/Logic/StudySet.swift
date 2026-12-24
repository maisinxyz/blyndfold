import Foundation

/// A set of cards (engineering-spec 4.3).
struct StudySet: Codable, Identifiable {
    var id: UUID
    var name, cover: String  // cover is a picture's name in ui-kit/covers
    var folder: UUID?
    var cards: [Card]
    var isStarter: Bool
    var made: Date
    var lastStudied: Date?
}
