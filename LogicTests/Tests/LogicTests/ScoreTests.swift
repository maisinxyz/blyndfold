import Foundation
import Testing
@testable import Logic

struct ScoreTests {
    private func answers(_ results: [Logic.Result]) -> [AnswerRecord] {
        results.map { AnswerRecord(card: UUID(), result: $0, seconds: 1, peeled: false, corrected: false, mode: .manual) }
    }

    @Test func countsAndPercent() {
        // The example of the spec: 12 of 15 is 80%.
        let answers = answers(Array(repeating: .right, count: 7) + [.wrong, .skipped, .wrong] + Array(repeating: .right, count: 5))
        let score = Score(answers)
        #expect(score.right == 12 && score.wrong == 2 && score.skipped == 1 && score.total == 15)
        #expect(score.percent == 80 && score.bestRun == 7)
        #expect(score.missed == answers[7...9].map(\.card))
    }

    @Test func percentIsRounded() {
        #expect(Score(answers([.right, .wrong, .wrong])).percent == 33)
        #expect(Score(answers([.right, .right, .wrong])).percent == 67)
        #expect(Score(answers([.right])).percent == 100)
        #expect(Score(answers([.skipped])).percent == 0)
    }

    @Test func noAnswersIsZero() {
        let score = Score([])
        #expect(score.total == 0 && score.percent == 0 && score.bestRun == 0 && score.missed.isEmpty)
    }

    @Test func aSkippedCardEndsTheRun() {
        #expect(Score(answers([.right, .skipped, .right, .right])).bestRun == 2)
    }

    @Test func aCorrectedAnswerChangesTheScore() {
        var answers = answers([.right, .wrong, .right])
        #expect(Score(answers).percent == 67)
        answers[1].result = .right
        answers[1].corrected = true
        let score = Score(answers)
        #expect(score.percent == 100 && score.missed.isEmpty && score.bestRun == 3)
    }

    @Test func practiceNeverChangesTheScore() {
        // The picker only changes the queue, and the score never sees the queue.
        let cards = (0..<8).map { _ in Card(id: UUID(), kind: .trueFalse, prompt: "?", answer: "true", wrong: []) }
        var picker = CardPicker()
        let queue = picker.queue(for: cards, inSetOrder: true, difficulty: [:], optionCount: 3)
        let answers = answers([.wrong])
        let before = Score(answers)
        let withPractice = picker.afterAnswer(.wrong, at: 0, in: queue, difficulty: [:])
        #expect(withPractice.count == 9)
        #expect(Score(answers) == before && before.total == 1)
    }
}
