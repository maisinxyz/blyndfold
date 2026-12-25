import Foundation
import Testing
@testable import Logic

struct StudyDaysTests {
    private func calendar(_ zone: String, _ kind: Calendar.Identifier = .gregorian, locale: String = "en_US") -> Calendar {
        var calendar = Calendar(identifier: kind)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.locale = Locale(identifier: locale)
        return calendar
    }
    private func date(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private func day(_ name: String) -> LocalDay { LocalDay(name: name)! }
    private func session(_ day: String, minutes: Double, finished: Bool = true, on finishedDay: String? = nil) -> SessionRecord {
        // start and end are far off on purpose: only `day` and `finishedDay` may count.
        SessionRecord(id: UUID(), set: nil, kind: .wholeSet, start: .distantPast, end: .distantFuture, day: day, activeSeconds: minutes * 60, answers: [], finished: finished, finishedDay: finishedDay)
    }
    private func days(_ sessions: [SessionRecord]) -> StudyDays { StudyDays(sessions: sessions) }

    // MARK: The day of a date

    @Test func midnightStartsANewDay() {
        let berlin = calendar("Europe/Berlin")
        #expect(LocalDay(date("2026-12-23T22:59:59Z"), calendar: berlin).name == "2026-12-23")
        #expect(LocalDay(date("2026-12-23T23:00:00Z"), calendar: berlin).name == "2026-12-24")
    }

    @Test func theTimeZoneDecidesTheDay() {
        let moment = date("2026-12-31T12:00:00Z")
        #expect(LocalDay(moment, calendar: calendar("Pacific/Kiritimati")).name == "2027-01-01")
        #expect(LocalDay(moment, calendar: calendar("America/Los_Angeles")).name == "2026-12-31")
    }

    @Test func otherCalendarsAndDigitsGiveTheSameName() {
        for kind in [Calendar.Identifier.buddhist, .hebrew, .islamicUmmAlQura, .japanese] {
            #expect(LocalDay(date("2026-03-05T12:00:00Z"), calendar: calendar("Asia/Riyadh", kind, locale: "ar_SA")).name == "2026-03-05")
        }
    }

    @Test func dayMathsKnowsMonthsAndLeapYears() {
        #expect(day("2026-12-31").adding(1).name == "2027-01-01")
        #expect(day("2028-03-01").adding(-1).name == "2028-02-29")
        #expect(day("2026-03-01").adding(-1).name == "2026-02-28")
        #expect(day("2026-12-24").weekday == 4)  // a Thursday
        #expect(day("2026-12-27").weekday == 0)
        #expect(day("1969-12-28").weekday == 0)
    }

    @Test func brokenNamesAreNoDay() {
        for name in ["", "today", "2026-13-01", "2026-02-30", "2026-2-3", "2026-12", "2026-12-24-1", "-2026-12-24"] {
            #expect(LocalDay(name: name) == nil, "\(name)")
        }
    }

    @Test func summerTimeNeverSkipsOrDoublesADay() {
        // Berlin: 23 hours on March 29, 25 hours on October 25. Santiago has no midnight on September 6.
        for (zone, first) in [("Europe/Berlin", "2026-03-27T23:30:00Z"), ("Europe/Berlin", "2026-10-23T22:30:00Z"), ("America/Santiago", "2026-09-05T03:30:00Z")] {
            let calendar = calendar(zone)
            let hours = (0..<120).map { LocalDay(date(first).addingTimeInterval(Double($0) * 3600), calendar: calendar) }
            for (hour, next) in zip(hours, hours.dropFirst()) { #expect(next == hour || next == hour.adding(1)) }
            let names = Set(hours).sorted().map(\.name)
            let streak = days(names.map { session($0, minutes: 5) }).streak(today: hours.last!)
            #expect(streak == names.count)
        }
    }

    // MARK: Minutes

    @Test func minutesTodayAddUpActiveTimeOnly() {
        let days = days([session("2026-12-24", minutes: 10), session("2026-12-24", minutes: 4.9), session("2026-12-23", minutes: 30)])
        #expect(days.minutes(on: day("2026-12-24")) == 14)
        #expect(days.minutes(on: day("2026-12-22")) == 0)
    }

    @Test func aLongPauseGivesNoTime() {
        // Open for an hour, one minute active.
        var paused = session("2026-12-24", minutes: 1, finished: false)
        paused.start = date("2026-12-24T10:00:00Z")
        paused.end = date("2026-12-24T11:00:00Z")
        let days = days([paused])
        #expect(days.minutes(on: day("2026-12-24")) == 1)
        #expect(days.streak(today: day("2026-12-24")) == 0)
    }

    @Test func aSessionOverMidnightBelongsToTheDayItStarted() {
        let days = days([session("2026-12-23", minutes: 20, on: "2026-12-24")])
        #expect(days.minutes(on: day("2026-12-23")) == 20 && days.minutes(on: day("2026-12-24")) == 0)
    }

    @Test func brokenSessionsDoNoHarm() {
        let days = days([session("nonsense", minutes: 9), session("2026-12-24", minutes: -9), session("2026-12-24", minutes: 6)])
        #expect(days.minutes(on: day("2026-12-24")) == 6 && days.bestStreak == 1)
    }

    @Test func damagedNumbersNeverCrash() {
        let today = day("2026-12-24")
        for seconds in [1e300, .greatestFiniteMagnitude, .infinity, -1e300, .nan] {
            var broken = session(today.name, minutes: 0)
            broken.activeSeconds = seconds
            let days = days([broken, broken, session(today.name, minutes: 6)])
            // More than a day counts as one day.
            #expect(days.minutes(on: today) == (seconds > 0 ? 2 * 1440 + 6 : 6))
            #expect(days.streak(today: today) == 1 && days.month(of: today, calendar: calendar("UTC")).daysStudied == 1)
        }
        for name in ["9223372036854775807-01-01", "99999999999999999999-01-01", "2026-9223372036854775807-01", "999999999-1-1", "999999-1-1", "0000-00-00", "0000-01-01"] {
            _ = days([session(name, minutes: 5)]).bestStreak
        }
    }

    // MARK: Streak

    @Test func onlyAFinishedRoundCounts() {
        let today = day("2026-12-24")
        #expect(days([session(today.name, minutes: 0.5)]).streak(today: today) == 1)
        #expect(days([session(today.name, minutes: 6, finished: false)]).streak(today: today) == 0)
        #expect(days([session(today.name, minutes: 60, finished: false)]).bestStreak == 0)
    }

    @Test func aRoundCountsOnlyForTheDayItIsFinishedOn() {
        let days = days([session("2026-12-23", minutes: 20, on: "2026-12-24")])
        #expect(days.streak(today: day("2026-12-23")) == 0 && days.streak(today: day("2026-12-24")) == 1)
        #expect(self.days([session("2026-12-23", minutes: 20, on: "nonsense")]).bestStreak == 0)
    }

    @Test func theBestStreakCountsTheDaysOfTheEnds() {
        // By the days they started this would be two in a row, then one.
        let days = days([session("2026-12-01", minutes: 1), session("2026-12-02", minutes: 1, on: "2026-12-03"),
                         session("2026-12-04", minutes: 1), session("2026-12-04", minutes: 1, on: "2026-12-05")])
        #expect(days.bestStreak == 3)
    }

    @Test func theStreakEndsTodayOrYesterday() {
        let days = days(["2026-12-21", "2026-12-22", "2026-12-23"].map { session($0, minutes: 5) })
        #expect(days.streak(today: day("2026-12-23")) == 3)
        #expect(days.streak(today: day("2026-12-24")) == 3)
        #expect(days.streak(today: day("2026-12-25")) == 0)
    }

    @Test func aMissedDayEndsTheStreakButNotTheBestOne() {
        let names = ["2026-11-28", "2026-11-29", "2026-11-30", "2026-12-01", "2026-12-20", "2026-12-23", "2026-12-24"]
        let days = days(names.shuffled().map { session($0, minutes: 5) } + [session("2026-12-22", minutes: 40, finished: false)])
        #expect(days.streak(today: day("2026-12-24")) == 2)
        #expect(days.bestStreak == 4)
        #expect(self.days([]).streak(today: day("2026-12-24")) == 0 && self.days([]).bestStreak == 0)
    }

    @Test func aChangedTimeZoneNeverMovesOldDays() {
        // Studied late in the evening in Tokyo, then flew to Los Angeles.
        let tokyo = calendar("Asia/Tokyo"), home = calendar("America/Los_Angeles")
        let studied = ["2026-12-20T14:00:00Z", "2026-12-21T14:00:00Z"].map { session(LocalDay(date($0), calendar: tokyo).name, minutes: 5) }
        let now = LocalDay(date("2026-12-22T05:00:00Z"), calendar: home)
        #expect(now.name == "2026-12-21")
        #expect(days(studied).streak(today: now) == 2)
    }

    @Test func aDayThatIsStillToComeHereDoesNotCountYet() {
        // Studied on the 24th in Tokyo. In Los Angeles it is still the 23rd.
        let days = days(["2026-12-22", "2026-12-24"].map { session($0, minutes: 5) })
        #expect(days.streak(today: day("2026-12-23")) == 1)
        #expect(days.streak(today: day("2026-12-24")) == 1)
    }

    // MARK: Calendar

    @Test func theMonthHoldsEveryDay() {
        let days = days([session("2026-12-01", minutes: 2), session("2026-12-24", minutes: 3), session("2026-12-24", minutes: 4), session("2026-11-30", minutes: 9)])
        let month = days.month(of: day("2026-12-24"), calendar: calendar("UTC"))
        #expect(month.days.count == 31 && month.days.first?.day.name == "2026-12-01" && month.days.last?.day.name == "2026-12-31")
        #expect(month.emptyBefore == 2)  // December 1 is a Tuesday
        #expect(month.days[23].seconds == 420)
        #expect(month.daysStudied == 2)
        #expect(days.month(of: day("2028-02-10"), calendar: calendar("UTC")).days.count == 29)
    }

    /// Vince, 2026-12-24: the week starts on the first day set on the phone.
    @Test func theFirstColumnIsTheFirstDayOfTheWeek() {
        // December 1, 2026 is a Tuesday and November 1 a Sunday. 1 is Sunday, 2 is Monday, 7 is Saturday.
        for (first, december, november) in [(1, 2, 0), (2, 1, 6), (7, 3, 1)] {
            var phone = calendar("UTC")
            phone.firstWeekday = first
            #expect(days([]).month(of: day("2026-12-24"), calendar: phone).emptyBefore == december)
            #expect(days([]).month(of: day("2026-11-24"), calendar: phone).emptyBefore == november)
        }
    }
}
