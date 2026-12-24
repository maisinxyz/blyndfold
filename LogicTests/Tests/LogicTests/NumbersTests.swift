import Foundation
import Testing
@testable import Logic

/// The words of the plain page with the numbers. The numbers themselves are tested in StudyDaysTests and StatsTests.
struct NumbersTests {
    private let biology = StudySet(id: UUID(), name: "Biology", cover: "", cards: [], isStarter: true, made: .distantPast)

    private func calendar(from firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = firstWeekday
        return calendar
    }
    private func session(_ day: String, minutes: Double, _ results: [Logic.Result] = [], set: UUID? = nil) -> SessionRecord {
        SessionRecord(id: UUID(), set: set ?? biology.id, kind: .wholeSet, start: .distantPast, end: .distantPast, day: day, activeSeconds: minutes * 60,
                      answers: results.map { AnswerRecord(card: UUID(), result: $0, seconds: 1, peeled: false, corrected: false, mode: .manual) },
                      finished: true)
    }
    private func numbers(_ sessions: [SessionRecord], from firstWeekday: Int = 1) -> Numbers {
        // Thursday, December 24, 2026
        Numbers(sessions: sessions, sets: [biology], now: Date(timeIntervalSince1970: 1_798_113_600), calendar: calendar(from: firstWeekday))
    }

    @Test func theFacts() {
        let numbers = numbers([session("2026-12-24", minutes: 14.9), session("2026-12-20", minutes: 1), session("2026-12-19", minutes: 1)])
        #expect(numbers.facts.map { "\($0.name): \($0.value)" }
            == ["Today: 14 minutes", "Daily streak: 1 day", "Best streak: 2 days", "Studied in December: 3 days"])
    }

    /// December 1, 2026 is a Tuesday.
    @Test(arguments: [(1, "SMTWTFS", 2), (2, "MTWTFSS", 1)])
    func theGridStartsOnThePhonesFirstDay(first: Int, letters: String, empty: Int) {
        let numbers = numbers([], from: first)
        #expect(numbers.dayLetters.joined() == letters && numbers.emptyBefore == empty && numbers.days.count == 31)
    }

    @Test func aDayIsReadAsDayAndMinutes() {
        let days = numbers([session("2026-12-22", minutes: 1), session("2026-12-24", minutes: 14)]).days
        #expect(days[20].spoken == "Monday, December 21, no studying" && days[20].minutes == "")
        #expect(days[21].spoken == "Tuesday, December 22, 1 minute" && days[21].minutes == "1 min")
        #expect(days[23].spoken == "Today, Thursday, December 24, 14 minutes" && days[23].isToday)
        #expect(days[24].spoken == "Friday, December 25" && !days[24].isToday)  // still to come
    }

    @Test func topSetsForEachPeriod() {
        let numbers = numbers([session("2026-12-24", minutes: 24, [.right, .right, .wrong]), session("2026-11-30", minutes: 1, [.skipped]),
                               session("2026-12-24", minutes: 5, set: UUID())])  // a set that is gone has no name to show
        #expect(numbers.topSets.map(\.period) == ["This week", "This month", "This year", "All time"])
        #expect(numbers.topSets[0].sets.map(\.name) == ["Biology"])
        #expect(numbers.topSets[0].sets[0].text == "3 questions, 24 min. 2 right, 1 wrong, 0 skipped")
        #expect(numbers.topSets[2].sets[0].text == "4 questions, 25 min. 2 right, 1 wrong, 1 skipped")
        #expect(self.numbers([]).topSets.allSatisfy { $0.sets.isEmpty })
    }
}
