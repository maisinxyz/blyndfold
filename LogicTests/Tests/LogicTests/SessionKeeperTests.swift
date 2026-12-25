import Foundation
import Testing
@testable import Logic

/// Plays rounds by hand: what the engine would hand over, without the engine.
@MainActor
struct SessionKeeperTests {
    /// The date and the calendar, which a test can move.
    private final class Outside {
        var date = Date(timeIntervalSince1970: 1_798_000_000)  // 2026-12-23, 04:26:40 in UTC
        var calendar: Calendar
        init() {
            calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
        }
    }

    private let folder: TestFolder
    private let outside = Outside()
    private let sets = [testSet("Biology", cards: 4), testSet("History", cards: 3)]
    private var biology: StudySet { sets[0] }
    private var history: StudySet { sets[1] }

    init() throws { folder = try TestFolder() }

    /// Like opening the app again: everything comes from the files.
    private func open() -> (Store, SessionKeeper) {
        let store = Store(folder: folder.url, starterSets: sets), outside = outside
        return (store, SessionKeeper(store: store, date: { outside.date }, calendar: { outside.calendar }))
    }

    /// One sitting of a round, as the engine keeps it.
    @MainActor
    private final class Sitting {
        var round: RoundSnapshot
        let keeper: SessionKeeper
        let outside: Outside

        init(_ request: RoundRequest, _ keeper: SessionKeeper, _ outside: Outside) {
            self.keeper = keeper
            self.outside = outside
            let queue = request.place?.queue ?? request.cards.map {
                QueuedCard(card: $0.id, isPractice: false, shownAnswers: ["true", "false"], termFirst: true)
            }
            round = RoundSnapshot(session: UUID(), set: request.set, kind: request.kind, queue: queue, position: request.place?.position ?? 0,
                                  answers: request.place?.answers ?? [], roundSeconds: request.place?.activeSeconds ?? 0, sessionSeconds: 0)
            keeper.keep(round, because: .started)
        }

        func answer(_ results: Logic.Result...) {
            for result in results {
                let answer = AnswerRecord(card: round.queue[round.position].card, result: result, seconds: 2, peeled: false, mode: .manual)
                round.answers.append(answer)
                round.position += 1
                pass(10)
                keeper.keep(round, because: .answered(answer))
            }
        }
        func pass(_ seconds: Double) {
            outside.date += seconds
            round.roundSeconds += seconds
            round.sessionSeconds += seconds
        }
        func send(_ event: SessionEvent) { keeper.keep(round, because: event) }
    }

