import Foundation

/// How far the user is in one set: on Study (ui-spec 4.1) and in its row on Sets (4.2).
/// Cards that cannot be asked are in no number. [P]
struct SetProgress: Equatable {
    // Study: the round its button opens.
    var isNew: Bool          // nothing of it was studied yet
    var continues: Bool      // the button goes on with an open round
    var card, total: Int     // card 7 of 15
    var missed: Set<UUID>    // last time. A new round asks about them (picture 67), Continue never does
    // The row: always the round of the whole set, also while a round of only the missed cards is open.
    var done, doneOf: Int

    /// False when nothing in the set can be asked yet.
    var canStart: Bool { total > 0 }
    var button: String { continues ? "Continue" : "Start" }
    var words: String { isNew || total == 0 ? "New, \(total) \(total == 1 ? "card" : "cards")" : Self.words(card: card, of: total) }
    var share: Double { total == 0 ? 0 : Double(card - 1) / Double(total) }

    var rowWords: String { isNew || doneOf == 0 ? "New" : "\(done) of \(doneOf) done" }
    var rowShare: Double { doneOf == 0 ? 0 : Double(done) / Double(doneOf) }

    /// Also on the cards of the stack.
    static func words(card: Int, of total: Int) -> String { "Card \(card) of \(total)" }
}

extension SetProgress {
    /// `open` is what Continue opens, `openWhole` the open round of the whole set, `new` what Start opens. nil: there is none.
    /// `passed` are the cards the saved place of the whole set is past, nil without a place. Used when that round cannot go on:
    /// of the cards the set has now, only those are done. Cards that were added since are not.
    init(open: RoundRequest?, openWhole: RoundRequest?, new: RoundRequest?, isNew: Bool, passed: Set<UUID>?,
         wasFinished: Bool) {
        let cards = Set((new?.cards ?? []).filter(SessionRound.canBeAsked).map(\.id))
        let round = open.map(Self.count), whole = openWhole.map(Self.count)
        self.init(isNew: isNew, continues: open != nil, card: (round?.done ?? 0) + 1, total: round?.total ?? cards.count,
                  missed: open == nil ? (new?.missed ?? []).intersection(cards) : [],
                  done: whole?.done ?? passed?.intersection(cards).count ?? (wasFinished ? cards.count : 0), doneOf: whole?.total ?? cards.count)
    }

    /// The cards the round itself will have, also when some were deleted or edited since. Practice that comes first is passed
    /// over, so the card number is that of the next new card, the same one as on the stack.
    private static func count(_ request: RoundRequest) -> (done: Int, total: Int) {
        var picker: any CardPicking = CardPicker()  // only answers that must be shown anew are random, and nobody sees those here
        let round = SessionRound(of: request, picker: &picker)
        return (round.queue.prefix(round.position).filter { !$0.isPractice }.count, round.bar.count)
    }
}
