import Foundation

/// The words on a card of the stack on Study (ui-spec 4.1, [P]).
struct CardWords: Equatable {
    let type, front, back: String

    /// `shownAnswers` in the order they are shown, so the right one does not always come first.
    init(_ card: Card, shownAnswers: [String]) {
        type = card.kind.name
        switch card.kind {
        case .multipleChoice, .flashcard:
            (front, back) = (card.prompt, card.answer)
        case .trueFalse:
            (front, back) = (card.prompt + " True or false?", card.answer == "true" ? "True" : "False")
        case .thisOrThat:
            (front, back) = (Self.joined(card.prompt, shownAnswers), card.answer)
        }
    }

    /// "Which is usually bigger?" becomes "Which is usually bigger, a bacterium or a virus?"
    private static func joined(_ question: String, _ answers: [String]) -> String {
        guard answers.count == 2 else { return question }
        var start = question[...]
        while let last = start.last, last.isWhitespace || "?.:!,".contains(last) { start.removeLast() }
        return "\(start), \(insideASentence(answers[0])) or \(insideASentence(answers[1]))?"
    }

    /// Only an article gets a small letter. Any other first word can be a name.
    private static func insideASentence(_ answer: String) -> String {
        guard let article = ["A ", "An ", "The "].first(where: answer.hasPrefix) else { return answer }
        return article.lowercased() + answer.dropFirst(article.count)
    }
}

extension CardKind {
    /// As in the type menu of New set (ui-spec 4.4).
    var name: String {
        switch self {
        case .multipleChoice: "Multiple choice"
        case .trueFalse: "True or false"
        case .thisOrThat: "This or that"
        case .flashcard: "Flashcard"
        }
    }
}
