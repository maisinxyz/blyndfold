// The words of a session and what its buttons do, so they can be tested without a screen.
// The words are from ui-spec 4.1, 4.6, 4.9, 4.10, 4.11 and 4.26.

/// Everything a button on a page without a question can do.
enum SessionAction {
    case onlyMissed, wholeSet, yes, no, keepGoing, exit, studyMissed, studyAgain
}

/// What covers the question, or comes before or after it: a title, some words and buttons.
struct SessionPage {
    var title: String
    var text: [String]
    var buttons: [(title: String, action: SessionAction)]
}

/// What is said about one answer, in words, because colour never says it alone (D-51).
enum AnswerMark: String {
    case reading = "Reading", current = "Current", right = "Right", wrong = "Wrong"
}

extension SessionEngine {
    func press(_ action: SessionAction) {
        switch action {
        case .onlyMissed: chooseScope(onlyMissed: true)
        case .wholeSet: chooseScope(onlyMissed: false)
        case .yes: confirm(true)
        case .no: confirm(false)
        case .keepGoing: resume()
        case .exit: exit()
        case .studyMissed: studyMissed()
        case .studyAgain: studyAgain()
        }
    }
}

extension SessionState {
    /// "Biology, question 7 of 15". Before the first question only the name.
    var whereItIs: String { number == 0 ? name : "\(name), question \(number) of \(total)" }

    /// nil while the question itself is what the user must see.
    var page: SessionPage? {
        switch phase {
        case .idle, .question, .option, .window, .feedback, .permissionBox: nil
        case .askingScope:
            SessionPage(title: "You missed \(missedCount) last time", text: ["\(name), \(total) cards"],
                        buttons: [("Only the \(missedCount) I missed", .onlyMissed), ("The whole set", .wholeSet), ("Back", .exit)])
        case .confirming:
            SessionPage(title: "Did you mean \(answerToConfirm)?", text: ["That one was hard to read. Nod for yes, shake for no."],
                        buttons: [("Yes, \(answerToConfirm)", .yes), ("No, try again", .no)])
        case .paused where showsExitCard:
            SessionPage(title: "Are you sure you want to exit?",
                        text: [whereItIs, hasPlace ? "Your place is saved, so you can continue later." : "Your answers are saved."],
                        buttons: [("Keep studying", .keepGoing), ("Exit", .exit)])
        case .paused:
            SessionPage(title: "Paused", text: [whereItIs], buttons: [("Keep going", .keepGoing), ("Exit", .exit)])
        case .finished: finishedPage
        }
    }

    /// Not for picked cards, and not after the last answer: the round is saved as finished then. The bar cannot tell:
    /// after flipping on Study a card that was passed has no answer, and a card that comes again has one already.
    private var hasPlace: Bool { roundKind != .picked && !roundIsOver }

    private var answerToConfirm: String {
        guard let toConfirm else { return "" }
        return kind == .trueFalse ? answers[toConfirm].lowercased() : answers[toConfirm]
    }

    private var finishedPage: SessionPage {
        let score = score ?? Score([])
        return SessionPage(title: "Set finished",
                           text: [name, "\(score.percent)%", "\(score.right) of \(score.total) right",
                                  "\(score.wrong) wrong, \(score.skipped) skipped"],
                           buttons: [score.missed.isEmpty ? ("Study again", .studyAgain) : ("Study \(score.missed.count) missed", .studyMissed),
                                     ("Done", .exit)])
    }

    // MARK: The question

    /// Without headphones the voice says left and right too.
    func title(ofAnswer answer: Int) -> String {
        kind == .thisOrThat ? (answer == 0 ? "Left: " : "Right: ") + answers[answer] : answers[answer]
    }

    /// Never says which answer was right after a miss (D-41): only the picked one gets a mark.
    func mark(ofAnswer answer: Int) -> AnswerMark? {
        if let picked { return picked.answer == answer ? (picked.isRight ? .right : .wrong) : nil }
        guard litOption == answer else { return nil }
        return phase == .option ? .reading : .current
    }

    /// What a finger on the head can do now. Empty when nothing counts.
    var hint: String {
        guard !finger.isEmpty else { return "" }
        let words = switch kind {
        case .multipleChoice:  // picking comes last, so the rest stays in place when the first answer starts and it can be picked
            ["Right: next answer", "Left: the one before", "Down and hold: repeat"] + (litOption == nil ? [] : ["Down and let go: pick"])
        case .trueFalse:
            ["Down and let go: true", "Left and right: false", "Down and hold: repeat"]
        case .thisOrThat: ["Left or right: pick that side", "Down and hold: repeat"]
        case .flashcard: [String]()  // no head to drag
        }
        return words.joined(separator: ". ") + "."
    }

    /// While the app reads or waits for an answer, "whole set or missed" too (engineering-spec 3.6).
    var keepsScreenOn: Bool {
        switch phase {
        case .askingScope, .question, .option, .window, .confirming, .feedback, .permissionBox: true
        case .idle, .paused, .finished: false
        }
    }
}

extension RoundRequest {
    /// Under the name of a set: "Start, 15 cards" or "Continue, question 7 of 15".
    var startWords: String {
        guard let place else { return "Start, \(cards.filter(SessionRound.canBeAsked).count) cards" }
        let round = SessionRound(set: set, kind: kind, cards: cards, difficulty: [:], queue: place.queue, position: place.position)
        return round.isOver ? "Continue" : "Continue, question \(round.number) of \(round.bar.count)"
    }
}
