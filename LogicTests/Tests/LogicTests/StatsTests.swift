import Foundation
import Testing
@testable import Logic

struct StatsTests {
    private let biology = UUID(), history = UUID()
    private let cell = UUID(), gene = UUID(), rome = UUID(), deleted = UUID()
    private let today = LocalDay(name: "2026-12-24")!  // a Thursday

    private var setOfCard: [UUID: UUID] { [cell: biology, gene: biology, rome: history] }
    private func answer(_ card: UUID, _ result: Logic.Result, peeled: Bool = false) -> AnswerRecord {
        AnswerRecord(card: card, result: result, seconds: 1, peeled: peeled, mode: .manual)
    }
    private func session(_ day: String, set: UUID?, seconds: Double = 60, kind: RoundKind = .wholeSet, start: Double = 0, _ answers: [AnswerRecord]) -> SessionRecord {
        SessionRecord(id: UUID(), set: set, kind: kind, start: Date(timeIntervalSince1970: start), end: .distantFuture, day: day, activeSeconds: seconds, answers: answers, finished: true)
    }
    private func stats(_ sessions: [SessionRecord]) -> Stats { Stats(sessions: sessions, setOfCard: setOfCard, calendar: week(from: 1)) }
    /// 1 is Sunday, 2 is Monday.
    private func week(from first: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = first
        return calendar
    }

    @Test func periodsHoldToday() {
        func periods(_ day: String) -> [StatsPeriod] { StatsPeriod.allCases.filter { $0.contains(LocalDay(name: day)!, today: today, calendar: week(from: 1)) } }
        #expect(periods("2026-12-24") == [.week, .month, .year, .allTime])
        #expect(periods("2026-12-20") == [.week, .month, .year, .allTime])  // the Sunday the week starts on
        #expect(periods("2026-12-19") == [.month, .year, .allTime])
        #expect(periods("2026-12-27") == [.month, .year, .allTime])
        #expect(periods("2026-11-30") == [.year, .allTime])
        #expect(periods("2025-12-24") == [.allTime])
    }

    @Test func aWeekGoesOverNewYear() {
        #expect(StatsPeriod.week.contains(LocalDay(name: "2026-12-31")!, today: LocalDay(name: "2027-01-02")!, calendar: week(from: 1)))
        #expect(!StatsPeriod.year.contains(LocalDay(name: "2026-12-31")!, today: LocalDay(name: "2027-01-02")!, calendar: week(from: 1)))
    }

    /// Vince, 2026-12-24: the week starts on the first day set on the phone.
    @Test func theWeekStartsOnTheFirstDayOfTheCalendar() {
        func days(from first: Int, today: String) -> [String] {
            let today = LocalDay(name: today)!
            return (-7...7).map(today.adding).filter { StatsPeriod.week.contains($0, today: today, calendar: week(from: first)) }.map(\.name)
        }
        // Thursday the 24th, and Sunday the 27th: the first day of one week, or the last day of the other.
        #expect(days(from: 1, today: "2026-12-24").first == "2026-12-20" && days(from: 1, today: "2026-12-24").last == "2026-12-26")
        #expect(days(from: 2, today: "2026-12-24").first == "2026-12-21" && days(from: 2, today: "2026-12-24").last == "2026-12-27")
        #expect(days(from: 1, today: "2026-12-27").first == "2026-12-27" && days(from: 2, today: "2026-12-27").first == "2026-12-21")
        let sunday = session("2026-12-20", set: biology, [answer(cell, .wrong)])
        #expect(Stats(sessions: [sunday], setOfCard: setOfCard, calendar: week(from: 1)).missedCards(in: .week, today: today) == [cell])
        #expect(Stats(sessions: [sunday], setOfCard: setOfCard, calendar: week(from: 2)).missedCards(in: .week, today: today).isEmpty)
    }

