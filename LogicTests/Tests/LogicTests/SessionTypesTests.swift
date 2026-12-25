import Foundation
import Testing
@testable import Logic

/// Saves a value, reads it back, and says whether both are the same when written out.
/// Not for a dictionary with more than one card: its order can differ.
func survivesSaving<Value: Codable>(_ value: Value) throws -> Bool {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let saved = try encoder.encode(value)
    return try encoder.encode(JSONDecoder().decode(Value.self, from: saved)) == saved
}

struct SessionTypesTests {
    private let card = UUID()
    private let day = Date(timeIntervalSince1970: 1_798_000_000.123)

    private func answer(_ result: Logic.Result, card: UUID? = nil) -> AnswerRecord {
        AnswerRecord(card: card ?? self.card, result: result, seconds: 2.35, peeled: true, mode: .manual)
    }
    /// The card's progress after these answers, one after the other.
    private func progress(after results: Logic.Result..., from start: CardProgress? = nil) -> CardProgress? {
        var progress = Logic.Progress()
        progress.cards[card] = start
        progress.count(results.map { answer($0) })
        return progress.cards[card]
    }
    private func isClose(_ a: Double?, _ b: Double) -> Bool { a.map { abs($0 - b) < 1e-9 } ?? false }

    // MARK: Saving

    @Test func theSavedWordsNeverChange() {
        // These words are in the files of users.
        #expect([Logic.Result.right, .wrong, .skipped].map(\.rawValue) == ["right", "wrong", "skipped"])
        #expect([AnswerMode.airPods, .camera, .manual].map(\.rawValue) == ["airPods", "camera", "manual"])
        #expect([RoundKind.wholeSet, .missedOnly, .picked, .flipping].map(\.rawValue) == ["wholeSet", "missedOnly", "picked", "flipping"])
    }

    @Test func answersAndSessionsSurviveSaving() throws {
        #expect(try survivesSaving(answer(.skipped)))
        let session = SessionRecord(id: UUID(), set: UUID(), kind: .wholeSet, start: day, end: day + 60, day: "2026-12-23",
                                    activeSeconds: 41.5, answers: [answer(.right), answer(.wrong)], finished: true)
        #expect(try survivesSaving(session))
        var picked = session
        picked.set = nil
        picked.kind = .picked
        #expect(try survivesSaving(picked))
        var overMidnight = session
        overMidnight.finishedDay = "2026-12-24"
        #expect(try survivesSaving(overMidnight))
    }

    /// Word for word a record from before D-150 changed.
    @Test func anOldSessionWithoutADayOfTheEndCountsForItsDay() throws {
        let old = """
            {"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","kind":"wholeSet","start":0,"end":90000,"day":"2026-12-23","activeSeconds":41.5,"answers":[],"finished":true}
            """
        let session = try JSONDecoder().decode(SessionRecord.self, from: Data(old.utf8))
        #expect(session.finishedDay == nil)
        #expect(StudyDays(sessions: [session]).streak(today: try #require(LocalDay(name: "2026-12-23"))) == 1)
        #expect(!String(decoding: try JSONEncoder().encode(session), as: UTF8.self).contains("finishedDay"))
    }

    @Test func placeAndProgressSurviveSaving() throws {
        let queued = QueuedCard(card: card, isPractice: true, shownAnswers: ["B", "A", "C"], termFirst: true)
        let place = Place(set: UUID(), kind: .missedOnly, queue: [queued], position: 1, answers: [answer(.wrong)], activeSeconds: 12.25, saved: day)
        let progress = Logic.Progress(places: [place], cards: [card: CardProgress(difficulty: 0.75, missed: true)])
        #expect(try survivesSaving(queued))
        #expect(try survivesSaving(place))
        #expect(try survivesSaving(CardProgress(difficulty: 0.35, missed: false)))
        #expect(try survivesSaving(progress))

        let back = try JSONDecoder().decode(Logic.Progress.self, from: JSONEncoder().encode(progress))
        #expect(back.places.first?.saved == day)
        #expect(back.places.first?.queue.first?.shownAnswers == ["B", "A", "C"])  // the order is kept
        #expect(back.cards[card]?.difficulty == 0.75)
    }

    // MARK: Counting answers

    @Test func startsInTheMiddleWithNothingMissed() {
        #expect(CardProgress().difficulty == 0.5)
        #expect(!CardProgress().missed)
        #expect(Logic.Progress().places.isEmpty && Logic.Progress().cards.isEmpty)
    }

    @Test func eachResultMovesTheDifficulty() {
        #expect(isClose(progress(after: .right)?.difficulty, 0.35))
        #expect(isClose(progress(after: .wrong)?.difficulty, 0.75))
        #expect(isClose(progress(after: .skipped)?.difficulty, 0.6))
        #expect(isClose(progress(after: .wrong, .right, .skipped)?.difficulty, 0.7))
    }

    @Test func difficultyStaysBetween0And1() {
        #expect(progress(after: .right, .right, .right, .right)?.difficulty == 0)
        #expect(progress(after: .wrong, .wrong, .wrong)?.difficulty == 1)
        #expect(progress(after: .skipped, from: CardProgress(difficulty: 0.95, missed: false))?.difficulty == 1)
        // It is clamped at each answer, so a later one counts from the edge.
        #expect(isClose(progress(after: .wrong, .wrong, .wrong, .right)?.difficulty, 0.85))
    }

    @Test func wrongAndSkippedAreMissedAndRightTakesItAway() {
        #expect(progress(after: .wrong)?.missed == true)
        #expect(progress(after: .skipped)?.missed == true)
        #expect(progress(after: .right)?.missed == false)
        #expect(progress(after: .wrong, .right)?.missed == false)
        #expect(progress(after: .right, .skipped)?.missed == true)
    }

    @Test func onlyTheAnsweredCardsChange() {
        let other = UUID(), new = UUID()
        var progress = Logic.Progress(places: [], cards: [other: CardProgress(difficulty: 0.9, missed: true)])
        progress.count([])
        #expect(progress.cards.count == 1)
        progress.count([answer(.right), answer(.wrong, card: new)])
        #expect(progress.cards.count == 3)
        #expect(progress.cards[other]?.difficulty == 0.9 && progress.cards[other]?.missed == true)
        #expect(progress.cards[card]?.missed == false)
        #expect(progress.cards[new]?.missed == true)
    }

    @Test func theStepsCanBeTuned() {
        var progress = Logic.Progress()
        progress.count([answer(.wrong)], settings: DifficultySettings(start: 0.2, wrong: 0.3))
        #expect(isClose(progress.cards[card]?.difficulty, 0.5))
    }
}
