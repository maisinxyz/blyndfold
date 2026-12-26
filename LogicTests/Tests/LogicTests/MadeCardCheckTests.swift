import Foundation
import Testing
@testable import Logic

struct MadeCardCheckTests {
    private func made(_ kind: CardKind, _ prompt: String, _ answer: String, _ wrong: [String] = []) -> DraftCard {
        let id = UUID()
        return DraftCard(id: id, card: Card(id: id, kind: kind, prompt: prompt, answer: answer, wrong: wrong), originalWords: nil, textAnswer: nil)
    }
    private func passes(_ card: DraftCard, notes: String) -> Bool { !MadeCardCheck(notes: notes).passed([card]).isEmpty }
    private func finds(_ answer: String, in notes: String) -> Bool { passes(made(.flashcard, "Term", answer), notes: notes) }

    @Test func keepsGoodCardsOfEveryTypeInOrder() {
        let cards = [
            made(.flashcard, "Osmosis", "water moving through a membrane"),
            made(.trueFalse, "Osmosis moves salt.", "false"),
            made(.thisOrThat, "Water moving through a membrane", "Osmosis", ["Diffusion"]),
            made(.multipleChoice, "Which one moves water?", "Osmosis", ["Diffusion", "Mitosis", "Meiosis"]),
        ]
        let passed = MadeCardCheck(notes: "Osmosis: water moving through a membrane").passed(cards)
        #expect(passed.map(\.card.prompt) == cards.map(\.card.prompt))
        #expect(passed.map(\.card.answer) == cards.map(\.card.answer))
        #expect(passed.map(\.card.wrong) == cards.map(\.card.wrong))
    }

    @Test func everyCardGetsANewId() {
        var twin = made(.flashcard, "B", "two")
        let first = made(.flashcard, "A", "one")
        twin.id = first.id
        twin.card.id = first.id
        let passed = MadeCardCheck(notes: "one two").passed([first, twin])
        #expect(passed.count == 2)
        #expect(Set(passed.map(\.id) + [first.id]).count == 3)
        #expect(passed.allSatisfy { $0.id == $0.card.id })
    }

    // MARK: The answer must be in the notes

    @Test(arguments: ["The Cell Wall", "cell   wall", "cell wall.", " “cell wall” ", "cell\nwall", "Newton", "3.5 metres", "caf\u{E9}", "1914", "1914-1918", "-5 degrees", "U.S.", "it's"])
    func findsAnswers(answer: String) {
        #expect(finds(answer, in: "It has the cell\n  wall, not Newton's. 3.5 metres; cafe\u{301}. War: 1914–1918 at -5 degrees in the U.S. (it’s)"))
    }

    @Test(arguments: [
        ("cell", "The cells are small"), ("art", "The heart beats"), ("metal", "Oxygen is a non-metal"),
        ("well", "A well-known fact"), ("5", "It is 3.5 high"), ("3", "It is 3.5 high"), ("1", "There are 1,000 of them"),
        ("5 degrees", "It was -5 degrees"), ("x", "The area is x²"), ("cell wall", "The cell has a wall"),
        ("cell wall", "One cell. Wall two"), ("Energy", ""),
    ])
    func rejectsWhatIsNotThere(answer: String, notes: String) {
        #expect(!finds(answer, in: notes))
    }

    @Test(arguments: [
        ("−273", "Zero: -273 °C"), ("-273", "Zero: - 273 °C"), ("- 273", "Zero is −273 °C"), ("-273", "Zero is – 273 °C"), ("1", "Charge: +1"), ("+1", "Charge: + 1"),
        ("5 mg", "Vitamin A - 5 mg"), ("Vitamin A - 5 mg", "Vitamin A - 5 mg"), ("1945", "The end:\n- 1945"), ("1914 – 1918", "War: 1914-1918"),
        ("< 7", "Acid: pH <7"), ("Cl-", "Chloride: Cl-"), ("Osmosis", "Osmosis- movement of water"), ("5", "Age: ~5"),
    ])
    func findsAnswersWithSigns(answer: String, notes: String) {
        #expect(finds(answer, in: notes))
    }

    @Test(arguments: [
        ("273", "Zero: −273 °C"), ("273", "Zero: - 273 °C"), ("273 °C", "Zero is - 273 °C"), ("-5 mg", "Vitamin A: 5 mg"), ("5", "Loss: -$5"), ("$5", "Loss: -$5"),
        ("-1", "Charge: +1"), ("7", "Acid: pH < 7"), ("5 mm", "Error: ±5 mm"), ("Cl", "Chloride: Cl-"), ("Na", "Sodium: Na+"), ("Ca2", "Calcium: Ca2+"), ("10", "Thousand: 10^3"), ("10 m", "Speed: 10 m/s"),
        ("5", "Half: -.5"), ("5", "Tax: 5%"), ("5", "Price: $5"), ("isn", "It isn't alive"), ("5", "Solution: x = − 5"), ("000", "Many: 1 000"), ("SO4 2", "Sulfate: SO4 2-"),
    ])
    func rejectsAnswersThatLostTheirSign(answer: String, notes: String) {
        #expect(!finds(answer, in: notes))
    }

    @Test func capitalsCountInShortSymbolsOnly() {
        #expect(passes(made(.multipleChoice, "Q", "Tt", ["TT", "tt", "tT"]), notes: "Pea: Tt"))
        #expect(!passes(made(.thisOrThat, "Q", "Paris", ["paris"]), notes: "Paris"))
    }

