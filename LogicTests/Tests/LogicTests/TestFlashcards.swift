import Foundation
@testable import Logic

/// The flashcards for testing module 6. Not in starter-sets.json.
/// Mixed on purpose: a normal term, a short one, one with a digit, one with a number, a long one, an accent, and "not" and "without".
enum TestFlashcards {
    static let osmosis = card("Osmosis", "Water moving through a thin membrane")
    static let mitochondria = card("Mitochondria", "The parts of a cell that release energy from food")
    static let photosynthesis = card("Photosynthesis", "How plants use sunlight to make sugar")
    static let dna = card("DNA", "The molecule that carries genetic information")
    static let ion = card("Ion", "An atom with an electric charge")
    static let prokaryote = card("Prokaryote", "A cell without a nucleus")
    static let inert = card("Inert", "Does not react with other substances")
    static let water = card("H2O", "Water")
    static let boiling = card("Boiling point of water", "100 degrees Celsius")
    static let chromosomes = card("Chromosomes in a human body cell", "46")
    static let secondLaw = card("Newton's second law", "Force equals mass times acceleration")
    static let worldWar = card("World War II", "The war from 1939 to 1945")
    static let brasilia = card("Brasília", "The capital of Brazil")

    static let all = [osmosis, mitochondria, photosynthesis, dna, ion, prokaryote, inert, water, boiling, chromosomes, secondLaw, worldWar, brasilia]

    private static func card(_ term: String, _ meaning: String) -> Card {
        Card(id: UUID(), kind: .flashcard, prompt: term, answer: meaning, wrong: [])
    }
}
