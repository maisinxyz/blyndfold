import Foundation
import Testing
@testable import Logic

/// Words that no test held, found by the check of modules 5 and 7 (work/reports/26-words.md).
@MainActor
struct SessionGapWordsTests {
    /// Ui-spec 4.26.
    @Test func oneMissedCard() {
        let cards = Bench.cards(.trueFalse, .trueFalse), bench = Bench()
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        #expect(bench.state.page?.title == "You missed 1 last time")
        #expect(bench.state.page?.buttons.map(\.title) == ["Only the 1 I missed", "The whole set", "Back"])
    }

    /// Ui-spec 4.6, the check after an unclear movement.
    @Test func theCheckSaysHowToAnswer() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .confirming)
        #expect(bench.state.page?.text == ["That one was hard to read. Nod for yes, shake for no."])
    }

    /// The screen shows these beside an answer, because colour never says it alone (D-51).
    @Test func theFourMarks() {
        #expect([AnswerMark.reading, .current, .right, .wrong].map(\.rawValue) == ["Reading", "Current", "Right", "Wrong"])
    }

    /// Engineering-spec 4.3: the user is told about a file, never a crash.
    @Test func aFileThatCannotBeOpened() throws {
        let folder = try TestFolder()
        try folder.block("sets.json")
        #expect(Store(folder: folder.url, starterSets: []).problems.map(\.text)
            == ["Your sets could not be opened. Changes to them are not saved now. Close the app and open it again.",
                "Your places and missed cards could not be opened. Changes to them are not saved now. Close the app and open it again."])
    }

    /// Engineering-spec 3.9: the week starts on the first day set on the phone, in some countries Saturday.
    @Test func aWeekThatStartsOnSaturday() throws {
        var phone = Calendar(identifier: .gregorian)
        phone.timeZone = try #require(TimeZone(identifier: "UTC"))
        phone.firstWeekday = 7
        // Thursday the 24th, and Saturday the 26th, the first day of the next week.
        for (name, first, last) in [("2026-12-24", "2026-12-19", "2026-12-25"), ("2026-12-26", "2026-12-26", "2027-01-01")] {
            let today = try #require(LocalDay(name: name))
            let week = (-7...7).map(today.adding).filter { StatsPeriod.week.contains($0, today: today, calendar: phone) }
            #expect(week.count == 7 && week.first?.name == first && week.last?.name == last)
        }
        let numbers = Numbers(sessions: [], sets: [], now: Date(timeIntervalSince1970: 1_798_113_600), calendar: phone)
        #expect(numbers.dayLetters.joined() == "SSMTWTF" && numbers.emptyBefore == 3)  // December 1, 2026 is a Tuesday
    }
}