    private func start(_ request: RoundRequest?, _ keeper: SessionKeeper) throws -> Sitting {
        Sitting(try #require(request), keeper, outside)
    }
    private func results(_ record: SessionRecord) -> [Logic.Result] { record.answers.map(\.result) }

    // MARK: Records

    @Test func oneRecordPerSitting() throws {
        let (store, keeper) = open()
        let start = outside.date
        let sitting = try self.start(keeper.newRound(of: biology.id), keeper)
        #expect(store.sessions.isEmpty)  // no answer yet
        sitting.answer(.right, .wrong)
        sitting.send(.moved)
        sitting.pass(5)
        sitting.send(.paused)
        #expect(store.sessions.count == 1)
        let record = try #require(open().0.sessions.first)
        #expect(record.id == sitting.round.session && record.set == biology.id && record.kind == .wholeSet)
        #expect(record.start == start && record.end == start + 25 && record.activeSeconds == 25)
        #expect(results(record) == [.right, .wrong])
        #expect(store.sessions.filter(\.finished).map(\.id).isEmpty)
        sitting.answer(.skipped, .right)
        sitting.send(.finished)
        #expect(store.sessions.count == 1 && store.sessions.filter(\.finished).map(\.id) == [record.id])
    }

    @Test func aSittingWithoutAnAnswerLeavesNoRecordButKeepsThePlace() throws {
        let (store, keeper) = open()
        try start(keeper.newRound(of: biology.id), keeper).send(.left)
        #expect(store.sessions.isEmpty)
        #expect(store.progress.places.count == 1)
    }

    @Test func closedInTheMiddleOfACardAndOpenedAgain() throws {
        let first: Sitting = try {
            let (_, keeper) = open()
            let sitting = try start(keeper.newRound(of: biology.id), keeper)
            sitting.answer(.right, .wrong)
            return sitting  // the app is closed here, without a word
        }()
        let (store, keeper) = open()
        let request = try #require(keeper.continueRound(of: biology.id))
        #expect(request.place?.position == 2 && request.place?.activeSeconds == 20)
        #expect(request.place?.answers.count == 2 && request.place?.queue.count == 4)
        #expect(request.cards.count == 4 && request.kind == .wholeSet)
        let second = try start(request, keeper)
        second.answer(.right, .skipped)
        second.send(.finished)
        #expect(store.sessions.map(\.id) == [first.round.session, second.round.session])
        #expect(store.sessions.map(results) == [[.right, .wrong], [.right, .skipped]])
        #expect(store.sessions.map(\.activeSeconds) == [20, 20])
        #expect(store.sessions.filter(\.finished).map(\.id) == [second.round.session])
        #expect(store.progress.places.isEmpty)
        // The whole round counts once, also the answers of the first sitting.
        #expect(biology.cards.map { store.progress.cards[$0.id]?.missed } == [false, true, false, true])
        #expect(store.progress.cards[biology.cards[1].id]?.difficulty == 0.75)
    }

    /// Practice, and a card met again after flipping back, are sent as `moved` and add no answer. Their time counts.
    @Test func aSittingWithOnlyPracticeKeepsItsTime() throws {
        let (store, keeper) = open()
        let first = try start(keeper.newRound(of: biology.id), keeper)
        first.answer(.wrong, .right)
        first.send(.left)
        let second = try start(keeper.continueRound(of: biology.id), keeper)
        second.pass(4)
        second.send(.paused)
        #expect(store.sessions.count == 1)
        second.round.position += 1
        second.pass(6)
        second.send(.moved)
        second.pass(2)
        second.send(.left)
        #expect(store.sessions.map(\.activeSeconds) == [20, 12])
        #expect(store.sessions.map(results) == [[.wrong, .right], []])
    }

    @Test func nothingFollowsTheEnd() throws {
        let (store, keeper) = open()
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.answer(.wrong, .wrong, .wrong, .wrong)
        sitting.send(.finished)
        sitting.send(.left)
        sitting.send(.finished)
        #expect(store.progress.places.isEmpty)
        #expect(store.progress.cards[biology.cards[0].id]?.difficulty == 0.75)  // counted once
    }

    /// The app can close right after any save, so the last answer has to bring the end with it.
    @Test(arguments: [RoundKind.wholeSet, .missedOnly, .picked], [Logic.Result.right, .wrong, .skipped])
    func theLastNewCardEndsTheRound(_ kind: RoundKind, _ last: Logic.Result) throws {
        let (store, keeper) = open()
        var request = try #require(kind == .picked ? keeper.pickedRound(of: Set(biology.cards.map(\.id))) : keeper.newRound(of: biology.id))
        request.kind = kind
        let sitting = try start(request, keeper)
        sitting.round.queue.append(QueuedCard(card: biology.cards[0].id, isPractice: true, shownAnswers: ["true", "false"], termFirst: true))
        sitting.answer(.wrong, .right, .right)
        #expect(store.sessions.map(\.finished) == [false])
        sitting.answer(last)  // practice still waits, and is dropped
        for isAgain in [false, true] {
            let saved = open().0
            #expect(saved.sessions.map(results) == [[.wrong, .right, .right, last]] && saved.sessions.map(\.finished) == [true])
            #expect(saved.sessions.map(\.activeSeconds) == [40] && saved.progress.places.isEmpty)
            let card = saved.progress.cards[biology.cards[3].id]
            #expect(card?.missed == (last != .right))
            #expect(card?.difficulty == [.right: 0.35, .wrong: 0.75, .skipped: 0.6][last])  // counted once
            if !isAgain { sitting.send(.finished) }  // the engine says it too, and it changes nothing
        }
    }

    /// A card that was answered before the user flipped back adds no answer, but it can be the last one.
    @Test func aLastCardThatKeepsItsAnswerEndsTheRoundToo() throws {
        let (store, keeper) = open()
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.answer(.right, .right, .right)
        sitting.round.position = 4
        sitting.send(.moved)
        #expect(store.sessions.map(\.finished) == [true] && store.progress.places.isEmpty)
    }

    // MARK: Days

    @Test func midnightDoesNotSplitASitting() throws {
        let (store, keeper) = open()
        outside.date = Date(timeIntervalSince1970: 1_798_070_395)  // 5 seconds before midnight
        let first = try start(keeper.newRound(of: biology.id), keeper)
        first.answer(.right, .right)
        #expect(store.sessions[0].day == "2026-12-23")
        first.send(.left)
        try start(keeper.continueRound(of: biology.id), keeper).answer(.right)
        #expect(store.sessions.map(\.day) == ["2026-12-23", "2026-12-24"])
    }

    @Test func theDayFollowsTheTimeZoneOfTheStart() throws {
        let (store, keeper) = open()
        let first = try start(keeper.newRound(of: biology.id), keeper)
        outside.calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!  // still the evening of the 22nd there
        first.answer(.right)
        first.send(.left)
        try start(keeper.continueRound(of: biology.id), keeper).answer(.right)
        #expect(store.sessions.map(\.day) == ["2026-12-23", "2026-12-22"])
    }

    @Test(arguments: [Calendar.Identifier.buddhist, .islamicUmmAlQura, .japanese])
    func theDayIsWrittenTheSameInEveryCalendar(_ identifier: Calendar.Identifier) throws {
        let (store, keeper) = open()
        outside.calendar = Calendar(identifier: identifier)
        outside.calendar.locale = Locale(identifier: "ar_SA")
        outside.calendar.timeZone = TimeZone(identifier: "UTC")!
        try start(keeper.newRound(of: biology.id), keeper).answer(.right)
        #expect(store.sessions[0].day == "2026-12-23")
    }

    // MARK: The day a round counts for (D-150)

    private static let midnight = Date(timeIntervalSince1970: 1_798_070_400)  // the 24th begins, in UTC

    /// The days that count for the streak, as the next opening finds them.
    private func countedDays() -> [String] {
        let sessions = open().0.sessions
        return (20...26).map { "2026-12-\($0)" }.filter { name in
            guard let day = LocalDay(name: name) else { return false }
            // One session alone has a streak on the day it counts for and on the day after.
            return sessions.map { StudyDays(sessions: [$0]) }.contains { $0.streak(today: day) == 1 && $0.streak(today: day.adding(-1)) == 0 }
        }
    }

    /// Four answers, ten seconds each: finished at 23:59:59, and at 00:00:00.
    @Test(arguments: [(-41.0, "2026-12-23", nil), (-40.0, "2026-12-24", "2026-12-24")] as [(Double, String, String?)])
    func theLastSecondOfTheDayStillCounts(start: Double, counted: String, saved: String?) throws {
        let (store, keeper) = open()
        outside.date = Self.midnight + start
        try self.start(keeper.newRound(of: biology.id), keeper).answer(.right, .wrong, .skipped, .right)
        #expect(store.sessions.map(\.finished) == [true] && store.sessions.map(\.finishedDay) == [saved])
        #expect(countedDays() == [counted])
    }

    /// From 23:59 to 00:01.
    @Test func aRoundOverMidnightCountsOnlyForTheSecondDay() throws {
        let (store, keeper) = open()
        outside.date = Self.midnight - 60
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.answer(.right, .right)
        sitting.pass(80)
        sitting.answer(.right)
        #expect(store.sessions[0].finishedDay == nil && countedDays() == [])  // not finished yet
        sitting.answer(.right)
        #expect(countedDays() == ["2026-12-24"])
        #expect(store.sessions.map(\.day) == ["2026-12-23"])
        #expect(StudyDays(sessions: store.sessions).seconds(on: try #require(LocalDay(name: "2026-12-23"))) == 120)
    }

    @Test func aRoundPausedOvernightCountsForTheDayItIsFinishedOn() throws {
        let (store, keeper) = open()
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.answer(.right, .right)
        sitting.send(.paused)
        outside.date += 86_400
        sitting.answer(.right, .right)
        #expect(store.sessions.count == 1 && countedDays() == ["2026-12-24"])
    }

    @Test func leftOnMondayAndFinishedOnTuesdayCountsForTuesday() throws {
        let (store, keeper) = open()
        outside.date -= 2 * 86_400  // December 21, 2026 is a Monday
        let monday = try start(keeper.newRound(of: biology.id), keeper)
        monday.answer(.right, .right)
        monday.send(.left)
        outside.date += 86_400
        try start(keeper.continueRound(of: biology.id), keeper).answer(.right, .right)
        #expect(store.sessions.map(\.day) == ["2026-12-21", "2026-12-22"])
        #expect(store.sessions.map(\.finishedDay) == [nil, nil] && countedDays() == ["2026-12-22"])
    }

    @Test func sixMinutesWithoutFinishingDoNotCount() throws {
        let (store, keeper) = open()
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.pass(360)
        sitting.answer(.right)
        sitting.send(.left)
        #expect(store.sessions[0].activeSeconds == 370 && countedDays() == [])
    }

    @Test func twoRoundsOverMidnightCountForBothDays() throws {
        let (_, keeper) = open()
        outside.date = Self.midnight - 60
        let first = try start(keeper.newRound(of: biology.id), keeper)
        first.answer(.right, .right, .right, .right)
        try start(keeper.nextRound(after: first.round, onlyMissed: false), keeper).answer(.right, .right, .right, .right)
        #expect(countedDays() == ["2026-12-23", "2026-12-24"])
    }

    /// Finished just after midnight in Tokyo, then opened in Los Angeles, where it is still the 23rd.
    @Test func anotherTimeZoneAfterwardsMovesNothing() throws {
        let (_, keeper) = open()
        outside.calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        outside.date = Self.midnight - 9 * 3600 - 20
        try start(keeper.newRound(of: biology.id), keeper).answer(.right, .right, .right, .right)
        #expect(countedDays() == ["2026-12-24"])
        outside.calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        try start(open().1.newRound(of: history.id), open().1).answer(.right)
        #expect(open().0.sessions.first?.finishedDay == "2026-12-24" && countedDays() == ["2026-12-24"])
    }

    // MARK: Places

    @Test func aSetHasOnePlaceForTheWholeAndOneForTheMissed() throws {
        let (store, keeper) = open()
        let old = try start(keeper.newRound(of: biology.id), keeper)
        old.answer(.wrong, .wrong, .right, .right)
        old.send(.finished)
        let whole = try start(keeper.newRound(of: biology.id), keeper)
        whole.answer(.right)
        whole.send(.left)
        // The user chose only the missed: the engine then hands over that kind.
        let missed = try start(keeper.nextRound(after: old.round, onlyMissed: true), keeper)
        #expect(missed.round.kind == .missedOnly && missed.round.queue.count == 2)
        missed.answer(.right)
        missed.send(.left)
        #expect(store.progress.places.map(\.kind) == [.wholeSet, .missedOnly])
        let again = try start(open().1.continueRound(of: biology.id), keeper)
        #expect(again.round.kind == .missedOnly && again.round.position == 1)  // the newest
        again.answer(.right)
        again.send(.finished)
        #expect(keeper.continueRound(of: biology.id)?.kind == .wholeSet)  // the other one is still there
        #expect(keeper.continueRound(of: history.id) == nil)
    }

    @Test func flippingMovesTheCardNumberOfTheWholeSet() throws {
        let (store, keeper) = open()
        let spoken = try start(keeper.newRound(of: biology.id), keeper)
        spoken.answer(.wrong)
        spoken.send(.left)
        var request = try #require(keeper.continueRound(of: biology.id))
        request.kind = .flipping
        let flipping = try start(request, keeper)
        #expect(store.sessions.count == 1)
        flipping.round.position = 2
        flipping.pass(7)
        flipping.send(.moved)
        #expect(store.sessions.count == 2 && store.sessions[1].answers.isEmpty)  // flipping has no answers
        #expect(store.sessions[1].kind == .flipping && store.sessions[1].activeSeconds == 7)
        #expect(keeper.continueRound(of: biology.id)?.kind == .wholeSet)
        #expect(keeper.continueRound(of: biology.id)?.place?.position == 2)
        flipping.send(.finished)
        #expect(store.progress.places.isEmpty)
        #expect(store.progress.cards.count == 1)
        #expect(keeper.newRound(of: biology.id)?.inSetOrder == false)  // counts as the first time through
    }

    @Test func startingNotesTheSet() throws {
        let (_, keeper) = open()
        _ = try start(keeper.newRound(of: history.id), keeper)
        let (store, _) = open()
        #expect(store.appState.currentSet == history.id)
        #expect(store.sets.map(\.lastStudied) == [nil, outside.date])
    }

    // MARK: New rounds

    @Test func aNewRoundKnowsWhatWasMissed() throws {
        let (store, keeper) = open()
        store.settings.optionCount = 4
        let fresh = try #require(keeper.newRound(of: biology.id))
        #expect(fresh.inSetOrder && fresh.missed.isEmpty && fresh.difficulty.isEmpty && fresh.place == nil)
        #expect(fresh.name == "Biology" && fresh.optionCount == 4 && fresh.cards.map(\.id) == biology.cards.map(\.id))
        let sitting = try start(fresh, keeper)
        sitting.answer(.right, .wrong, .skipped)
        sitting.send(.left)
        #expect(keeper.newRound(of: biology.id)?.inSetOrder == true)  // not finished yet
        let second = try start(keeper.continueRound(of: biology.id), keeper)
        second.answer(.right)
        second.send(.finished)
        let next = try #require(keeper.newRound(of: biology.id))
        #expect(!next.inSetOrder && next.missed == [biology.cards[1].id, biology.cards[2].id])
        #expect(next.difficulty.count == 4 && next.difficulty[biology.cards[1].id] == 0.75)
        #expect(keeper.newRound(of: history.id)?.inSetOrder == true)  // another set
    }

    @Test func nothingToPlayGivesNoRound() {
        let (store, keeper) = open()
        store.sets[0].cards = []
        #expect(keeper.newRound(of: biology.id) == nil)
        #expect(keeper.newRound(of: UUID()) == nil)
        #expect(keeper.pickedRound(of: []) == nil)
        #expect(keeper.pickedRound(of: [UUID()]) == nil)
    }

    // MARK: The round after a round

    @Test func studyMissedAndStudyAgain() throws {
        let (_, keeper) = open()
        let whole = try start(keeper.newRound(of: biology.id), keeper)
        whole.answer(.right, .wrong, .skipped, .right)
        whole.send(.finished)
        let missed = try #require(keeper.nextRound(after: whole.round, onlyMissed: true))
        #expect(missed.kind == .missedOnly && missed.set == biology.id && missed.place == nil && missed.missed.isEmpty)
        #expect(missed.cards.map(\.id) == [biology.cards[1].id, biology.cards[2].id])
        let sitting = try start(missed, keeper)
        sitting.answer(.right, .right)
        sitting.send(.finished)
        #expect(keeper.nextRound(after: sitting.round, onlyMissed: true) == nil)
        let again = try #require(keeper.nextRound(after: sitting.round, onlyMissed: false))
        #expect(again.kind == .wholeSet && again.cards.count == 4)
    }

    // MARK: Which answer is the newest

    /// Whether each Biology card is on the missed list. nil: never answered.
    private func missed(_ store: Store) -> [Bool?] { biology.cards.map { store.progress.cards[$0.id]?.missed } }

    @Test func anOldAnswerDoesNotBringACardBack() throws {
        let (store, keeper) = open()
        let whole = try start(keeper.newRound(of: biology.id), keeper)
        whole.answer(.wrong, .right)
        whole.send(.left)
        let picked = try start(keeper.pickedRound(of: [biology.cards[0].id, biology.cards[1].id]), keeper)
        picked.answer(.right, .wrong)
        picked.send(.finished)
        let rest = try start(keeper.continueRound(of: biology.id), keeper)
        rest.answer(.right, .right)
        rest.send(.finished)
        #expect(missed(store) == [false, true, false, false])
        let difficulty = try #require(store.progress.cards[biology.cards[0].id]?.difficulty)
        #expect(abs(difficulty - 0.6) < 1e-9)  // both answers count: 0.5 - 0.15 + 0.25
    }

    // MARK: A new round in the place of an open one

    @Test func theAnswersOfAReplacedPlaceCountOnce() throws {
        let (_, before) = open()
        let old = try start(before.newRound(of: biology.id), before)
        old.answer(.wrong, .right, .skipped)
        old.send(.left)
        let request = try #require(before.newRound(of: biology.id))
        #expect(request.missed == [biology.cards[0].id, biology.cards[2].id])
        #expect(request.difficulty[biology.cards[0].id] == 0.75)
        #expect(before.store.progress.cards[biology.cards[0].id]?.difficulty == 0.5)  // asking changes nothing
        _ = try start(request, before)  // and the app closes right here

        let (store, keeper) = open()
        #expect(store.progress.places.count == 1 && store.progress.places[0].answers.isEmpty)
        #expect(missed(store) == [true, false, true, nil])
        #expect(keeper.newRound(of: biology.id)?.difficulty[biology.cards[0].id] == 0.75)
        let new = try start(keeper.continueRound(of: biology.id), keeper)
        new.answer(.wrong, .right, .right, .right)
        new.send(.finished)
        #expect(store.progress.cards[biology.cards[0].id]?.difficulty == 1)  // 0.5 + 0.25 + 0.25
        #expect(missed(store) == [true, false, false, false])
    }

    @Test func onlyThePlaceOfTheSameKindIsReplaced() throws {
        let (store, keeper) = open()
        let whole = try start(keeper.newRound(of: biology.id), keeper)
        whole.answer(.wrong, .wrong)
        whole.send(.left)
        var request = try #require(keeper.newRound(of: biology.id))
        request.kind = .missedOnly  // what the engine does after a nod
        request.cards.removeAll { !request.missed.contains($0.id) }
        _ = try start(request, keeper)
        #expect(store.progress.places.map(\.kind) == [.wholeSet, .missedOnly])
        #expect(store.progress.cards[biology.cards[0].id]?.difficulty == 0.5)  // the whole set is still open
    }

    // MARK: Picked rounds

    @Test func pickedCardsOfOneSet() throws {
        let (store, keeper) = open()
        let request = try #require(keeper.pickedRound(of: [history.cards[2].id, history.cards[0].id]))
        #expect(request.kind == .picked && request.set == history.id && request.name == "History" && !request.inSetOrder)
        #expect(request.cards.map(\.id) == [history.cards[0].id, history.cards[2].id])
        _ = try start(request, keeper)
        #expect(store.appState.currentSet == history.id)
    }

    @Test func pickedCardsOfSeveralSets() throws {
        let (store, keeper) = open()
        store.appState.currentSet = history.id
        let picked = [biology.cards[0].id, history.cards[1].id]
        let request = try #require(keeper.pickedRound(of: Set(picked)))
        #expect(request.set == nil && request.name == "Missed cards")
        let sitting = try start(request, keeper)
        #expect(store.sets.allSatisfy { $0.lastStudied == outside.date })
        #expect(store.appState.currentSet == history.id)
        sitting.answer(.wrong)
        #expect(store.progress.cards[picked[0]]?.difficulty == 0.75)  // at once, because no place can bring it back
        sitting.send(.paused)
        sitting.send(.left)  // leaving ends it and keeps the answers
        #expect(store.progress.cards[picked[0]]?.difficulty == 0.75)  // counted once
        #expect(store.progress.places.isEmpty)
        #expect(store.progress.cards[picked[0]]?.missed == true && store.progress.cards.count == 1)
        #expect(store.sessions.map(results) == [[.wrong]] && store.sessions.filter(\.finished).map(\.id).isEmpty)
        #expect(keeper.newRound(of: biology.id)?.inSetOrder == true)
    }

    @Test func afterAPickedRoundItStaysPicked() throws {
        let (store, keeper) = open()
        let request = try #require(keeper.pickedRound(of: [biology.cards[0].id, biology.cards[1].id]))
        let sitting = try start(request, keeper)
        sitting.answer(.wrong, .right)
        sitting.send(.finished)
        let missed = try #require(keeper.nextRound(after: sitting.round, onlyMissed: true))
        #expect(missed.kind == .picked && missed.set == biology.id && missed.cards.map(\.id) == [biology.cards[0].id])
        #expect(keeper.nextRound(after: sitting.round, onlyMissed: false)?.cards.count == 2)
        try start(missed, keeper).send(.left)
        #expect(store.progress.places.isEmpty)
    }

    // MARK: Deleted while in use

    @Test func aSetDeletedDuringItsSession() throws {
        let (store, keeper) = open()
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.answer(.wrong)
        store.sets.removeFirst()
        sitting.answer(.right)
        #expect(store.progress.places.isEmpty)
        #expect(store.sessions.map(results) == [[.wrong, .right]])  // what was studied stays
        sitting.answer(.right, .right)
        sitting.send(.finished)
        #expect(keeper.nextRound(after: sitting.round, onlyMissed: false) == nil)
        #expect(keeper.nextRound(after: sitting.round, onlyMissed: true) == nil)
    }

    @Test func aSetOrItsCardsDeletedWhileItHasAPlace() throws {
        let (store, keeper) = open()
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.answer(.wrong)
        sitting.send(.left)
        let new = Card(id: UUID(), kind: .trueFalse, prompt: "New", answer: "true", wrong: [])
        store.sets[0].cards = [biology.cards[3], new]
        #expect(keeper.continueRound(of: biology.id)?.cards.count == 2)  // the picker takes the gone cards out of the place
        store.sets[0].cards = [biology.cards[0], new]
        #expect(keeper.continueRound(of: biology.id) == nil)  // only the answered card is left, so nothing is left to ask
        store.sets.removeFirst()
        #expect(keeper.continueRound(of: biology.id) == nil)
    }

    /// The saving and the real card picker together.
    @Test func aRepairedPlaceGoesOnWithTheCardsThatAreLeft() throws {
        let (store, keeper) = open()
        let sitting = try start(keeper.newRound(of: biology.id), keeper)
        sitting.answer(.wrong, .right)
        sitting.send(.left)
        store.sets[0].cards.remove(at: 2)
        var request = try #require(keeper.continueRound(of: biology.id))
        var picker = CardPicker()
        request.place = picker.repaired(try #require(request.place), cards: request.cards, difficulty: [:], optionCount: request.optionCount)
        let second = try start(request, keeper)
        #expect(second.round.queue[second.round.position].card == biology.cards[3].id)
        second.answer(.right)
        second.send(.finished)
        #expect(store.sessions.map(results) == [[.wrong, .right], [.right]])
        #expect(keeper.newRound(of: biology.id)?.missed == [biology.cards[0].id])
    }

    @Test func aPlaceWithBrokenNumbersDoesNotCrash() throws {
        let (store, keeper) = open()
        try start(keeper.newRound(of: biology.id), keeper).send(.left)
        for position in [-5, 4, 99] {
            store.progress.places[0].position = position
            #expect((keeper.continueRound(of: biology.id) == nil) == (position >= 4))
        }
    }

    // MARK: Reset

    /// Vince, 2026-12-24: every set starts at its first question, and no old miss comes back.
    @Test func aResetEndsEveryOpenRound() throws {
        let (store, keeper) = open()
        let done = try start(keeper.newRound(of: biology.id), keeper)
        done.answer(.wrong, .wrong, .right, .right)
        done.send(.finished)
        let missed = try start(keeper.nextRound(after: done.round, onlyMissed: true), keeper)
        missed.answer(.wrong)
        missed.send(.left)
        for set in sets {
            let sitting = try start(keeper.newRound(of: set.id), keeper)
            sitting.answer(.wrong)
            sitting.send(.left)
        }
        #expect(store.progress.places.count == 3)
        store.resetStats()
        let (again, fresh) = open()
        #expect(again.progress.places.isEmpty && again.progress.cards.isEmpty && again.sessions.isEmpty)
        for set in sets {
            #expect(fresh.continueRound(of: set.id) == nil)
            let request = try #require(fresh.newRound(of: set.id))
            #expect(request.missed.isEmpty && request.difficulty.isEmpty && request.inSetOrder && request.place == nil)
            #expect(request.cards.map(\.id) == set.cards.map(\.id))
        }
    }

    // MARK: Lost sessions

    @Test func anOpenPlaceGoesOnWithoutItsRecord() throws {
        let (store, keeper) = open()
        let first = try start(keeper.newRound(of: biology.id), keeper)
        first.answer(.wrong, .right)
        first.send(.left)
        store.sessions = []  // the file could not be read, so it started fresh
        let second = try start(keeper.continueRound(of: biology.id), keeper)
        #expect(second.round.position == 2 && second.round.answers.count == 2)
        second.answer(.right, .right)
        second.send(.finished)
        #expect(store.sessions.map(results) == [[.right, .right]])
        // The missed list says the same as Set finished, which shows the whole round.
        #expect(keeper.newRound(of: biology.id)?.missed == [biology.cards[0].id])
    }
}
