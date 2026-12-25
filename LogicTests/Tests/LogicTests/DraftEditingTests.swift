import Foundation
import Testing
@testable import Logic

/// A card as the user typed it.
private func typedCard(_ kind: CardKind, _ prompt: String, _ answer: String, _ wrong: [String] = [], originalWords: String? = nil) -> DraftCard {
    var card = DraftCard(Card(id: UUID(), kind: kind, prompt: prompt, answer: answer, wrong: wrong))
    card.originalWords = originalWords
    return card
}

/// The rules of the New set and Edit set screens (engineering-spec 3.8, ui-spec 4.4).
struct DraftEditingTests {
    private func draft(_ cards: [DraftCard], name: String = "Biology") -> Draft {
        Draft(editing: nil, name: name, cover: "contours", cards: cards, notes: "")
    }
    private let full = typedCard(.flashcard, "Osmosis", "Water moving through a membrane")

    // MARK: Starting

    @Test func aNewSetHasThreeBlankFlashcards() {
        let new = Draft.new()
        #expect(new.editing == nil && new.name.isEmpty && new.notes.isEmpty && new.cover == "contours")
        #expect(new.cards.map(\.card.kind) == [.flashcard, .flashcard, .flashcard])
        #expect(new.cards.map(\.state) == [.empty, .empty, .empty])
        #expect(new.cards.allSatisfy { $0.id == $0.card.id } && Set(new.cards.map(\.id)).count == 3)
        #expect(!new.canSave && new.halfFilled.isEmpty && new.finishedCards.isEmpty)
    }

    @Test func theCoversAreInTheOrderOfTheSheet() {
        #expect(Covers.all == ["contours", "rings", "waves", "halftone", "slashes", "orbits", "horizon", "cubes", "rays"])
    }

    @Test func editingKeepsEverythingOfTheSet() {
        var set = testSet("Biology")
        set.cards.append(Card(id: UUID(), kind: .multipleChoice, prompt: "Energy?", answer: "Mitochondria", wrong: ["Nucleus", "Ribosome", "Cell wall"]))
        let draft = Draft(editing: set)
        #expect(draft.editing == set.id && draft.name == "Biology" && draft.cover == "waves" && draft.notes.isEmpty)
        #expect(draft.cards.map(\.id) == set.cards.map(\.id))
        #expect(draft.finishedCards.map(\.id) == set.cards.map(\.id))
        #expect(draft.finishedCards.last?.wrong == ["Nucleus", "Ribosome", "Cell wall"])
        #expect(draft.canSave && draft.halfFilled.isEmpty && !draft.cards.contains(where: \.needsHelp))
    }

    // MARK: Adding, deleting, moving

    @Test func aNewCardComesLast() {
        var draft = draft([full])
        let id = draft.addCard()
        #expect(draft.cards.map(\.id) == [full.id, id])
        #expect(draft.cards[1].card.kind == .flashcard && draft.cards[1].state == .empty)
    }

    @Test func undoPutsACardBackAtItsPlace() throws {
        let cards = (0..<3).map { typedCard(.flashcard, "\($0)", "") }
        var draft = draft(cards)
        let removed = draft.deleteCard(cards[1].id)
        let deleted = try #require(removed)
        #expect(draft.cards.map(\.id) == [cards[0].id, cards[2].id])
        draft.putBack(deleted)
        #expect(draft.cards.map(\.id) == cards.map(\.id) && draft.cards[1].card.prompt == "1")
        draft.putBack(deleted)  // a second tap on Undo
        #expect(draft.cards.count == 3)
    }

    @Test func undoWorksWhenThereAreFewerCardsNow() throws {
        let cards = (0..<3).map { typedCard(.flashcard, "\($0)", "") }
        var draft = draft(cards)
        let removed = draft.deleteCard(cards[2].id)
        let last = try #require(removed)
        _ = draft.deleteCard(cards[0].id)
        _ = draft.deleteCard(cards[1].id)
        #expect(draft.cards.isEmpty)
        draft.putBack(last)
        #expect(draft.cards.map(\.id) == [cards[2].id])
    }

