import Foundation

/// One day on the calendar, without a time or a time zone. Sessions save its name, such as "2026-12-23".
/// Counting happens on these days, so another time zone never moves an old one, and summer time does not matter.
struct LocalDay: Hashable, Comparable {
    private var number: Int  // days since January 1, 1970

    /// The day it is at this moment, where the calendar's time zone is. Always with the years and digits of "2026-12-23".
    init(_ date: Date, calendar: Calendar) {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = calendar.timeZone
        self.init(parts: local.dateComponents([.year, .month, .day], from: date))
    }

    /// nil if this is not the name of a real day.
    init?(name: String) {
        guard name.utf8.count == 10 else { return nil }  // a damaged year can be too big to count with
        let numbers = name.split(separator: "-").compactMap { Int($0) }
        guard numbers.count == 3 else { return nil }
        self.init(parts: DateComponents(year: numbers[0], month: numbers[1], day: numbers[2]))
        guard self.name == name else { return nil }  // February 30 became March 2
    }

    private init(parts: DateComponents) {
        let midnight = Self.calendar.date(from: DateComponents(year: parts.year, month: parts.month, day: parts.day)) ?? .distantPast
        number = Int((midnight.timeIntervalSince1970 / Self.secondsPerDay).rounded(.down))
    }

    var name: String { String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0) }
    var parts: DateComponents {
        Self.calendar.dateComponents([.year, .month, .day], from: Date(timeIntervalSince1970: Double(number) * Self.secondsPerDay))
    }
    /// 0 is Sunday. January 1, 1970 was a Thursday, 4.
    var weekday: Int { ((number + 4) % 7 + 7) % 7 }
    /// 0 is the first day of the week of this calendar, which counts Sunday as 1.
    func placeInWeek(_ calendar: Calendar) -> Int { (weekday - (calendar.firstWeekday - 1) + 7) % 7 }

    func adding(_ days: Int) -> LocalDay {
        var day = self
        day.number += days
        return day
    }
    static func < (a: LocalDay, b: LocalDay) -> Bool { a.number < b.number }

    // In Greenwich time every day has the same length.
    private static let secondsPerDay = 86_400.0
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        return calendar
    }()
}

struct StudyDaysSettings {
    var secondsForStreak = 300.0  // a day counts after five active minutes (D-150)
    var longestSession = 86_400.0  // one day. More than that is a damaged number
}

extension Double {
    /// Study time from a file, made safe to add up and to show: a damaged number would crash the app (engineering-spec 4.3).
    var asStudySeconds: Double { self > 0 ? min(self, StudyDaysSettings().longestSession) : 0 }
}

/// Study time and streak, from the saved sessions (engineering-spec 3.9).
struct StudyDays {
    private var seconds: [LocalDay: Double] = [:]
    private var counted: Set<LocalDay> = []  // the days that count for the streak

    init(sessions: [SessionRecord], settings: StudyDaysSettings = StudyDaysSettings()) {
        for session in sessions {
            guard let day = LocalDay(name: session.day) else { continue }  // a broken file must not crash the app
            seconds[day, default: 0] += session.activeSeconds.asStudySeconds
            if session.finished { counted.insert(day) }
        }
        counted.formUnion(seconds.filter { $0.value >= settings.secondsForStreak }.keys)
    }

    func seconds(on day: LocalDay) -> Double { seconds[day] ?? 0 }
    /// Whole minutes, rounded down.
    func minutes(on day: LocalDay) -> Int { Int(seconds(on: day) / 60) }

    /// Days in a row up to today, or up to yesterday if today does not count yet.
    func streak(today: LocalDay) -> Int {
        streak(endingOn: counted.contains(today) ? today : today.adding(-1))
    }
    var bestStreak: Int {
        // Only the last day of each streak.
        counted.filter { !counted.contains($0.adding(1)) }.map(streak(endingOn:)).max() ?? 0
    }
    private func streak(endingOn last: LocalDay) -> Int {
        var length = 0
        while counted.contains(last.adding(-length)) { length += 1 }
        return length
    }

    /// The calendar in Stats.
    struct Month {
        var emptyBefore: Int  // empty squares before the 1st. The first column is the first day of the phone's week
        var days: [(day: LocalDay, seconds: Double)]
        var daysStudied: Int { days.filter { $0.seconds > 0 }.count }
    }
    func month(of day: LocalDay, calendar: Calendar) -> Month {
        let first = day.adding(1 - (day.parts.day ?? 1))
        let days = (0..<31).map(first.adding).filter { $0.parts.month == day.parts.month }
        return Month(emptyBefore: first.placeInWeek(calendar), days: days.map { ($0, seconds(on: $0)) })
    }
}
