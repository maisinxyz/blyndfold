import Foundation

/// What One session shows: one sitting from Stats, or the whole round after See answers (ui-spec 4.13).
/// Make it again after peeling to see the new marks. nil then: the session is gone, because the stats were reset.
struct SessionFacts {
    struct Row: Identifiable {
        let id: Int           // its place in the session. A damaged file can hold a card twice
        let card: UUID
        let session: UUID?    // the sitting that holds the answer, for peeling
        let question: String
        let answer: String?   // under the tape. nil: the card was deleted, so there is no tape
        let result: Result    // for the colour of the tag
        let tag: String
    }
    struct Filter {
        let filter: AnswerFilter
        let words: String        // "Wrong 1"
        let rows: [Row]          // none: `nothing` shows
        let study: CardsButton?
    }
    static let nothing = "Nothing here."

    let title: String    // "Today, 8:00 AM". Of a whole round: when its last sitting started
    let name: String
    let cover: String?   // nil for a deleted set and for cards from several sets
    let words: String    // "6 of 8 right, 4 min"
    let rightShare, wrongShare, skippedShare: Double  // of the bar. All 0 without answers
    let filters: [Filter]

    /// One sitting. `calendar` is the phone's.
    init?(session id: UUID, sessions: [SessionRecord], sets: [StudySet], now: Date, calendar: Calendar) {
        guard let session = sessions.last(where: { $0.id == id }) else { return nil }
        self.init(session, answers: session.answers.map { ($0, id) }, seconds: session.activeSeconds, sets: sets, now: now, calendar: calendar)
    }

    /// A finished round, with the same numbers as Set finished. It can have several sittings, and each saved its own answers.
    /// Example: cards A and B on Monday, C on Tuesday. `round` has all three answers and the id of Tuesday. Peeling A must mark
    /// Monday's session, so this looks up for each card which sitting holds its answer.
    init?(round: RoundSnapshot, sessions: [SessionRecord], sets: [StudySet], now: Date, calendar: Calendar) {
        guard let last = sessions.lastIndex(where: { $0.id == round.session }) else { return nil }
        // The newest answer of each card belongs to this round: an older round of the same kind ended before it.
        // Nothing after its last sitting, so a later round does not get mixed in.
        var saved: [UUID: (session: UUID, peeled: Bool)] = [:]
        for session in sessions[...last] where session.set == round.set && session.kind == round.kind {
            for answer in session.answers { saved[answer.card] = (session.id, answer.peeled) }
        }
        let answers = round.answers.map { answer in
            var answer = answer
            answer.peeled = saved[answer.card]?.peeled ?? answer.peeled  // the round does not know about the tape
            return (answer, saved[answer.card]?.session)
        }
        self.init(sessions[last], answers: answers, seconds: round.roundSeconds, sets: sets, now: now, calendar: calendar)
    }

    private init(_ session: SessionRecord, answers: [(record: AnswerRecord, session: UUID?)], seconds: Double, sets: [StudySet], now: Date, calendar: Calendar) {
        let lookup = SetLookup(sets), score = Score(answers.map(\.record)), all = Double(max(1, score.total))
        title = StatsWords.time(of: session, today: LocalDay(now, calendar: calendar), calendar: calendar)
        name = lookup.name(of: session.set)
        cover = lookup.cover(of: session.set)
        words = session.kind.result(score) + (session.kind == .flipping || score.total == 0 ? "" : " right") + ", " + StatsWords.minutes(seconds)
        (rightShare, wrongShare, skippedShare) = (Double(score.right) / all, Double(score.wrong) / all, Double(score.skipped) / all)

        let rows = answers.enumerated().map { place, answer in
            let words = lookup.card(answer.record.card).map(CardWords.init(hidingTheAnswerOf:))
            return Row(id: place, card: answer.record.card, session: answer.session, question: words?.front ?? "This card was deleted",
                       answer: words?.back, result: answer.record.result, tag: answer.record.tag)
        }
        filters = AnswerFilter.allCases.map { filter in
            let rows = zip(rows, answers).filter { !filter.of([$1.record]).isEmpty }.map(\.0)
            return Filter(filter: filter, words: "\(filter.name) \(rows.count)", rows: rows,
                          study: lookup.button(for: rows.map(\.card), words: filter.studyWords))
        }
    }
}

extension CardWords {
    /// A session does not save in which order the answers of this or that were shown. The right one first would give it away
    /// under the tape, so here they stand by the alphabet, every time the same.
    init(hidingTheAnswerOf card: Card) {
        self.init(card, shownAnswers: ([card.answer] + card.wrong.prefix(1)).sorted())
    }
}

private extension AnswerRecord {
    var tag: String {
        switch result {
        case .right: peeled ? "Right, looked at" : "Right"
        case .wrong: "Wrong"
        case .skipped: "Skipped"
        }
    }
}

private extension AnswerFilter {
    var name: String {
        switch self {
        case .all: "All"
        case .wrong: "Wrong"
        case .skipped: "Skipped"
        case .lookedAt: "Looked at"
        }
    }

    func studyWords(_ count: Int) -> String {
        switch self {
        case .all: count == 1 ? "Study this one again" : "Study all \(count) again"
        case .wrong: count == 1 ? "Study the wrong one" : "Study the \(count) wrong ones"
        case .skipped: count == 1 ? "Study the skipped one" : "Study the \(count) skipped ones"
        case .lookedAt: count == 1 ? "Study the one I looked at" : "Study the \(count) I looked at"
        }
    }
}
