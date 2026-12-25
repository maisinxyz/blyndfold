import Foundation

/// The numbers inside a folder (ui-spec 4.3): of all time, and of the sets that are in it now.
struct FolderStats: Equatable {
    var minutes: Int       // whole, rounded down
    var percentRight: Int  // out of all questions, like the score of a round
    var questions: Int
}

extension FolderStats {
    /// `allSets` tells which set a card of a picked round belongs to, the same way as in Stats.
    init(of inFolder: [StudySet], allSets: [StudySet], sessions: [SessionRecord]) {
        let setOfCard = Dictionary(allSets.flatMap { set in set.cards.map { ($0.id, set.id) } }, uniquingKeysWith: { first, _ in first })
        // For all time it does not matter which day it is or when a week starts.
        let calendar = Calendar(identifier: .gregorian)
        let today = LocalDay(Date(timeIntervalSince1970: 0), calendar: calendar)
        let ids = Set(inFolder.map(\.id))
        let rows = Stats(sessions: sessions, setOfCard: setOfCard, calendar: calendar)
            .topSets(in: .allTime, today: today).filter { ids.contains($0.set) }

        var score = Score([])
        score.right = rows.reduce(0) { $0 + $1.right }
        score.wrong = rows.reduce(0) { $0 + $1.wrong }
        score.skipped = rows.reduce(0) { $0 + $1.skipped }
        self.init(minutes: Int(rows.reduce(0) { $0 + $1.seconds } / 60), percentRight: score.percent, questions: score.total)
    }
}
