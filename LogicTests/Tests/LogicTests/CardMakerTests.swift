import Foundation
import Testing
@testable import Logic

/// Gives back what the test says, and counts how often it was asked.
private actor FakeCardMaker: CardMaking {
    private let work: @Sendable (String) async throws -> MadeCards
    private(set) var asked: [String] = []

    init(_ work: @escaping @Sendable (String) async throws -> MadeCards) { self.work = work }
    init(answers: [String], skipped: [String] = []) {
        self.init { _ in
            MadeCards(cards: answers.map { answer in
                let id = UUID()
                return DraftCard(id: id, card: Card(id: id, kind: .flashcard, prompt: "Term", answer: answer, wrong: []), originalWords: nil, textAnswer: nil)
            }, skipped: skipped)
        }
    }
    func cards(from notes: String) async throws -> MadeCards {
        asked.append(notes)
        return try await work(notes)
    }
}

private struct ModelBroke: Error {}

struct CardMakerTests {
    private let notes = "Osmosis: water moving"
    private let rules = FakeCardMaker(answers: ["from the rules"], skipped: ["a line"])

    @Test func withoutAModelTheRulesWork() async throws {
        let made = try await CardMaker(model: nil, rules: rules).cards(from: notes)
        #expect(made.cards.map(\.card.answer) == ["from the rules"])  // the rules are not checked against the notes
        #expect(made.skipped == ["a line"])
        #expect(await rules.asked == [notes])
    }

    @Test func theModelGoesFirstAndIsChecked() async throws {
        let model = FakeCardMaker(answers: ["water moving", "made up"], skipped: ["Hello"])
        let made = try await CardMaker(model: model, rules: rules).cards(from: notes)
        #expect(made.cards.map(\.card.answer) == ["water moving"])
        #expect(made.skipped == ["Hello"])
        #expect(await model.asked == [notes])
        #expect(await rules.asked.isEmpty)
    }

    @Test(arguments: [[], ["made up"]])
    func nothingUsableFromTheModelMeansTheRules(answers: [String]) async throws {
        let made = try await CardMaker(model: FakeCardMaker(answers: answers, skipped: ["Hello"]), rules: rules).cards(from: notes)
        #expect(made.cards.map(\.card.answer) == ["from the rules"])
        #expect(made.skipped == ["a line"])
    }

    @Test func aModelThatFailsMeansTheRules() async throws {
        let made = try await CardMaker(model: FakeCardMaker { _ in throw ModelBroke() }, rules: rules).cards(from: notes)
        #expect(made.cards.map(\.card.answer) == ["from the rules"])
    }

    /// The model stopped by itself. The user did not cancel, so he still gets cards.
    @Test func aModelThatStopsItselfMeansTheRules() async throws {
        let made = try await CardMaker(model: FakeCardMaker { _ in throw CancellationError() }, rules: rules).cards(from: notes)
        #expect(made.cards.map(\.card.answer) == ["from the rules"])
    }

    @Test func anErrorOfTheRulesIsPassedOn() async {
        await #expect(throws: ModelBroke.self) {
            try await CardMaker(model: nil, rules: FakeCardMaker { _ in throw ModelBroke() }).cards(from: notes)
        }
    }

    // MARK: Cancelling

    /// How a model can end after Back was tapped.
    enum End: CaseIterable { case cancelled, otherError, cards }

    @Test(arguments: End.allCases)
    func cancellingNeverStartsTheRules(end: End) async {
        let model = FakeCardMaker { _ in
            withUnsafeCurrentTask { $0?.cancel() }  // Back is tapped while the model works
            switch end {
            case .cancelled: throw CancellationError()
            case .otherError: throw ModelBroke()
            case .cards: return MadeCards(cards: [], skipped: [])
            }
        }
        let task = Task { [rules, notes] in try await CardMaker(model: model, rules: rules).cards(from: notes) }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(await model.asked.count == 1)
        #expect(await rules.asked.isEmpty)
    }

    @Test func cancelledBeforeTheStartAsksNobody() async {
        let model = FakeCardMaker(answers: ["water moving"])
        let task = Task { [rules, notes] in
            withUnsafeCurrentTask { $0?.cancel() }
            return try await CardMaker(model: model, rules: rules).cards(from: notes)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(await model.asked.isEmpty)
        #expect(await rules.asked.isEmpty)
    }

    @Test func cardsThatComeAfterCancellingAreDropped() async {
        let late = FakeCardMaker { _ in
            withUnsafeCurrentTask { $0?.cancel() }
            return MadeCards(cards: [], skipped: [])
        }
        let task = Task { [notes] in try await CardMaker(model: nil, rules: late).cards(from: notes) }
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
