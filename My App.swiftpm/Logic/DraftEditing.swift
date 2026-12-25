import Foundation

// The rules of the New set and Edit set screens (engineering-spec 3.8, ui-spec 4.4).

/// Every tunable number of a draft ([P]).
struct DraftSettings {
    var blankCards = 3  // in a new set
}

/// The pictures in ui-kit/covers, in the order of the cover sheet.
enum Covers {
    static let first = "contours"  // what a new set starts with
    static let all = [first, "rings", "waves", "halftone", "slashes", "orbits", "horizon", "cubes", "rays"]
}

/// One place to type in a card. For true or false, `answer` is the two buttons.
enum DraftField: Equatable { case prompt, answer, wrong(Int) }

/// What Save says about a card, with the fields that wait for the user.
enum CardState: Equatable { case empty, halfFilled([DraftField]), full }

/// A card that makes the save wait.
struct HalfFilledCard: Equatable { var card: UUID; var fields: [DraftField] }

/// What Undo needs.
struct DeletedCard { var card: DraftCard; var index: Int }

// MARK: One card

extension DraftCard {
    init(_ card: Card) { self.init(id: card.id, card: card, originalWords: nil, textAnswer: nil) }

    static func blank() -> DraftCard { DraftCard(Card(id: UUID(), kind: .flashcard, prompt: "", answer: "", wrong: [])) }

    /// The fields that show for its type, from top to bottom.
    var fields: [DraftField] {
        switch card.kind {
        case .flashcard, .trueFalse: [.prompt, .answer]
        case .thisOrThat: [.prompt, .answer, .wrong(0)]
        case .multipleChoice: [.prompt, .answer, .wrong(0), .wrong(1), .wrong(2)]
        }
    }

    /// The text in a field. `wrong` can be shorter than the fields that show, so a missing one is blank.
    subscript(field: DraftField) -> String {
        get {
            switch field {
            case .prompt: card.prompt
            case .answer: card.answer
            case .wrong(let index): card.wrong.indices.contains(index) ? card.wrong[index] : ""
            }
        }
        set {
            switch field {
            case .prompt: card.prompt = newValue
            case .answer: card.answer = newValue
            case .wrong(let index):
                guard index >= 0 else { return }
                while card.wrong.count <= index { card.wrong.append("") }
                card.wrong[index] = newValue
            }
        }
    }

    /// Texts the new type does not show stay in the draft, so changing back loses nothing. Saving cuts them.
    mutating func changeKind(to kind: CardKind) {
        guard kind != card.kind else { return }
        if kind == .trueFalse {
            textAnswer = card.answer
            card.answer = "true"
        } else if card.kind == .trueFalse {
            card.answer = textAnswer ?? ""
            textAnswer = nil
        }
        card.kind = kind
    }

    var state: CardState {
        // True or false always has a chosen button, so only its statement tells whether anything was typed.
        let typed = card.kind == .trueFalse ? [.prompt] : fields
        if typed.allSatisfy({ Self.trimmed(self[$0]).isEmpty }) { return .empty }
        let unfilled = unfilledFields
        return unfilled.isEmpty ? .full : .halfFilled(unfilled)
    }

    /// It came from the notes unfinished and is still not full.
    var needsHelp: Bool { originalWords != nil && state != .full }

    /// The card as it is saved: trimmed, without the texts that do not show.
    var finished: Card {
        let wrong = fields.filter { $0 != .prompt && $0 != .answer }.map { Self.trimmed(self[$0]) }
        return Card(id: card.id, kind: card.kind, prompt: Self.trimmed(card.prompt), answer: Self.trimmed(card.answer), wrong: wrong)
    }

    private var unfilledFields: [DraftField] {
        var choices: Set<String> = []
        return fields.filter { field in
            let text = Self.trimmed(self[field])
            if text.isEmpty { return true }
            if field == .prompt { return false }
            if card.kind == .trueFalse { return text != "true" && text != "false" }  // a damaged file
            // The same choice twice: the card would have two right answers, or one option two times.
            // Capitals do not count, only in short symbols: "TT" and "Tt".
            return !choices.insert(text.asChoice).inserted
        }
    }

    /// The user sees the same card. The order of the wrong answers does not matter.
    fileprivate func showsTheSame(as other: DraftCard) -> Bool {
        let mine = finished, others = other.finished
        return mine.kind == others.kind && mine.prompt == others.prompt && mine.answer == others.answer
            && mine.wrong.sorted() == others.wrong.sorted()
    }

