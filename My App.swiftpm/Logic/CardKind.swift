/// The card types, and what the head can do on each (engineering-spec 3.2, 4.3).
enum CardKind: String, Codable {
    case multipleChoice, trueFalse, thisOrThat, flashcard

    /// The movements that mean something. The detector ignores the others.
    var counting: Set<Gesture> {
        switch self {
        case .multipleChoice: [.nod, .turnRight, .turnLeft, .headDown]
        case .trueFalse: [.nod, .shake, .turnLeft, .headDown]
        case .thisOrThat: [.leanLeft, .leanRight, .headDown]
        case .flashcard: [.turnLeft, .headDown]
        }
    }

    /// What a sideways drag does to the head.
    var sideways: Sideways { self == .thisOrThat ? .lean : .turn }
}
