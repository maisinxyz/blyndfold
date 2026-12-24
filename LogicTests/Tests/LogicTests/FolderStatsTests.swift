import Foundation
import Testing
@testable import Logic

/// The three numbers inside a folder (engineering-spec 3.9, ui-spec 4.3).
struct FolderStatsTests {
    private let biology = testSet("Biology"), history = testSet("History"), physics = testSet("Physics")

    private func session(_ set: UUID?, seconds: Double, day: String = "2026-12-24", _ answers: [(Card, Logic.Result)] = []) -> SessionRecord {
        SessionRecord(id: UUID(), set: set, kind: set == nil ? .picked : .wholeSet, start: .distantPast, end: .distantPast, day: day, activeSeconds: seconds,
                      answers: answers.map { AnswerRecord(card: $0.id, result: $1, seconds: 1, peeled: false, corrected: false, mode: .manual) }, finished: true)
    }
    private func stats(_ inFolder: [StudySet], _ sessions: [SessionRecord]) -> FolderStats {
        FolderStats(of: inFolder, allSets: [biology, history, physics], sessions: sessions)
    }

    @Test func anEmptyFolderAndNoSessionsAreZero() {
        let zero = FolderStats(minutes: 0, percentRight: 0, questions: 0)
        #expect(stats([], [session(biology.id, seconds: 600, [(biology.cards[0], .right)])]) == zero)
        #expect(stats([biology], []) == zero)
    }

    @Test func allTimeOverTheSetsInTheFolder() {
        let sessions = [
            session(biology.id, seconds: 90, day: "2020-01-01", [(biology.cards[0], .right), (biology.cards[1], .wrong)]),
            session(history.id, seconds: 89, [(history.cards[0], .skipped)]),
            session(physics.id, seconds: 6000, [(physics.cards[0], .right)]),  // not in the folder
        ]
        // 179 seconds: added up first, rounded down after. A skipped question counts as asked.
        #expect(stats([biology, history], sessions) == FolderStats(minutes: 2, percentRight: 33, questions: 3))
    }

    @Test func thePercentIsRoundedLikeTheScore() {
        let answers: [(Card, Logic.Result)] = [(biology.cards[0], .right), (biology.cards[1], .right), (biology.cards[2], .wrong)]
        #expect(stats([biology], [session(biology.id, seconds: 1, answers)]) == FolderStats(minutes: 0, percentRight: 67, questions: 3))
    }

    @Test func pickedCardsCountForTheirOwnSetWithTheirShareOfTheTime() {
        let picked = session(nil, seconds: 240, [(biology.cards[0], .right), (physics.cards[0], .wrong)])
        #expect(stats([biology], [picked]) == FolderStats(minutes: 2, percentRight: 100, questions: 1))
    }

    @Test func flippingCountsAsTimeOnly() {
        #expect(stats([biology], [session(biology.id, seconds: 120)]) == FolderStats(minutes: 2, percentRight: 0, questions: 0))
    }

    @Test func damagedSessionsAndDoubleIdsNeverCrash() {
        let sessions = [Double.nan, .infinity, -5].map { session(biology.id, seconds: $0) } + [session(biology.id, seconds: 60, day: "?")]
        #expect(stats([biology, biology], sessions) == FolderStats(minutes: 1440, percentRight: 0, questions: 0))
        let twice = FolderStats(of: [biology], allSets: [biology, biology], sessions: [session(nil, seconds: 60, [(biology.cards[0], .right)])])
        #expect(twice == FolderStats(minutes: 1, percentRight: 100, questions: 1))
    }
}
