import Foundation

/// What the plain page "Numbers" shows, in words, so it can be tested without a screen. StudyDays and Stats do the counting.
/// shortcut: for the plain page only, module 9 replaces it with the Stats screen.
struct Numbers {
    struct Day {
        var number: Int       // of the month
        var minutes: String   // "14 min", empty without studying
        var spoken: String    // for VoiceOver: "Tuesday, December 22, 14 minutes"
        var isToday: Bool
    }
    struct SetRow {
        var id: UUID
        var name, text: String
    }

    let facts: [(name: String, value: String)]
    let month: String
    let dayLetters: [String]  // from the first day of the phone's week
    let emptyBefore: Int      // empty squares before the 1st
    let days: [Day]
    let topSets: [(period: String, sets: [SetRow])]

    /// `calendar` is the phone's.
    init(sessions: [SessionRecord], sets: [StudySet], now: Date, calendar: Calendar) {
        // English like the rest of the app, and the months LocalDay counts in, whatever calendar the phone uses.
        var names = Calendar(identifier: .gregorian)
        names.locale = Locale(identifier: "en_US")
        let weekdays = names.weekdaySymbols, letters = names.veryShortWeekdaySymbols, first = calendar.firstWeekday - 1

        let today = LocalDay(now, calendar: calendar)
        let studied = StudyDays(sessions: sessions)
        let grid = studied.month(of: today, calendar: calendar)
        let month = names.monthSymbols[(today.parts.month ?? 1) - 1]
        self.month = month
        facts = [("Today", Self.count(studied.minutes(on: today), "minute")),
                 ("Daily streak", Self.count(studied.streak(today: today), "day")),
                 ("Best streak", Self.count(studied.bestStreak, "day")),
                 ("Studied in \(month)", Self.count(grid.daysStudied, "day"))]
        dayLetters = Array(letters[first...] + letters[..<first])
        emptyBefore = grid.emptyBefore
        days = grid.days.map { day, seconds in
            let number = day.parts.day ?? 0, minutes = studied.minutes(on: day)
            let time = seconds > 0 ? ", " + Self.count(minutes, "minute") : day > today ? "" : ", no studying"
            return Day(number: number, minutes: seconds > 0 ? "\(minutes) min" : "",
                       spoken: (day == today ? "Today, " : "") + "\(weekdays[day.weekday]), \(month) \(number)" + time, isToday: day == today)
        }

        let setOfCard = Dictionary(sets.flatMap { set in set.cards.map { ($0.id, set.id) } }, uniquingKeysWith: { first, _ in first })
        let stats = Stats(sessions: sessions, setOfCard: setOfCard, calendar: calendar)
        topSets = StatsPeriod.allCases.map { period in
            (Self.name(of: period), stats.topSets(in: period, today: today).compactMap { row in
                guard let set = sets.first(where: { $0.id == row.set }) else { return nil }  // a deleted set has no name any more
                return SetRow(id: set.id, name: set.name, text: "\(Self.count(row.questions, "question")), \(Int(row.seconds / 60)) min. "
                    + "\(row.right) right, \(row.wrong) wrong, \(row.skipped) skipped")
            })
        }
    }

    private static func count(_ number: Int, _ unit: String) -> String { "\(number) \(unit)\(number == 1 ? "" : "s")" }

    private static func name(of period: StatsPeriod) -> String {
        switch period {
        case .week: "This week"
        case .month: "This month"
        case .year: "This year"
        case .allTime: "All time"
        }
    }
}
