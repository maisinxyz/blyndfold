import Foundation

/// Words that Stats and One session share (ui-spec 4.12, 4.13). Always English, like the rest of the app.
enum StatsWords {
    /// Gregorian, because LocalDay counts in those months, whatever calendar the phone uses.
    static let names: Calendar = {
        var names = Calendar(identifier: .gregorian)
        names.locale = Locale(identifier: "en_US")
        return names
    }()

    static func count(_ number: Int, _ unit: String) -> String { "\(number) \(unit)\(number == 1 ? "" : "s")" }

    /// Whole minutes, rounded down. Under one is "0 min".
    static func minutes(_ seconds: Double) -> String { "\(Int(seconds.asStudySeconds / 60)) min" }

    /// "Tue, Dec 22"
    static func day(_ day: LocalDay) -> String {
        "\(names.shortWeekdaySymbols[day.weekday]), \(names.shortMonthSymbols[(day.parts.month ?? 1) - 1]) \(day.parts.day ?? 0)"
    }

    /// "Today, 8:12 AM", "Yesterday, 8:12 AM", "Tue, Dec 22, 8:12 AM" or "Tue, Dec 22, 2025, 8:12 AM".
    /// The day is the saved one, so it never moves. The time is that of the phone's time zone.
    static func time(of session: SessionRecord, today: LocalDay, calendar: Calendar, settings: StatsSettings = StatsSettings()) -> String {
        // A damaged time is left out: a date too far away can crash the calendar.
        let start = abs(session.start.timeIntervalSince1970) < settings.furthestStart ? session.start : nil
        guard let day = LocalDay(name: session.day) ?? start.map({ LocalDay($0, calendar: calendar) }) else { return "Earlier" }
        let dayWords = switch day {
        case today: "Today"
        case today.adding(-1): "Yesterday"
        default: Self.day(day) + (day.parts.year == today.parts.year ? "" : ", \(day.parts.year ?? 0)")
        }
        return dayWords + (start.map { ", " + clock($0, in: calendar.timeZone) } ?? "")
    }

    /// By hand, because the system's own words follow the phone and can put a special space before AM.
    private static func clock(_ time: Date, in zone: TimeZone) -> String {
        var local = names
        local.timeZone = zone
        let parts = local.dateComponents([.hour, .minute], from: time), hour = parts.hour ?? 0
        return String(format: "%d:%02d ", hour % 12 == 0 ? 12 : hour % 12, parts.minute ?? 0) + (hour < 12 ? "AM" : "PM")
    }
}

extension StatsPeriod {
    /// In the period switch.
    var name: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .year: "Year"
        case .allTime: "All time"
        }
    }
}