    /// Nothing was typed or erased, also not in fields that do not show. A blank wrong answer is the same as a missing one.
    fileprivate func hasTheSameTexts(as other: DraftCard) -> Bool {
        card.kind == other.card.kind && card.prompt == other.card.prompt && card.answer == other.card.answer
            && (textAnswer ?? "") == (other.textAnswer ?? "") && originalWords == other.originalWords
            && (0..<max(card.wrong.count, other.card.wrong.count)).allSatisfy { self[.wrong($0)] == other[.wrong($0)] }
    }

    fileprivate static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}

// MARK: The whole draft

extension Draft {
    static func new() -> Draft {
        Draft(editing: nil, name: "", cover: Covers.first, cards: (0..<DraftSettings().blankCards).map { _ in .blank() }, notes: "")
    }

    init(editing set: StudySet) {
        self.init(editing: set.id, name: set.name, cover: set.cover, cards: set.cards.map { DraftCard($0) }, notes: "")
    }

    var hasName: Bool { !DraftCard.trimmed(name).isEmpty }

    /// The cards that make the save wait, in their order.
    var halfFilled: [HalfFilledCard] {
        cards.compactMap { card in
            guard case .halfFilled(let fields) = card.state else { return nil }
            return HalfFilledCard(card: card.id, fields: fields)
        }
    }

    /// The full cards as they are saved.
    var finishedCards: [Card] { cards.filter { $0.state == .full }.map(\.finished) }

    /// Whether the Save button works. A half-filled card then still makes the save wait, so the user sees which one.
    var canSave: Bool { hasName && cards.contains { $0.state == .full } }

    /// Adds a blank card at the end. Returns its id, so the screen can scroll to it.
    @discardableResult mutating func addCard() -> UUID {
        let card = DraftCard.blank()
        cards.append(card)
        return card.id
    }

    mutating func deleteCard(_ id: UUID) -> DeletedCard? {
        guard let index = cards.firstIndex(where: { $0.id == id }) else { return nil }
        return DeletedCard(card: cards.remove(at: index), index: index)
    }

    /// Undo. At the end when there are fewer cards now.
    mutating func putBack(_ deleted: DeletedCard) {
        guard !cards.contains(where: { $0.id == deleted.card.id }) else { return }
        cards.insert(deleted.card, at: min(deleted.index, cards.count))
    }

    /// `index` is where the card is afterwards.
    mutating func moveCard(_ id: UUID, to index: Int) {
        guard let old = cards.firstIndex(where: { $0.id == id }) else { return }
        let card = cards.remove(at: old)
        cards.insert(card, at: min(max(index, 0), cards.count))
    }

    /// What to make cards from: only the lines that did not become cards yet, else a card the user fixed would come again.
    /// Empty: nothing new, so the screen just opens New set. A changed line counts as new.
    var notesToUse: String {
        guard let usedNotes, hasCards else { return notes }
        var used: [String: Int] = [:]  // how often a line may still be left out
        for line in Self.lines(of: usedNotes) { used[DraftCard.trimmed(String(line)), default: 0] += 1 }
        let new = Self.lines(of: notes).filter { line in
            let text = DraftCard.trimmed(String(line))
            guard !text.isEmpty, let left = used[text], left > 0 else { return true }  // blank lines stay: they part the paragraphs
            used[text] = left - 1
            return false
        }.joined(separator: "\n")
        return DraftCard.trimmed(new).isEmpty ? "" : new
    }

    private var hasCards: Bool { cards.contains { $0.state != .empty } }

    private static func lines(of text: String) -> [Substring] { text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) }

    /// Cards made from the notes join the typed ones. Blank cards go, and the ones that need help come first.
    /// Call it while `notes` is still the text they were made from: those lines are then used.
    mutating func addCards(_ made: [DraftCard]) {
        guard !made.isEmpty else { return }
        // Lines of an earlier time stay used, also when they are no longer in the field: their cards are still here.
        let earlier = hasCards ? usedNotes : nil
        usedNotes = [earlier, notesToUse].compactMap { $0 }.joined(separator: "\n")
        var all = cards.filter { $0.state != .empty }
        for card in made where !all.contains(where: { $0.showsTheSame(as: card) }) { all.append(card) }
        cards = all.filter(\.needsHelp) + all.filter { !$0.needsHelp }
    }

    /// Nothing changed since it was opened, so there is nothing to keep. `fresh` is what the screen opens without a draft.
    func isUnchanged(from fresh: Draft) -> Bool {
        name == fresh.name && cover == fresh.cover && notes == fresh.notes && cards.count == fresh.cards.count
            && zip(cards, fresh.cards).allSatisfy { card, other in
                // Every new set gets new ids, so there they say nothing.
                card.hasTheSameTexts(as: other) && (editing == nil || card.id == other.id)
            }
    }
}
