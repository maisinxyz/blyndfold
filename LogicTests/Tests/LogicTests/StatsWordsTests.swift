import Foundation
import Testing
@testable import Logic

/// When a session was, in words (ui-spec 4.12, 4.13).
struct StatsWordsTests {
    private let today = LocalDay(name: "2026-12-22")!  // a Tuesday

    private func calendar(_ zone: String = "UTC") -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }
    /// `time` in UTC.
    private func session(_ day: String, _ time: String) -> SessionRecord {
        session(day, at: ISO8601DateFormatter().date(from: "\(day)T\(time):00Z")!)
    }
    private func session(_ day: String, at start: Date) -> SessionRecord {
        SessionRecord(id: UUID(), set: nil, kind: .picked, start: start, end: start, day: day, activeSeconds: 0, answers: [], finished: true)
    }
    private func words(_ session: SessionRecord, today: LocalDay? = nil, _ zone: String = "UTC") -> String {
        StatsWords.time(of: session, today: today ?? self.today, calendar: calendar(zone))
    }

    @Test func theDayAndTheTime() {
        #expect(words(session("2026-12-22", "08:12")) == "Today, 8:12 AM")
        #expect(words(session("2026-12-21", "08:12")) == "Yesterday, 8:12 AM")
        #expect(words(session("2026-12-20", "20:05")) == "Sun, Dec 20, 8:05 PM")
        #expect(words(session("2026-12-22", "08:12"), today: LocalDay(name: "2026-12-25")!) == "Tue, Dec 22, 8:12 AM")
        #expect(words(session("2026-12-23", "08:12")) == "Wed, Dec 23, 8:12 AM")  // the clock was set back
    }

    @Test func anotherYearIsSaid() {
        #expect(words(session("2025-12-22", "08:12")) == "Mon, Dec 22, 2025, 8:12 AM")
        #expect(words(session("2026-12-31", "23:59"), today: LocalDay(name: "2027-01-01")!) == "Yesterday, 11:59 PM")
        #expect(words(session("2026-12-30", "23:59"), today: LocalDay(name: "2027-01-01")!) == "Wed, Dec 30, 2026, 11:59 PM")
    }

    @Test func midnightAndNoon() {
        #expect(words(session("2026-12-22", "00:00")) == "Today, 12:00 AM")
        #expect(words(session("2026-12-22", "12:00")) == "Today, 12:00 PM")
        #expect(words(session("2026-12-22", "12:59")) == "Today, 12:59 PM")
        #expect(words(session("2026-12-22", "13:00")) == "Today, 1:00 PM")
    }

    /// The saved day never moves (engineering-spec 4.3). The time follows the phone.
    @Test func inAnotherTimeZoneOnlyTheTimeMoves() {
        #expect(words(session("2026-12-22", "03:12"), "America/New_York") == "Today, 10:12 PM")
    }

    @Test func alwaysEnglish() {
        var other = Calendar(identifier: .buddhist)
        other.locale = Locale(identifier: "de_DE")
        other.timeZone = TimeZone(identifier: "UTC")!
        #expect(StatsWords.time(of: session("2025-03-02", "20:12"), today: today, calendar: other) == "Sun, Mar 2, 2025, 8:12 PM")
    }

    @Test func aDamagedDayOrTimeNeverCrashes() {
        #expect(words(session("2026-12-20", at: Date(timeIntervalSince1970: 1e300))) == "Sun, Dec 20")
        #expect(words(session("2026-12-22", at: Date(timeIntervalSince1970: -.infinity))) == "Today")
        #expect(words(session("?", at: Date(timeIntervalSince1970: 0))) == "Thu, Jan 1, 1970, 12:00 AM")
        #expect(words(session("?", at: Date(timeIntervalSince1970: .nan))) == "Earlier")
    }

    @Test func minutesAreRoundedDown() {
        #expect([0, 59.9, 60, 119, -5, .nan].map(StatsWords.minutes) == ["0 min", "0 min", "1 min", "1 min", "0 min", "0 min"])
        #expect(StatsWords.count(1, "day") == "1 day" && StatsWords.count(0, "day") == "0 days" && StatsWords.count(7, "day") == "7 days")
    }
}
