import Foundation
import Testing
@testable import Logic

struct CardWordsTests {
    private func words(_ kind: CardKind, _ prompt: String, _ answer: String, _ shown: [String] = []) -> [String] {
        let words = CardWords(Card(id: UUID(), kind: kind, prompt: prompt, answer: answer, wrong: []), shownAnswers: shown)
        return [words.type, words.front, words.back]
    }

    @Test func theFourTypes() {
        #expect(words(.multipleChoice, "What unit measures force?", "Newton", ["Joule", "Newton", "Watt"])
            == ["Multiple choice", "What unit measures force?", "Newton"])
        #expect(words(.trueFalse, "Sound can travel through empty space.", "false", ["true", "false"])
            == ["True or false", "Sound can travel through empty space. True or false?", "False"])
        #expect(words(.trueFalse, "Water is wet.", "true")[2] == "True")
        #expect(words(.flashcard, "Osmosis", "Water moving through a membrane") == ["Flashcard", "Osmosis", "Water moving through a membrane"])
    }

    /// Also the picture of ui-spec 4.1, with the answers in the order they are shown.
    @Test(arguments: [
        ("Which is usually bigger?", ["A bacterium", "A virus"], "Which is usually bigger, a bacterium or a virus?"),
        ("Which is usually bigger?", ["A virus", "A bacterium"], "Which is usually bigger, a virus or a bacterium?"),
        ("Who built the pyramids? ", ["The ancient Egyptians", "An army"], "Who built the pyramids, the ancient Egyptians or an army?"),
        ("Which carries your genetic information", ["DNA", "Fat"], "Which carries your genetic information, DNA or Fat?"),
        ("What is the capital of Canada?", ["Ottawa", "Toronto"], "What is the capital of Canada, Ottawa or Toronto?"),
        ("The bigger one is:", ["Anna", "Theo"], "The bigger one is, Anna or Theo?"),
        ("Which note?", ["A", "The"], "Which note, A or The?"),
    ])
    func thisOrThat(question: String, shown: [String], front: String) {
        #expect(words(.thisOrThat, question, shown[0], shown) == ["This or that", front, shown[0]])
    }

    @Test func withoutTwoAnswersOnlyTheQuestionShows() {
        #expect(words(.thisOrThat, "Which is bigger?", "A virus", ["A virus"])[1] == "Which is bigger?")
        #expect(words(.thisOrThat, "?", "x", ["x", "y"])[1].contains("x or y?"))
    }
}