    @Test func setsAreRankedByTime() {
        let top = stats([
            session("2026-12-24", set: biology, seconds: 100, [answer(cell, .right), answer(gene, .wrong)]),
            session("2026-12-23", set: history, seconds: 300, [answer(rome, .skipped)]),
            session("2026-12-22", set: biology, seconds: 50, kind: .flipping, []),
            session("2026-12-01", set: biology, seconds: 900, [answer(cell, .right)]),
        ])
        let week = top.topSets(in: .week, today: today)
        #expect(week == [
            SetStats(set: history, seconds: 300, right: 0, wrong: 0, skipped: 1),
            SetStats(set: biology, seconds: 150, right: 1, wrong: 1, skipped: 0),
        ])
        #expect(week.map(\.questions) == [1, 2])
        #expect(top.topSets(in: .month, today: today).first?.seconds == 1050)
        #expect(stats([]).topSets(in: .allTime, today: today).isEmpty)
    }

    @Test func pickedCardsCountForTheirOwnSet() {
        let picked = session("2026-12-24", set: nil, seconds: 80, kind: .picked,
                             [answer(cell, .right), answer(gene, .wrong), answer(rome, .right), answer(deleted, .wrong)])
        #expect(stats([picked]).topSets(in: .week, today: today) == [
            SetStats(set: biology, seconds: 40, right: 1, wrong: 1, skipped: 0),
            SetStats(set: history, seconds: 20, right: 1, wrong: 0, skipped: 0),
        ])
        #expect(stats([session("2026-12-24", set: nil, kind: .picked, [])]).topSets(in: .week, today: today).isEmpty)
    }

    @Test func theLatestFirstTryDecidesWhatIsMissed() {
        let stats = stats([
            session("2026-12-02", set: history, start: 50, [answer(rome, .wrong)]),
            session("2026-12-21", set: biology, start: 100, [answer(cell, .right), answer(gene, .wrong), answer(deleted, .wrong)]),
            session("2026-12-24", set: biology, start: 300, [answer(gene, .right), answer(cell, .skipped)]),
        ])
        #expect(stats.missedCards(in: .week, today: today) == [cell])
        #expect(stats.missedCards(in: .month, today: today) == [rome, cell])
    }

    /// Someone set the clock of the phone back between two sessions. The list is in the order played, so the last one is the newest.
    @Test func aClockSetBackDoesNotBringAMissBack() {
        let stats = stats([
            session("2026-12-24", set: biology, start: 300, [answer(cell, .wrong), answer(gene, .right)]),
            session("2026-12-23", set: biology, start: 100, [answer(cell, .right), answer(gene, .wrong)]),
        ])
        #expect(stats.missedCards(in: .week, today: today) == [gene])
    }

    @Test func aBrokenDayIsLeftOut() {
        #expect(stats([session("?", set: biology, [answer(cell, .wrong)])]).missedCards(in: .allTime, today: today).isEmpty)
    }

    @Test func damagedTimesNeverCrash() {
        let top = stats([.greatestFiniteMagnitude, .infinity, -.infinity, .nan, 60].map { session("2026-12-24", set: biology, seconds: $0, [answer(cell, .right)]) }
            + [session("2026-12-24", set: nil, seconds: 1e300, [answer(rome, .right)])]).topSets(in: .week, today: today)
        #expect(top.map(\.set) == [biology, history] && top.map(\.seconds) == [172_860.0, 86_400.0])
    }

    @Test func filtersOfOneSession() {
        let answers = [answer(cell, .right, peeled: true), answer(gene, .wrong, peeled: true), answer(rome, .skipped)]
        func cards(_ filter: AnswerFilter) -> [UUID] { filter.of(answers).map(\.card) }
        #expect(cards(.all) == [cell, gene, rome])
        #expect(cards(.wrong) == [gene])
        #expect(cards(.skipped) == [rome])
        #expect(cards(.lookedAt) == [cell, gene])
    }
}
