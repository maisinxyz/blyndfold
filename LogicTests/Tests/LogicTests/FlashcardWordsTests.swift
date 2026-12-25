import Foundation
import Testing
@testable import Logic

/// The words of a flashcard (ui-spec 4.25) and what its buttons do.
@MainActor
struct FlashcardWordsTests {
    private func titles(_ bench: Bench) -> [String] { bench.state.flashcardButtons.map(\.title) }

    @Test func theLineAboveTheCard() {
        var state = SessionState()
        #expect(state.flashcardLine == "")
        state.flashcard = FlashcardState(termFirst: true, canListen: true)
        #expect(state.flashcardLine == "Say what it means, in your own words.")
        state.flashcard?.isFlipped = true  // it says what to do, so it stays when the card turns
        #expect(state.flashcardLine == "Say what it means, in your own words.")
        state.flashcard = FlashcardState(termFirst: false, canListen: true)
        #expect(state.flashcardLine == "Say the term out loud.")
        state.flashcard?.canListen = false
        #expect(state.flashcardLine == "Think of the answer, then tap the card.")
    }

    @Test func theWordUnderTheCard() {
        let bench = Bench.flashcard()
        #expect(bench.state.flashcardStatus == "")
        bench.readFlashcard()
        #expect(bench.state.flashcardStatus == "Listening")
        bench.listener.hear("meaning")
        #expect(bench.state.flashcardStatus == "")  // the heard words take its place
        bench.clock.advance(1.5)
        #expect(bench.state.flashcardStatus == "Right")
        #expect(Bench.flashcard(at: .notQuite).state.flashcardStatus == "Not quite")
        #expect(Bench.flashcard(at: .flipped).state.flashcardStatus == "")
        bench.engine.exit()
        #expect(bench.state.flashcardStatus == "")
    }

    @Test(arguments: [("Knew it", Logic.Result.right), ("Missed it", .wrong)])
    func theTwoButtons(title: String, result: Logic.Result) throws {
        let bench = Bench.flashcard(.no)
        #expect(titles(bench) == ["Knew it", "Missed it"])
        bench.readFlashcard()
        #expect(titles(bench) == ["Knew it", "Missed it"])
        bench.engine.press(try #require(bench.state.flashcardButtons.first { $0.title == title }).action)
        #expect(bench.last.answers.last?.result == result)
        #expect(titles(bench) == [])  // answered
    }

    @Test func noButtonsWithAMicrophone() {
        let bench = Bench.flashcard()
        #expect(titles(bench) == [])
        bench.readFlashcard()
        #expect(titles(bench) == [])
        bench.listener.end(.failed)
        #expect(titles(bench) == ["Knew it", "Missed it"])
        #expect(Bench.flashcard(.notAsked).state.flashcardButtons.isEmpty)  // the box is open
        #expect(Bench().state.flashcardButtons.isEmpty)
    }

    @Test(arguments: Bench.Spot.allCases)
    func noPageAndNoHintAndTheScreenStaysOn(spot: Bench.Spot) {
        let state = Bench.flashcard(at: spot).state
        #expect(state.page == nil && state.hint == "" && state.keepsScreenOn)
    }
}
