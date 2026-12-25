import Foundation
import Testing
@testable import Logic

/// See answers, peeling, and the buttons that start a round, with the real engine, keeper and files.
@MainActor
struct SeeAnswersTests {
    private let folder: TestFolder, clock = FakeClock(), app: StudyBench
    private let set = testSet("Biology", cards: 4), history = testSet("History")

    init() throws {
        folder = try TestFolder()
        app = StudyBench(folder, [set, history], clock)
    }
    private func seeAnswers(_ round: RoundSnapshot? = nil) throws -> SessionFacts {
        let round = try #require(round ?? app.engine.finishedRound)
        return try #require(SessionFacts(round: round, sessions: app.store.sessions, sets: app.store.sets,
                                         now: app.keeper.date(), calendar: StudyBench.utc))
    }
    private func oneSession(_ index: Int) throws -> SessionFacts {
        try #require(SessionFacts(session: app.store.sessions[index].id, sessions: app.store.sessions, sets: app.store.sets,
                                  now: app.keeper.date(), calendar: StudyBench.utc))
    }
    private func page() -> StatsPage {
        StatsPage(sessions: app.store.sessions, sets: app.store.sets, now: app.keeper.date(), calendar: StudyBench.utc)
    }
    private func peeled() -> [[Bool]] { app.store.sessions.map { $0.answers.map(\.peeled) } }

    // MARK: The finished round

    @Test func onlyAFinishedRoundIsGivenOut() throws {
        #expect(app.engine.finishedRound == nil)
        try app.press(set)
        app.tap(true, true, true)
        clock.advance(5)
        app.engine.tapAnswer(0)
        #expect(app.engine.state.phase == .feedback && app.engine.finishedRound == nil)
        clock.advance(1.1)
        #expect(app.engine.finishedRound?.answers.count == 4)
        app.engine.exit()
        #expect(app.engine.finishedRound == nil)
    }

    /// Two questions, a day of rest, a round of only the missed in between, and the other two.
    private func playInTwoSittings() throws {
        try app.press(set)
        app.tap(false, true)
        app.engine.exit()
        clock.advance(86_400)
        app.engine.start(try #require(app.keeper.newRound(of: set.id)))
        app.engine.chooseScope(onlyMissed: true)
        app.tap(true)
        app.engine.exit()
        app.engine.start(try #require(app.keeper.continueRound(of: set.id, kind: .wholeSet)))
        app.tap(false, true)
    }

    @Test func aRoundOverSeveralSittingsIsWhole() throws {
        try playInTwoSittings()
        let facts = try seeAnswers(), score = try #require(app.engine.state.score)
        #expect(app.store.sessions.map(\.answers.count) == [2, 1, 2])
        #expect(facts.words == "\(score.right) of \(score.total) right, 0 min" && facts.name == "Biology")
        #expect(facts.title.hasPrefix("Today, "))  // when the last sitting started
        #expect(facts.filters.map(\.words) == ["All 4", "Wrong 2", "Skipped 0", "Looked at 0"])
        #expect(facts.filters[0].rows.map(\.session) == [0, 0, 2, 2].map { app.store.sessions[$0].id })  // never the missed round
    }

    @Test func theTimeIsThatOfTheWholeRound() throws {
        try app.press(set)
        clock.advance(7)
        app.tap(true)
        app.engine.exit()
        try app.press(set)
        app.tap(true, true, true)
        let round = try #require(app.engine.finishedRound), last = try #require(app.store.sessions.last)
        #expect(round.roundSeconds > last.activeSeconds)
        var long = round
        long.roundSeconds = 300
        #expect(try seeAnswers(long).words == "4 of 4 right, 5 min")
    }

    // MARK: Peeling

    @Test func peelingMarksTheSittingThatHoldsTheAnswer() throws {
        try playInTwoSittings()
        let round = try #require(app.engine.finishedRound), rows = try seeAnswers().filters[0].rows
        app.keeper.peel(rows[1])
        app.keeper.peel(rows[2])
        #expect(peeled() == [[false, true], [false], [true, false]])
        #expect(try seeAnswers(round).filters.last?.rows.map(\.id) == [1, 2])
        #expect(try seeAnswers(round).filters[0].rows.map(\.tag) == ["Wrong", "Right, looked at", "Wrong", "Right"])
        #expect(try oneSession(0).filters.last?.words == "Looked at 1" && oneSession(1).filters.last?.words == "Looked at 0")
        // It is in the file.
        #expect(StudyBench(folder, [set], clock).store.sessions.map { $0.answers.map(\.peeled) } == peeled())
    }

    @Test func peelingTwiceWritesOnce() throws {
        try app.press(set)
        app.tap(true)
        app.engine.exit()
        let row = try oneSession(0).filters[0].rows[0], file = "sessions.json"
        app.keeper.peel(row)
        try FileManager.default.removeItem(at: folder.file(file))
        app.keeper.peel(row)
        #expect(try !folder.names().contains(file))  // nothing was written again
        app.store.resetStats()
        app.keeper.peel(row)
        #expect(app.store.sessions.isEmpty)
    }

    /// The keeper writes the whole record at every answer, and the round does not know about the tape.
    @Test func aLaterSaveKeepsTheMark() throws {
        try app.press(set)
        app.tap(true)
        app.keeper.peel(try oneSession(0).filters[0].rows[0])
        app.tap(false)
        #expect(peeled() == [[true, false]])
        app.engine.exit()
        #expect(peeled() == [[true, false]])
        try app.press(set)
        app.tap(true, true)
        #expect(peeled() == [[true, false], [false, false]])
        #expect(try seeAnswers().filters.last?.rows.map(\.id) == [0])
    }

    /// Study again asks the same cards in a new round. The page of the old one, still open, stays with its own sittings.
    @Test func aNewerRoundDoesNotTakeTheMark() throws {
        try app.press(set)
        app.tap(true, true, true, true)
        let old = try #require(app.engine.finishedRound)
        app.engine.studyAgain()
        app.tap(true)
        app.keeper.peel(try seeAnswers(old).filters[0].rows.first { $0.card == app.store.sessions[1].answers[0].card } ?? seeAnswers(old).filters[0].rows[0])
        #expect(peeled()[1] == [false] && peeled()[0].filter { $0 }.count == 1)
    }

    @Test func aPickedRoundOfSeveralSets() throws {
        let cards = Set([set.cards[0].id, history.cards[0].id])
        app.engine.start(try #require(app.keeper.pickedRound(of: cards)))
        app.tap(true, false)
        let facts = try seeAnswers()
        #expect(facts.name == "Missed cards" && facts.filters[0].study?.cards == cards)
        app.keeper.peel(facts.filters[0].rows[1])
        #expect(peeled() == [[false, true]])
        app.store.resetStats()
        #expect(app.engine.finishedRound.flatMap {
            SessionFacts(round: $0, sessions: app.store.sessions, sets: app.store.sets, now: app.keeper.date(), calendar: StudyBench.utc)
        } == nil)
    }

    // MARK: The buttons

    /// The number on the button is the number of questions.
    private func play(_ button: CardsButton?, _ words: String) throws {
        let button = try #require(button)
        #expect(button.words == words)
        app.engine.exit()
        app.engine.start(try #require(app.keeper.pickedRound(of: button.cards)))
        #expect(app.engine.state.phase == .question && app.engine.state.total == button.cards.count && app.engine.state.roundKind == .picked)
        app.engine.exit()
    }

    @Test func theButtonsStartTheirCards() throws {
        try app.press(set)
        app.tap(false, true, false, true)
        try app.press(history)
        app.engine.exit()
        try app.press(history)
        app.tap(false)
        app.engine.exit()
        app.store.sets[0].cards.remove(at: 2)
        try play(page().part(for: .week).study, "Study the 2 I missed")
        try play(oneSession(0).filters[0].study, "Study all 3 again")
        try play(oneSession(0).filters[1].study, "Study the wrong one")
    }

    @Test func fromSeeAnswersWhileSetFinishedIsStillThere() throws {
        try app.press(set)
        app.tap(false, true, true, true)
        let button = try #require(seeAnswers().filters[0].study)
        app.engine.start(try #require(app.keeper.pickedRound(of: button.cards)))
        #expect(button.words == "Study all 4 again" && app.engine.state.total == 4 && app.engine.state.phase == .question)
    }

    /// Midnight: the session keeps the day it started on.
    @Test func overMidnight() throws {
        clock.advance(70_200)  // to 23:58:20
        try app.press(set)
        clock.advance(200)
        app.engine.tapAnswer(0)
        clock.advance(1.1)
        #expect(try oneSession(0).title == "Yesterday, 11:58 PM" && page().minutesToday == 0)
    }
}
