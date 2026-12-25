import Foundation

/// A folder of sets (engineering-spec 4.3). The sets know their folder, the folder does not know its sets.
/// A set whose folder is not in the list of folders counts as in no folder.
struct Folder: Codable, Identifiable {
    var id: UUID
    var name: String
    var made: Date

    /// The id of Premade sets. It is in the files of every user: never change it. The starter sets use B1 to F1 in the same place.
    static let premade = UUID(uuid: (0xA1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
    /// Premade sets as a new user gets it. Its date is before every other, so it comes first when the oldest is first.
    static let premadeSets = Folder(id: premade, name: "Premade sets", made: .distantPast)
}