    @Test(arguments: [(0, 2, [1, 2, 0]), (2, 0, [2, 0, 1]), (1, 1, [0, 1, 2]), (0, 99, [1, 2, 0]), (2, -5, [2, 0, 1])])
    func aCardMoves(from: Int, to: Int, order: [Int]) {
        let cards = (0..<3).map { typedCard(.flashcard, "\($0)", "") }
        var draft = draft(cards)
        draft.moveCard(cards[from].id, to: to)
        #expect(draft.cards.map(\.id) == order.map { cards[$0].id })
    }

    @Test func anUnknownCardChangesNothing() {
        var draft = draft([full])
        let nothing = draft.deleteCard(UUID())
        #expect(nothing == nil)
        draft.moveCard(UUID(), to: 0)
        #expect(draft.cards.map(\.id) == [full.id])
    }

    // MARK: Changing the type

    @Test func eachTypeShowsItsFields() {
        func fields(_ kind: CardKind) -> [DraftField] { typedCard(kind, "", "").fields }
        #expect(fields(.flashcard) == [.prompt, .answer])
        #expect(fields(.trueFalse) == [.prompt, .answer])
        #expect(fields(.thisOrThat) == [.prompt, .answer, .wrong(0)])
        #expect(fields(.multipleChoice) == [.prompt, .answer, .wrong(0), .wrong(1), .wrong(2)])
    }

    @Test func changingTheTypeAndBackLosesNothing() {
        var card = typedCard(.multipleChoice, "Energy?", "Mitochondria", ["Nucleus", "Ribosome", "Cell wall"])
        for kind in [CardKind.thisOrThat, .flashcard, .trueFalse, .multipleChoice] {
            card.changeKind(to: kind)
            #expect(card.card.kind == kind && card.card.prompt == "Energy?")
            #expect(card.state == .full)
        }
        #expect(card.card.answer == "Mitochondria" && card.card.wrong == ["Nucleus", "Ribosome", "Cell wall"])
    }

    @Test func trueOrFalseStartsOnTrueAndGivesTheTypedAnswerBack() {
        var card = full
        card.changeKind(to: .trueFalse)
        #expect(card.card.answer == "true" && card.textAnswer == "Water moving through a membrane")
        card[.answer] = "false"
        card.changeKind(to: .trueFalse)  // the type it already has
        #expect(card.card.answer == "false" && card.textAnswer == "Water moving through a membrane")
        card.changeKind(to: .flashcard)
        #expect(card.card.answer == "Water moving through a membrane" && card.textAnswer == nil)
    }

    @Test func aSavedTrueOrFalseCardHasNoAnswerInAnotherType() {
        var card = typedCard(.trueFalse, "Arteries carry blood toward the heart.", "false")
        card.changeKind(to: .flashcard)
        #expect(card.state == .halfFilled([.answer]) && card.card.answer.isEmpty)
    }

    // MARK: Empty, half-filled, full

    @Test func theStateOfACard() {
        #expect(typedCard(.flashcard, " \n", "\t").state == .empty)
        #expect(typedCard(.flashcard, "Osmosis", " ").state == .halfFilled([.answer]))
        #expect(typedCard(.flashcard, "", "Water").state == .halfFilled([.prompt]))
        #expect(typedCard(.trueFalse, " ", "true").state == .empty)
        #expect(typedCard(.trueFalse, "Water is wet.", "false").state == .full)
        #expect(typedCard(.thisOrThat, "Bigger?", "A bacterium").state == .halfFilled([.wrong(0)]))
        #expect(typedCard(.thisOrThat, "Bigger?", "A bacterium", ["A virus"]).state == .full)
        #expect(typedCard(.multipleChoice, "", "", ["", "", "x"]).state == .halfFilled([.prompt, .answer, .wrong(0), .wrong(1)]))
        #expect(typedCard(.multipleChoice, "?", "a", ["b", "c", "d"]).state == .full)
    }

    @Test func textsThatDoNotShowDoNotCount() {
        #expect(typedCard(.flashcard, "", "", ["Nucleus"]).state == .empty)
        #expect(typedCard(.thisOrThat, "?", "a", ["b", "a"]).state == .full)
    }

