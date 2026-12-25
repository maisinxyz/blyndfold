import Foundation
import Testing
@testable import Logic

/// The Stats screen (ui-spec 4.12). The counting itself is tested in StudyDaysTests and StatsTests.
struct StatsPageTests {
    private let now = ISO8601DateFormatter().date(from: "2026-12-22T09:41:00Z")!  // a Tuesday

    private func calendar(from firstWeekday: Int = 1) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = firstWeekday
        return calendar
    }
    private func session(_ day: String, at time: String = "08:00", minutes: Double = 1, set: UUID? = nil, kind: RoundKind = .wholeSet,
                         answers: [AnswerRecord] = [], finished: Bool = true) -> SessionRecord {
        let start = ISO8601DateFormatter().date(from: "\(day)T\(time):00Z") ?? now
        return SessionRecord(id: UUID(), set: set, kind: kind, start: start, end: start, day: day, activeSeconds: minutes * 60, answers: answers, finished: finished)
    }
    private func answers(_ cards: some Sequence<Card>, _ result: Logic.Result) -> [AnswerRecord] {
        cards.map { AnswerRecord(card: $0.id, result: result, seconds: 1, peeled: false, mode: .manual) }
    }
    private func page(_ sessions: [SessionRecord], _ sets: [StudySet] = [], from firstWeekday: Int = 1, on day: String? = nil) -> StatsPage {
        StatsPage(sessions: sessions, sets: sets, now: day.map { ISO8601DateFormatter().date(from: "\($0)T09:41:00Z")! } ?? now,
                  calendar: calendar(from: firstWeekday))
    }

    // MARK: Picture 18

    /// ui-spec 8.3. The bars of the picture are not in here: with 14 minutes today and 74 in the week, Monday must be far longer.
    @Test func theSampleContent() throws {
        let names = ["Biology", "Chemistry", "Physics", "History", "Geography"]
        let sets = names.map { testSet($0, cards: 50) }, id = Dictionary(uniqueKeysWithValues: sets.map { ($0.name, $0) })
        var used: [String: Int] = [:]
        func play(_ day: String, _ time: String, _ name: String, _ minutes: Double, right: Int, wrong: Int) throws -> SessionRecord {
            let set = try #require(id[name]), cards = set.cards.dropFirst(used[name, default: 0])
            used[name, default: 0] += right + wrong
            return session(day, at: time, minutes: minutes, set: set.id, answers: answers(cards.prefix(right), .right) + answers(cards.dropFirst(right).prefix(wrong), .wrong))
        }
        // The days before the week only have their colour. 3, 11 and 16 have none.
        let shades: [(Double, [Int])] = [(1, [1, 5, 6, 12, 13, 19]), (9, [2, 4, 9, 10, 15, 17]), (13, [7, 8, 14, 18])]
        let before = shades.flatMap { minutes, days in days.map { ($0, minutes) } }.sorted { $0.0 < $1.0 }
            .map { session(String(format: "2026-12-%02d", $0), minutes: $1, set: sets[0].id, kind: .flipping) }
        let week = [
            try play("2026-12-20", "09:00", "Geography", 7, right: 9, wrong: 3), try play("2026-12-20", "09:10", "History", 5, right: 7, wrong: 2),
            try play("2026-12-21", "09:00", "History", 5, right: 7, wrong: 3), try play("2026-12-21", "09:10", "Biology", 20, right: 34, wrong: 6),
            try play("2026-12-21", "09:30", "Chemistry", 13, right: 23, wrong: 4), try play("2026-12-21", "09:50", "Physics", 10, right: 15, wrong: 4),
            try play("2026-12-22", "08:00", "Physics", 4, right: 6, wrong: 2), try play("2026-12-22", "08:05", "Chemistry", 6, right: 10, wrong: 1),
            try play("2026-12-22", "08:12", "Biology", 4, right: 5, wrong: 1),
        ]
        let page = page(before + week, sets)

        #expect(!page.isEmpty && page.minutesToday == 14 && page.streak == 6 && page.bestStreak == "7 days")
        #expect(page.lastDays.map(\.letter).joined() == "WTFSSMT")
        #expect(page.lastDays.map(\.isMissed) == [true] + Array(repeating: false, count: 6) && page.lastDays.map(\.isToday).firstIndex(of: true) == 6)

        #expect(page.month == "December" && page.daysStudied == "19 days studied")
        #expect(page.dayLetters.joined() == "SMTWTFS" && page.emptyBefore == 2)
        #expect(page.days.map(\.shade) == [1, 2, 0, 2, 1, 1, 3, 3, 2, 2, 0, 1, 1, 3, 2, 0, 2, 3, 1, 2, 3, 3] + Array(repeating: 0, count: 9))
        let chosen = try #require(page.day(chosen: nil))
        #expect(chosen.words == "Tue, Dec 22" && chosen.time == "14 min")

        #expect(StatsPeriod.allCases.map(\.name) == ["Week", "Month", "Year", "All time"])
        let part = page.part(for: .week)
        #expect(part.sets.map { "\($0.name): \($0.questions), \($0.minutes). \($0.right), \($0.wrong)" } == [
            "Biology: 46 questions, 24 min. 39 right, 7 wrong", "Chemistry: 38 questions, 19 min. 33 right, 5 wrong",
            "Physics: 27 questions, 14 min. 21 right, 6 wrong", "History: 19 questions, 10 min. 14 right, 5 wrong",
            "Geography: 12 questions, 7 min. 9 right, 3 wrong",
        ])
        #expect(part.sets[0].rightShare == 39.0 / 46 && part.sets[0].wrongShare == 7.0 / 46 && part.sets[0].cover == "waves")
        #expect(part.study?.words == "Study the 26 I missed" && part.study?.cards.count == 26)
        #expect(page.lastSessions.map { "\($0.name), \($0.time), \($0.result), \($0.minutes)" } == [
            "Biology, Today, 8:12 AM, 5 of 6, 4 min", "Chemistry, Today, 8:05 AM, 10 of 11, 6 min", "Physics, Today, 8:00 AM, 6 of 8, 4 min",
        ])
        #expect(page.allSessions.count == before.count + week.count && page.allSessions.last?.time == "Tue, Dec 1, 8:00 AM")
    }

    // MARK: Nothing here yet

    @Test func nothingUntilARoundWasFinished() {
        #expect(page([]).isEmpty)
        #expect(page([session("2026-12-22", minutes: 14, finished: false)]).isEmpty)
        for kind in [RoundKind.wholeSet, .missedOnly, .picked, .flipping] { #expect(!page([session("2026-12-01", kind: kind)]).isEmpty) }
        let empty = page([])
        #expect(empty.lastDays.allSatisfy { $0.share == 0 && $0.isMissed } && empty.streak == 0 && empty.bestStreak == "0 days")
        #expect(empty.lastSessions.isEmpty && empty.part(for: .allTime).sets.isEmpty && empty.part(for: .allTime).study == nil)
    }

    // MARK: Days

    @Test func theBarsAreShareOfTheLongest() {
        let page = page([session("2026-12-15", minutes: 99), session("2026-12-16", minutes: 5), session("2026-12-22", minutes: 10), session("2026-12-23", minutes: 99)])
        #expect(page.lastDays.map(\.share) == [0.5, 0, 0, 0, 0, 0, 1])
        #expect(page.lastDays.map(\.isMissed) == [false, true, true, true, true, true, false])
    }

    @Test(arguments: [(0.0, 0, "No studying"), (0.5, 0, "0 min"), (1, 1, "1 min"), (8.9, 1, "8 min"), (9, 2, "9 min"), (12.9, 2, "12 min"), (13, 3, "13 min"), (500, 3, "500 min")])
    func aDayOfTheCalendar(minutes: Double, shade: Int, words: String) throws {
        let day = try #require(page([session("2026-12-21", minutes: minutes)]).days.first { $0.number == 21 })
        #expect(day.shade == shade && day.time == words && day.words == "Mon, Dec 21" && !day.isToday)
    }

    @Test func onlyDaysUpToTodayCanBeChosen() throws {
        let page = page([session("2026-12-21", minutes: 3)])
        #expect(page.days.map(\.canBeChosen) == (1...31).map { $0 <= 22 } && page.days.filter(\.isToday).map(\.number) == [22])
        #expect(page.day(chosen: page.days[20].id)?.time == "3 min")
        #expect(page.day(chosen: page.days[22].id)?.number == 22)
        // The page was opened yesterday, in another month.
        #expect(page.day(chosen: LocalDay(name: "2026-11-30"))?.number == 22)
    }

    /// December 2026 starts on a Tuesday, February 2027 on a Monday.
    @Test(arguments: [(1, "2026-12-22", "SMTWTFS", 2, 31), (2, "2026-12-22", "MTWTFSS", 1, 31), (2, "2027-02-10", "MTWTFSS", 0, 28), (1, "2027-02-10", "SMTWTFS", 1, 28)])
    func theMonth(first: Int, today: String, letters: String, empty: Int, days: Int) {
        let page = page([], from: first, on: today)
        #expect(page.dayLetters.joined() == letters && page.emptyBefore == empty && page.days.count == days)
        #expect(page.days.last?.number == days && page.daysStudied == "0 days studied")
    }

    @Test func overNewYear() {
        let set = testSet("Biology")
        let page = page([session("2026-12-31", minutes: 10, set: set.id), session("2027-01-01", minutes: 5, set: set.id)], [set], on: "2027-01-01")
        #expect(page.month == "January" && page.daysStudied == "1 day studied" && page.streak == 2 && page.bestStreak == "2 days")
        #expect(page.lastDays.map(\.letter).joined() == "SSMTWTF" && page.lastDays.map(\.share) == [0, 0, 0, 0, 0, 1, 0.5])
        #expect(StatsPeriod.allCases.map { page.part(for: $0).sets.first?.minutes } == ["15 min", "5 min", "5 min", "15 min"])
        #expect(page.lastSessions.map(\.time) == ["Today, 8:00 AM", "Yesterday, 8:00 AM"])
    }

    @Test func theWeekOfTheTopSetsStartsAsOnThePhone() {
        let set = testSet("Biology"), sunday = session("2026-12-20", set: set.id)
        #expect(page([sunday], [set], from: 1).part(for: .week).sets.count == 1 && page([sunday], [set], from: 2).part(for: .week).sets.isEmpty)
    }

    // MARK: Sets, sessions and the button

    @Test func skippedCardsAreQuestionsButInNoBar() throws {
        let set = testSet("Biology", cards: 4)
        let row = try #require(page([session("2026-12-22", minutes: 0.5, set: set.id, answers: answers(set.cards.prefix(1), .right) + answers(set.cards.dropFirst(), .skipped))],
                                    [set]).part(for: .week).sets.first)
        #expect(row.questions == "4 questions" && row.minutes == "0 min" && row.right == "1 right" && row.wrong == "0 wrong")
        #expect(row.rightShare == 1 && row.wrongShare == 0)
        let flipped = try #require(page([session("2026-12-22", set: set.id, kind: .flipping)], [set]).part(for: .week).sets.first)
        #expect(flipped.questions == "0 questions" && flipped.rightShare == 0 && flipped.wrongShare == 0)
    }

    @Test func deletedSetsAndCards() {
        var set = testSet("Biology", cards: 3)
        let sessions = [session("2026-12-22", set: set.id, answers: answers(set.cards, .wrong)), session("2026-12-22", set: UUID(), answers: answers(testSet("Gone").cards, .wrong)),
                        session("2026-12-22", kind: .picked, answers: answers(set.cards, .wrong))]
        (set.cards[0].kind, set.cards[0].wrong) = (.multipleChoice, [])  // cannot be asked
        set.cards.remove(at: 1)
        let page = page(sessions, [set])
        #expect(page.part(for: .week).sets.map(\.name) == ["Biology"])
        #expect(page.part(for: .week).study == CardsButton(words: "Study the one I missed", cards: [set.cards[1].id]))
        #expect(page.lastSessions.map(\.name) == ["Missed cards", "Deleted set", "Biology"] && page.lastSessions.map(\.cover) == [nil, nil, "waves"])
        #expect(self.page(sessions).part(for: .week).study == nil && self.page(sessions).lastSessions.count == 3)
    }

    /// In the order played, also when someone set the clock back.
    @Test func theLastSessions() {
        let set = testSet("Biology")
        let page = page([session("2026-12-22", at: "11:00", set: set.id, kind: .flipping), session("2026-12-22", at: "10:00", set: set.id), session("2026-12-22", at: "09:00", set: set.id, answers: answers(set.cards, .right)),
                         session("2026-12-21", set: set.id, kind: .flipping, finished: false)], [set])
        #expect(page.allSessions.map(\.result) == ["Flipped", "3 of 3", "Practice", "Flipped"])
        #expect(page.lastSessions.map(\.id) == page.allSessions.prefix(3).map(\.id) && page.lastSessions.map(\.time).first == "Yesterday, 8:00 AM")
    }

    @Test func damagedFilesNeverCrash() {
        let set = testSet("Biology"), twice = session("2026-12-22", minutes: .infinity, set: set.id, answers: answers(set.cards + set.cards, .wrong))
        let page = page([twice, twice, session("2026-13-99", minutes: -1e300, set: set.id), session("9999-99-99", minutes: .nan)], [set, set])
        #expect(page.minutesToday == 2880 && page.lastSessions.count == 3 && page.allSessions.count == 4)
        #expect(page.part(for: .week).study?.words == "Study the 3 I missed")
    }
}
