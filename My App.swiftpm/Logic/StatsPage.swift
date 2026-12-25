import Foundation

/// The numbers of Stats ([P] where ui-spec 4.12 says Proposed).
struct StatsSettings {
    var shades = [1, 9, 13]    // from this many minutes on, a day gets the next colour of the calendar
    var barDays = 7            // in the card of today
    var lastSessions = 3       // before See all
    var furthestStart = 1e11   // seconds from 1970, about 3000 years. A start further away is a damaged number
}

/// What the Stats screen shows, in words and shares (ui-spec 4.12). StudyDays and Stats do the counting.
/// Make a new one when the screen opens, the sessions or sets change, or the day does.
struct StatsPage {
    /// One bar in the card of today.
    struct Bar {
        let letter: String
        let share: Double   // of the longest day
        let isToday: Bool
        let isMissed: Bool  // no study time
    }
    struct Day: Identifiable {
        let id: LocalDay
        let number: Int     // of the month
        let shade: Int      // 0 none, up to 3
        let isToday: Bool
        let canBeChosen: Bool  // not a day to come
        let words: String   // "Tue, Dec 22"
        let time: String    // "14 min" or "No studying"
    }
    /// One of the top sets.
    struct SetRow: Identifiable {
        let id: UUID
        let name, cover: String
        let questions, minutes: String    // "46 questions" and "24 min"
        let right, wrong: String          // "39 right" and "7 wrong"
        let rightShare, wrongShare: Double  // of the bar, without the skipped cards. Both 0 when there is neither
    }
    /// What the period switch changes.
    struct Part {
        let sets: [SetRow]
        let study: CardsButton?  // "Study the 26 I missed"
    }
    struct SessionRow: Identifiable {
        let id: UUID
        let name: String
        let cover: String?
        let time, result, minutes: String  // "Today, 8:12 AM", "5 of 6" and "4 min"
    }

    let isEmpty: Bool  // "Nothing here yet", until any round was finished
    let minutesToday, streak: Int
    let bestStreak: String     // "7 days"
    let lastDays: [Bar]        // today is the last one
    let month, daysStudied: String  // "December" and "19 days studied"
    let dayLetters: [String]   // from the first day of the phone's week
    let emptyBefore: Int       // empty squares before the 1st
    let days: [Day]

    private let sessions: [SessionRecord], lookup: SetLookup, stats: Stats
    private let today: LocalDay, calendar: Calendar, settings: StatsSettings

    /// `calendar` is the phone's.
    init(sessions: [SessionRecord], sets: [StudySet], now: Date, calendar: Calendar, settings: StatsSettings = StatsSettings()) {
        let today = LocalDay(now, calendar: calendar), studied = StudyDays(sessions: sessions), lookup = SetLookup(sets)
        (self.sessions, self.lookup, self.today, self.calendar, self.settings) = (sessions, lookup, today, calendar, settings)
        stats = Stats(sessions: sessions, setOfCard: lookup.setOfCard, calendar: calendar)

        isEmpty = !sessions.contains(where: \.finished)
        minutesToday = studied.minutes(on: today)
        streak = studied.streak(today: today)
        bestStreak = StatsWords.count(studied.bestStreak, "day")

        let letters = StatsWords.names.veryShortWeekdaySymbols, first = calendar.firstWeekday - 1
        let last = (0..<settings.barDays).reversed().map { today.adding(-$0) }, longest = last.map(studied.seconds(on:)).max() ?? 0
        lastDays = last.map { day in
            let seconds = studied.seconds(on: day)
            return Bar(letter: letters[day.weekday], share: longest > 0 ? seconds / longest : 0, isToday: day == today, isMissed: seconds == 0)
        }

        let grid = studied.month(of: today, calendar: calendar)
        month = StatsWords.names.monthSymbols[(today.parts.month ?? 1) - 1]
        daysStudied = StatsWords.count(grid.daysStudied, "day") + " studied"
        dayLetters = Array(letters[first...] + letters[..<first])
        emptyBefore = grid.emptyBefore
        days = grid.days.map { day, seconds in
            let minutes = studied.minutes(on: day)
            return Day(id: day, number: day.parts.day ?? 0, shade: settings.shades.filter { $0 <= minutes }.count, isToday: day == today,
                       canBeChosen: day <= today, words: StatsWords.day(day), time: seconds > 0 ? "\(minutes) min" : "No studying")
        }
    }

    /// The day whose minutes show under the calendar: the one the user tapped, else today. Also when the tapped one is not in this
    /// month any more, because the month changed while the app was open.
    func day(chosen: LocalDay?) -> Day? {
        days.first { $0.id == chosen && $0.canBeChosen } ?? days.first(where: \.isToday)
    }

    func part(for period: StatsPeriod) -> Part {
        let sets = stats.topSets(in: period, today: today).compactMap { row -> SetRow? in
            guard let set = lookup.set(row.set) else { return nil }  // a deleted set has no name any more
            let answered = Double(max(1, row.right + row.wrong))
            return SetRow(id: set.id, name: set.name, cover: set.cover, questions: StatsWords.count(row.questions, "question"),
                          minutes: "\(Int(row.seconds / 60)) min", right: "\(row.right) right", wrong: "\(row.wrong) wrong",
                          rightShare: Double(row.right) / answered, wrongShare: Double(row.wrong) / answered)
        }
        let study = lookup.button(for: stats.missedCards(in: period, today: today)) { $0 == 1 ? "Study the one I missed" : "Study the \($0) I missed" }
        return Part(sets: sets, study: study)
    }

    var lastSessions: [SessionRow] { sessions.suffix(settings.lastSessions).reversed().map(row) }
    /// Newest first: the order they were played in, not their times. Those can be wrong, when someone set the clock back.
    var allSessions: [SessionRow] { sessions.reversed().map(row) }

    private func row(_ session: SessionRecord) -> SessionRow {
        SessionRow(id: session.id, name: lookup.name(of: session.set), cover: lookup.cover(of: session.set),
                   time: StatsWords.time(of: session, today: today, calendar: calendar, settings: settings),
                   result: session.kind.result(Score(session.answers)), minutes: StatsWords.minutes(session.activeSeconds))
    }
}

extension RoundKind {
    /// "5 of 6". Flipping has no right or wrong, and a sitting can end before any first try.
    func result(_ score: Score) -> String {
        if self == .flipping { return "Flipped" }
        return score.total == 0 ? "Practice" : "\(score.right) of \(score.total)"
    }
}