    /// Genotypes and units: "Tt" and "TT" are two answers.
    @Test func shortSymbolsMayDifferInCapitals() {
        #expect(typedCard(.multipleChoice, "?", "Tt", ["TT", "tt", "tT"]).state == .full)
        #expect(typedCard(.thisOrThat, "?", "Paris", ["paris"]).state == .halfFilled([.wrong(0)]))
    }

    @Test func theSameChoiceTwiceIsNotFilled() {
        #expect(typedCard(.thisOrThat, "?", "A virus", [" a VIRUS "]).state == .halfFilled([.wrong(0)]))
        #expect(typedCard(.multipleChoice, "?", "a", ["bee", "Bee", "a"]).state == .halfFilled([.wrong(1), .wrong(2)]))
        #expect(typedCard(.multipleChoice, "", "", ["b", "b"]).state != .empty)
        #expect(typedCard(.thisOrThat, "a", "a", ["b"]).state == .full)  // the question is not a choice
        #expect(typedCard(.flashcard, "a", "a").state == .full)
    }

    @Test func aDamagedTrueOrFalseMustBeChosenAgain() {
        #expect(typedCard(.trueFalse, "Water is wet.", "maybe").state == .halfFilled([.answer]))
    }

    @Test func fieldsCanBeTypedInAnyOrder() {
        var card = typedCard(.multipleChoice, "?", "a")
        #expect(card[.wrong(2)].isEmpty && card[.wrong(-1)].isEmpty)
        card[.wrong(2)] = "d"
        card[.wrong(-1)] = "nothing"
        #expect(card.card.wrong == ["", "", "d"])
        #expect(card.state == .halfFilled([.wrong(0), .wrong(1)]))
        card[.prompt] = "Which?"
        #expect(card.card.prompt == "Which?")
    }

    // MARK: Needs your help

    @Test func aCardNeedsHelpUntilItIsFull() {
        var draft = draft([full, typedCard(.flashcard, "Osmosis", "", originalWords: "Osmosis:")])
        #expect(draft.cards.map(\.needsHelp) == [false, true])
        #expect(draft.halfFilled.map(\.card) == [draft.cards[1].id])
        draft.cards[1][.answer] = "Water moving"
        #expect(!draft.cards[1].needsHelp && draft.cards[0].id == full.id)  // it does not jump
        #expect(draft.halfFilled.isEmpty && draft.finishedCards.count == 2)
    }

    @Test func anEmptiedCardThatNeededHelpIsDropped() {
        let draft = draft([full, typedCard(.flashcard, "", " ", originalWords: "Osmosis:")])
        #expect(draft.halfFilled.isEmpty && draft.finishedCards.map(\.id) == [full.id])
    }

    // MARK: Saving

    @Test func saveNeedsANameAndAFullCard() {
        #expect(draft([full]).canSave)
        #expect(!draft([full], name: " \n").canSave && !draft([full], name: " ").hasName)
        #expect(!draft([typedCard(.flashcard, "Osmosis", "")]).canSave)
        #expect(!draft([]).canSave)
        #expect(draft([full, typedCard(.flashcard, "Osmosis", "")]).canSave)  // the button works, then the save waits
    }