    @Test func oneNumberWithOtherSignsIsOneAnswer() {
        #expect(!passes(made(.thisOrThat, "Q", "-5", ["-5.0"]), notes: "Low: -5"))
        #expect(!passes(made(.thisOrThat, "Q", "5 m", ["5m"]), notes: "Long: 5 m"))
        #expect(!passes(made(.thisOrThat, "Q", "-1", ["− 1"]), notes: "Charge: -1"))
        #expect(!passes(made(.thisOrThat, "Q", "+1", ["1"]), notes: "Charge: +1"))
        #expect(passes(made(.thisOrThat, "Q", "-1", ["1"]), notes: "Charge: -1"))
    }

    @Test func looksFurtherWhenTheFirstPlaceIsPartOfAWord() {
        #expect(finds("cell", in: "Cells, unicell and one cell"))
    }

    @Test func alphabetsWithoutSpacesHaveNoWordEnds() {
        #expect(finds("細胞", in: "人體的細胞很小"))
        #expect(finds("DNA", in: "細胞有DNA分子"))
        #expect(!finds("歷史", in: "人體的細胞很小"))
        #expect(finds("कोशिका", in: "यह कोशिका है।"))
        #expect(!finds("कोशिक", in: "यह कोशिका है।"))
    }

    // MARK: The shape of a card

    @Test func multipleChoiceNeedsFourDifferentAnswers() {
        let notes = "Osmosis"
        #expect(!passes(made(.multipleChoice, "?a", "Osmosis", ["B", "C"]), notes: notes))
        #expect(!passes(made(.multipleChoice, "?a", "Osmosis", ["B", "C", "D", "E"]), notes: notes))
        #expect(!passes(made(.multipleChoice, "?a", "Osmosis", ["Bee", "C", "bee."]), notes: notes))
        #expect(!passes(made(.multipleChoice, "?a", "Osmosis", ["B", "C", " osmosis"]), notes: notes))
        #expect(!passes(made(.multipleChoice, "?a", "Osmosis", ["B", "C", " "]), notes: notes))
    }

    @Test func thisOrThatNeedsTwoDifferentAnswers() {
        #expect(!passes(made(.thisOrThat, "Q", "Osmosis"), notes: "Osmosis"))
        #expect(!passes(made(.thisOrThat, "Q", "Osmosis", ["osmosis"]), notes: "Osmosis"))
        #expect(!passes(made(.thisOrThat, "Q", "Osmosis", ["B", "C"]), notes: "Osmosis"))
    }

    @Test func trueOrFalseMustSayTrueOrFalse() {
        #expect(passes(made(.trueFalse, "Water is wet", "true"), notes: "Water is wet"))
        #expect(!passes(made(.trueFalse, "Water is wet", "yes"), notes: "yes, water is wet"))
        #expect(!passes(made(.trueFalse, "Water is wet", "wet"), notes: "Water is wet"))
    }

    @Test func aBlankSideIsRejected() {
        #expect(!passes(made(.flashcard, " \n", "Water"), notes: "Water"))
        #expect(!passes(made(.flashcard, "Rain", " "), notes: "Water"))
        #expect(!passes(made(.flashcard, "Rain", "."), notes: "Water."))
        #expect(!passes(made(.trueFalse, "", "true"), notes: "Water"))
    }

    @Test func typesWithoutWrongAnswersLoseThem() {
        #expect(MadeCardCheck(notes: "Water").passed([made(.flashcard, "Rain", "Water", ["Fire"])]).first?.card.wrong == [])
    }

    @Test func aRepeatedCardComesOnce() {
        let check = MadeCardCheck(notes: "Water. Ice")
        let cards = [made(.flashcard, "Rain", "Water"), made(.flashcard, " rain", "water."), made(.thisOrThat, "Rain", "Water", ["Ice"]),
                     made(.flashcard, "Rain", "Ice")]
        #expect(check.passed(cards).map(\.card.answer) == ["Water", "Ice"])
    }

    /// One of the two is wrong, and the check cannot know which.
    @Test func aStatementThatIsTrueAndFalseGoes() {
        let cards = [made(.trueFalse, "Water is wet.", "true"), made(.trueFalse, "Ice is cold", "true"), made(.trueFalse, "water is  wet", "false"),
                     made(.trueFalse, "Water is wet", "true"), made(.flashcard, "Water is wet", "true")]
        #expect(MadeCardCheck(notes: "true").passed(cards).map(\.card.kind) == [.trueFalse, .flashcard])
        // One that says neither is rejected, and takes no other with it.
        #expect(MadeCardCheck(notes: "").passed([made(.trueFalse, "Ice is cold", "true"), made(.trueFalse, "Ice is cold", "no")]).count == 1)
    }

    /// A rejected card must not count as the first one of a pair.
    @Test func aRejectedCardDoesNotBlockAGoodOne() {
        let cards = [made(.thisOrThat, "Rain", "Water"), made(.flashcard, "Rain", "Water")]
        #expect(MadeCardCheck(notes: "Water").passed(cards).map(\.card.kind) == [.flashcard])
    }

    @Test func longNotesAreFast() throws {
        let notes = (0..<10_000).map { "word\($0)" }.joined(separator: " ")
        let cards = (0..<500).map { made(.flashcard, "Term \($0)", "word\($0 * 19) word\($0 * 19 + 1)") }
        let start = ThreadTime.now()
        #expect(MadeCardCheck(notes: notes).passed(cards).count == 500)
        let time = try #require(ThreadTime.now().since(start))
        print("500 cards checked:", time)
        #expect(time < .seconds(5))
    }
}
