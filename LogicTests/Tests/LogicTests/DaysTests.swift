import Foundation
import Testing
@testable import Logic

/// Days where they are hard: clock changes in every kind of time zone, a clock set by hand, other calendars, a long history.
/// The rules themselves are tested in StudyDaysTests, StatsTests and NumbersTests.
@MainActor
struct DaysTests {
    /// The date and the calendar of the phone, which a test can move.
    private final class Phone {
        var date: Date, calendar: Calendar
        init(_ date: Date, _ calendar: Calendar) { (self.date, self.calendar) = (date, calendar) }
    }
    private let folder: TestFolder
    private let biology = testSet("Biology", cards: 4)

    init() throws { folder = try TestFolder() }

    private func calendar(_ zone: String, _ kind: Calendar.Identifier = .gregorian, firstWeekday: Int = 1) -> Calendar {
        var calendar = Calendar(identifier: kind)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.firstWeekday = firstWeekday
        return calendar
    }
    private func date(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private func day(_ name: String) -> LocalDay { LocalDay(name: name)! }
    private func session(_ day: LocalDay, minutes: Double, finished: Bool = false) -> SessionRecord {
        SessionRecord(id: UUID(), set: biology.id, kind: .wholeSet, start: .distantPast, end: .distantPast, day: day.name, activeSeconds: minutes * 60,
                      answers: biology.cards.map { AnswerRecord(card: $0.id, result: .right, seconds: 1, peeled: false, mode: .manual) },
                      finished: finished)
    }

    // MARK: Clock changes

    /// The day must be the one on the clock on the wall, which is counted here without a calendar: the time in Greenwich plus the
    /// zone's own difference. A few of these have no midnight, one changes by half an hour, and Apia skipped a whole day.
    @Test(arguments: [("America/Sao_Paulo", "2018-11-04T03:00:00Z"), ("Africa/Cairo", "2026-04-23T22:00:00Z"), ("Africa/Cairo", "2026-10-29T21:00:00Z"),
                      ("Asia/Beirut", "2026-03-28T22:00:00Z"), ("Asia/Beirut", "2026-10-24T21:00:00Z"), ("Europe/Berlin", "2026-03-29T01:00:00Z"),
                      ("Europe/Berlin", "2026-10-25T01:00:00Z"), ("Australia/Lord_Howe", "2026-10-03T15:30:00Z"), ("Pacific/Apia", "2011-12-30T10:00:00Z")])
    func theDayIsTheOneOnTheWall(zone: String, change: String) {
        let calendar = calendar(zone), change = date(change)
        // Or the date is wrong, and nothing is tested.
        #expect(calendar.timeZone.secondsFromGMT(for: change) != calendar.timeZone.secondsFromGMT(for: change - 1))
        for second in stride(from: -100_800.0, through: 100_800, by: 1800).flatMap({ [$0 - 1, $0] }) {
            let moment = change + second
            let onTheWall = moment.timeIntervalSince1970 + Double(calendar.timeZone.secondsFromGMT(for: moment))
            #expect(LocalDay(moment, calendar: calendar) == day("1970-01-01").adding(Int((onTheWall / 86_400).rounded(.down))), "\(moment)")
        }
    }

    // MARK: Sittings

    /// Plays a round of four cards with the real engine and the real saving. `during` runs while it is paused after the second card.
    private func play(from start: String, _ zone: String, during: (Phone) -> Void) throws -> [SessionRecord] {
        let phone = Phone(date(start), calendar(zone)), clock = FakeClock(), log = OutputLog()
        let store = Store(folder: folder.url, starterSets: [biology])
        let keeper = SessionKeeper(store: store, date: { phone.date }, calendar: { phone.calendar })
        let engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: FakePicker(), keeper: keeper)
        engine.hasHeadphones = true
        func wait(_ seconds: Double) {
            phone.date += seconds
            clock.advance(seconds)
        }
        engine.start(try #require(keeper.newRound(of: biology.id)))
        for card in 0..<4 {
            wait(2)
            engine.tapAnswer(0)
            wait(1.5)
            guard card == 1 else { continue }
            engine.pause(.leftApp)
            during(phone)
            clock.advance(36_000)
            engine.resume()
        }
        return Store(folder: folder.url, starterSets: []).sessions
    }

    /// The study time stays with the day of the start, the streak gets the day of the end (engineering-spec 3.9, D-150).
    @Test(arguments: [("Europe/Berlin", "2026-12-23T22:59:59Z", "2026-12-23"), ("Europe/Berlin", "2026-03-28T22:59:59Z", "2026-03-28"),
                      ("Europe/Berlin", "2026-10-24T21:59:59Z", "2026-10-24"), ("America/Sao_Paulo", "2018-11-04T02:59:59Z", "2018-11-03")])
    func aRoundThatStartsOneSecondBeforeMidnight(zone: String, start: String, day: String) throws {
        let sessions = try play(from: start, zone) { $0.date += 36_000 }
        #expect(sessions.map(\.day) == [day] && sessions.map(\.finished) == [true])
        #expect(sessions.map(\.finishedDay) == [self.day(day).adding(1).name])
        // The ten hours of pause are in the end, but never in the study time.
        let session = try #require(sessions.first)
        #expect(session.start == date(start) && session.end > session.start + 36_000)
        #expect(session.activeSeconds > 8 && session.activeSeconds < 14.1)
    }

    /// The clock was set two days back, or the user flew over the date line.
    @Test func aClockThatJumpsNeverChangesTheStudyTime() throws {
        let sessions = try play(from: "2026-12-24T10:00:00Z", "Asia/Tokyo") { phone in
            phone.date -= 2 * 86_400
            phone.calendar = calendar("Pacific/Honolulu")
        }
        let session = try #require(sessions.first)
        #expect(sessions.count == 1 && session.day == "2026-12-24" && session.finished && session.answers.count == 4)
        #expect(session.end == session.start)  // never before it
        #expect(session.finishedDay == "2026-12-22")  // what the phone shows now, so its streak agrees with its date
        #expect(session.activeSeconds > 8 && session.activeSeconds < 14.1)
    }

    // MARK: The phone's calendar

    /// Leap day, New Year and the last day of a short month, in calendars with other years, months and digits.
    @Test(arguments: ["2028-02-29T12:00:00Z", "2027-01-01T00:30:00Z", "2026-02-28T12:00:00Z"])
    func theNumbersAreTheSameInEveryCalendar(now: String) {
        let now = date(now), today = LocalDay(now, calendar: calendar("UTC"))
        let sessions = (0..<40).filter { $0 % 9 != 5 }.map { session(today.adding(-$0), minutes: Double($0 % 7), finished: $0 % 2 == 0) }
        func words(_ kind: Calendar.Identifier) -> String {
            var phone = calendar("UTC", kind, firstWeekday: 7)
            phone.locale = Locale(identifier: "ar_SA")
            let numbers = Numbers(sessions: sessions, sets: [biology], now: now, calendar: phone)
            return "\(numbers.facts) \(numbers.month) \(numbers.dayLetters) \(numbers.emptyBefore) \(numbers.days) \(numbers.topSets)"
        }
        let expected = words(.gregorian)
        for kind in [Calendar.Identifier.buddhist, .japanese, .hebrew, .islamicUmmAlQura, .islamicCivil, .persian] {
            #expect(words(kind) == expected, "\(kind)")
        }
    }

    /// Checked against the calendar of Foundation, for a phone that starts its week on any day.
    @Test(arguments: 1...7)
    func weeksMonthsAndYearsAgreeWithFoundation(firstWeekday: Int) throws {
        let phone = calendar("UTC", firstWeekday: firstWeekday)
        for now in ["2028-02-29T12:00:00Z", "2026-12-31T12:00:00Z", "2027-01-01T12:00:00Z", "2026-11-01T12:00:00Z"].map(date) {
            let today = LocalDay(now, calendar: phone)
            for (period, unit) in [(StatsPeriod.week, Calendar.Component.weekOfYear), (.month, .month), (.year, .year)] {
                let real = try #require(phone.dateInterval(of: unit, for: now))
                for day in [-366, -365, -59, -31, -30, -29, -28] + Array(-7...7) + [28, 29, 30, 31, 364, 365] {
                    let moment = now + Double(day) * 86_400
                    #expect(period.contains(today.adding(day), today: today, calendar: phone) == (moment >= real.start && moment < real.end))
                }
            }
            let first = try #require(phone.dateInterval(of: .month, for: now)).start
            let numbers = Numbers(sessions: [], sets: [], now: now, calendar: phone)
            #expect(numbers.emptyBefore == (phone.component(.weekday, from: first) - firstWeekday + 7) % 7)
            #expect(numbers.days.count == phone.range(of: .day, in: .month, for: now)?.count)
            // The letter above the 1st is the one of its weekday.
            let weekday = try #require(numbers.days.first?.spoken.replacingOccurrences(of: "Today, ", with: ""))
            #expect(numbers.dayLetters[numbers.emptyBefore] == String(weekday.prefix(1)))
        }
    }

    // MARK: A long history

    /// Five sessions a day for almost three years. The limit is only there to catch time that grows with the square of the history.
    @Test func fiveThousandSessionsAreCountedRight() {
        let today = day("2026-12-24"), now = date("2026-12-24T12:00:00Z")
        let sessions = (0..<5000).map { session(today.adding(-$0 / 5), minutes: 2, finished: true) }
        var numbers: Numbers?
        let time = ContinuousClock().measure { numbers = Numbers(sessions: sessions, sets: [biology], now: now, calendar: calendar("UTC")) }
        #expect(numbers?.facts.map(\.value) == ["10 minutes", "1000 days", "1000 days", "24 days"])
        #expect(numbers?.topSets.last?.sets.map(\.text) == ["20000 questions, 10000 min. 20000 right, 0 wrong, 0 skipped"])
        #expect(time < .seconds(20))
    }
}