    @Test func halfFilledCardsAreNamedInOrder() {
        let half = typedCard(.flashcard, "Osmosis", ""), other = typedCard(.thisOrThat, "", "a", ["a"])
        #expect(draft([half, full, typedCard(.flashcard, "", ""), other]).halfFilled
                == [HalfFilledCard(card: half.id, fields: [.answer]), HalfFilledCard(card: other.id, fields: [.prompt, .wrong(0)])])
    }

    @Test func finishedCardsAreTrimmedAndCut() throws {
        var card = typedCard(.thisOrThat, " Bigger?\n", " A bacterium ", [" A virus", "hidden"], originalWords: "Bigger")
        card.textAnswer = "hidden"
        let finished = try #require(draft([typedCard(.flashcard, " ", ""), card, typedCard(.flashcard, "Osmosis", "")]).finishedCards.first)
        #expect(finished.id == card.id && finished.kind == .thisOrThat)
        #expect(finished.prompt == "Bigger?" && finished.answer == "A bacterium" && finished.wrong == ["A virus"])
        #expect(draft([typedCard(.trueFalse, "Water is wet. ", "false", ["hidden"])]).finishedCards.map(\.wrong) == [[]])
    }

    // MARK: Cards from notes

    @Test func cardsFromNotesJoinTheTypedOnes() {
        let help = typedCard(.flashcard, "Osmosis", "", originalWords: "Osmosis:")
        let made = [help, typedCard(.trueFalse, "Water is wet.", "true")]
        let half = typedCard(.flashcard, "Mine", "")
        var draft = Draft.new()
        draft.name = "Bus notes"
        draft.notes = "Osmosis:"
        draft.cards += [full, half]
        draft.addCards(made)
        #expect(draft.cards.map(\.id) == [help.id, full.id, half.id, made[1].id])
        #expect(draft.name == "Bus notes" && draft.notes == "Osmosis:")
    }

    @Test func theSameCardIsNotAddedTwice() {
        func choice(_ wrong: [String]) -> DraftCard { typedCard(.multipleChoice, "?", "a", wrong) }
        var draft = draft([full, choice(["b", "c", "d"])])
        let new = typedCard(.trueFalse, "Osmosis", "true")
        draft.addCards([typedCard(.flashcard, " Osmosis ", full.card.answer), choice(["d", "b", "c"]), new, typedCard(.trueFalse, "Osmosis", "true")])
        #expect(draft.cards.count == 3 && draft.cards.last?.id == new.id)
    }

    @Test func noCardsFromTheNotesChangeNothing() {
        var draft = Draft.new()
        draft.addCards([])
        #expect(draft.cards.count == 3)
    }

    // MARK: Making cards again

    /// A draft whose cards were made from these notes.
    private func made(from notes: String, _ cards: [DraftCard]? = nil) -> Draft {
        var draft = Draft.new()
        draft.notes = notes
        draft.addCards(cards ?? [full])
        return draft
    }

    @Test func beforeTheFirstTimeAllNotesAreUsed() {
        var draft = draft([full])
        draft.notes = " Osmosis:\n\nCell: small"
        #expect(draft.notesToUse == draft.notes)
    }

    @Test func onlyNewLinesAreUsedTheSecondTime() {
        var draft = made(from: "Osmosis: water\nCell: small")
        #expect(draft.notesToUse.isEmpty)
        draft.notes = "Gene: DNA\n  Osmosis: water \r\nCell: very small\nAtom: tiny\n"
        #expect(draft.notesToUse == "Gene: DNA\nCell: very small\nAtom: tiny\n")
    }

    @Test func newBlankLinesAreNothingNew() {
        var draft = made(from: "Osmosis: water\nCell: small")
        draft.notes = "\nOsmosis: water\n \nCell: small\n\n"
        #expect(draft.notesToUse.isEmpty)
    }

    @Test func aLineThatStandsTwiceCountsTwice() {
        var draft = made(from: "a\nb\na")
        draft.notes = "a\na\nb\na"
        #expect(draft.notesToUse == "a")
    }

    @Test func linesOfEveryTimeStayUsed() {
        var draft = made(from: "a")
        draft.notes = "b"  // other notes in the same field
        draft.addCards([typedCard(.flashcard, "b", "b")])
        draft.notes = "a\nb\nc"
        #expect(draft.notesToUse == "c")
    }

    @Test func linesWithoutCardsCanBeTriedAgain() {
        var draft = made(from: "a")
        draft.notes = "a\nb"
        draft.addCards([])
        #expect(draft.notesToUse == "b")
    }

    @Test func allNotesAreUsedAgainWhenNoCardIsLeft() {
        var draft = made(from: "a\nb")
        _ = draft.deleteCard(full.id)
        #expect(draft.notesToUse == "a\nb")
        draft.addCard()
        #expect(draft.notesToUse == "a\nb")  // blank cards are no cards
        draft.addCards([full])
        #expect(draft.notesToUse.isEmpty && draft.usedNotes == "a\nb")
    }

    @Test func aCompletedCardThatNeededHelpDoesNotComeBack() {
        var draft = made(from: "Osmosis:", [typedCard(.flashcard, "Osmosis", "", originalWords: "Osmosis:")])
        draft.cards[0][.answer] = "Water moving"
        #expect(draft.notesToUse.isEmpty)
        draft.notes += "\nCell: small"
        #expect(draft.notesToUse == "Cell: small")
    }
}
