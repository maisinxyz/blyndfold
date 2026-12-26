import Foundation

/// The flashcards for testing module 6. Never in the user's sets: not in Store and not in starter-sets.json.
/// Mixed on purpose: a normal term, a short one, one with a digit, one with a number, a long one, an accent, and "not" and "without".
/// shortcut: the app plays them from a button. When real flashcards can be made, that button and `round` go. The cards stay for the tests.
enum TestFlashcards {
    static let osmosis = card(1, "Osmosis", "Water moving through a thin membrane")
    static let mitochondria = card(2, "Mitochondria", "The parts of a cell that release energy from food")
    static let photosynthesis = card(3, "Photosynthesis", "How plants use sunlight to make sugar")
    static let dna = card(4, "DNA", "The molecule that carries genetic information")
    static let ion = card(5, "Ion", "An atom with an electric charge")
    static let prokaryote = card(6, "Prokaryote", "A cell without a nucleus")
    static let inert = card(7, "Inert", "Does not react with other substances")
    static let water = card(8, "H2O", "Water")
    static let boiling = card(9, "Boiling point of water", "100 degrees Celsius")
    static let chromosomes = card(10, "Chromosomes in a human body cell", "46")
    static let secondLaw = card(11, "Newton's second law", "Force equals mass times acceleration")
    static let worldWar = card(12, "World War II", "The war from 1939 to 1945")
    static let brasilia = card(13, "Brasília", "The capital of Brazil")

    static let all = [osmosis, mitochondria, photosynthesis, dna, ion, prokaryote, inert, water, boiling, chromosomes, secondLaw, worldWar, brasilia]

    /// Not the id of a real set. KeeperSwitch knows a test round by it.
    static let set = id(0)

    /// A round of all of them, or of some. Picked, so nothing asks for the missed ones and nothing promises a saved place.
    static func round(of cards: [Card] = all) -> RoundRequest {
        RoundRequest(set: set, name: "Test flashcards", kind: .picked, cards: cards, missed: [], inSetOrder: false,
                     difficulty: [:], optionCount: AppSettings().optionCount, place: nil)
    }

    private static func card(_ number: UInt8, _ term: String, _ meaning: String) -> Card {
        Card(id: id(number), kind: .flashcard, prompt: term, answer: meaning, wrong: [])
    }
    /// F1A5CA2D-0000-4000-8000-000000000001 and so on.
    private static func id(_ number: UInt8) -> UUID {
        UUID(uuid: (0xF1, 0xA5, 0xCA, 0x2D, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, 0, number))
    }
}
