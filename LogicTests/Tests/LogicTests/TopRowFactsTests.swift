import Foundation
import Testing
@testable import Logic

struct TopRowFactsTests {
    private let today = LocalDay(name: "2026-12-26")!

    /// A session some days ago.
    private func session(_ daysAgo: Int, minutes: Double = 5, finished: Bool = true) -> SessionRecord {
        SessionRecord(id: UUID(), set: nil, kind: .wholeSet, start: .distantPast, end: .distantPast, day: today.adding(-daysAgo).name,
                      activeSeconds: minutes * 60, answers: [], finished: finished)
    }
    private func facts(_ sessions: [SessionRecord]) -> TopRowFacts { TopRowFacts(StudyDays(sessions: sessions), today: today) }

    @Test func theRowOfThePictures() {
        let facts = facts((0..<6).map { session($0) })
        #expect(facts.studied == [false, true, true, true, true, true, true])
        #expect(facts.streakWords == "6 day streak")
        #expect(facts.spokenDays == "Last 7 days: 6 studied, 1 missed")
    }

    @Test func todayIsTheLastLine() {
        #expect(facts([session(0)]).studied == [false, false, false, false, false, false, true])
        #expect(facts([session(6)]).studied == [true, false, false, false, false, false, false])
        #expect(facts([session(7)]).studied == Array(repeating: false, count: 7))
    }

    @Test func aNewUserHasNoStreak() {
        #expect(facts([]).streakWords == "0 day streak")
        #expect(facts([]).spokenDays == "Last 7 days: 0 studied, 7 missed")
    }

    @Test func aDayWithoutAFinishedRoundIsStudiedButNotInTheStreak() {
        let facts = facts([session(0, finished: false), session(1)])
        #expect(facts.studied.suffix(2) == [true, true])
        #expect(facts.streak == 1)
    }

    @Test func aNewDayMovesTheLines() {
        let days = StudyDays(sessions: [session(0)])
        #expect(TopRowFacts(days, today: today.adding(1)).studied == [false, false, false, false, false, true, false])
        #expect(TopRowFacts(days, today: today.adding(2)).streak == 0)
    }
}
