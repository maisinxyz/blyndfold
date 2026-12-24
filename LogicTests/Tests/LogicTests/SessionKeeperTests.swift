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
                QueuedCard(card: $0.id, isPractice: false, shownAnswers: ["true", "false"], termFirst: true, usedPrevious: false)
            }
            round = RoundSnapshot(session: UUID(), set: request.set, kind: request.kind, queue: queue, position: request.place?.position ?? 0,
                                  answers: request.place?.answers ?? [], roundSeconds: request.place?.activeSeconds ?? 0, sessionSeconds: 0)
            keeper.keep(round, because: .started)
        }

        func answer(_ results: Logic.Result...) {
            for result in results {
                let answer = AnswerRecord(card: round.queue[round.position].card, result: result, seconds: 2, peeled: false, corrected: false, mode: .manual)
                round.answers.append(answer)
                round.position += 1
                pass(10)
                keeper.keep(round, because: .answered(answer))
            }
        }
        /// After Previous question: a new answer in the place of an old one.
        func correct(_ index: Int, to result: Logic.Result) {
            round.answers[index].result = result
            round.answers[index].corrected = true
            keeper.keep(round, because: .answered(round.answers[index]))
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
        #expect(store.history.sessions.isEmpty)  // no answer yet
        sitting.answer(.right, .wrong)
        sitting.send(.moved)
        sitting.pass(5)
        sitting.send(.paused)
        #expect(store.history.sessions.count == 1)
        let record = try #require(open().0.history.sessions.first)
        #expect(record.id == sitting.round.session && record.set == biology.id && record.kind == .wholeSet)
        #expect(record.start == start && record.end == start + 25 && record.activeSeconds == 25)
        #expect(results(record) == [.right, .wrong])
        #expect(store.history.finished.isEmpty)
        sitting.answer(.skipped, .right)
        sitting.send(.finished)
        #expect(store.history.sessions.count == 1 && store.history.finished == [record.id])
    }

    @Test func aSittingWithoutAnAnswerLeavesNoRecordButKeepsThePlace() throws {
        let (store, keeper) = open()
        try start(keeper.newRound(of: biology.id), keeper).send(.left)
        #expect(store.history.sessions.isEmpty)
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
        #expect(store.history.sessions.map(\.id) == [first.round.session, second.round.session])
        #expect(store.history.sessions.map(results) == [[.right, .wrong], [.right, .skipped]])
        #expect(store.history.sessions.map(\.activeSeconds) == [20, 20])
        #expect(store.history.finished == [second.round.session])
        #expect(store.progress.places.isEmpty)
        // The whole round counts once, also the answers of the first sitting.
        #expect(biology.cards.map { store.progress.cards[$0.id]?.missed } == [false, true, false, true])
        #expect(store.progress.cards[biology.cards[1].id]?.difficulty == 0.75)
    }

    @Test func aCorrectionChangesTheRecordItsAnswerIsIn() throws {
        let (_, before) = open()
        let first = try start(before.newRound(of: biology.id), before)
        first.answer(.wrong, .wrong)
        first.correct(1, to: .skipped)
        first.send(.left)
        let (store, keeper) = open()
        let second = try start(keeper.continueRound(of: biology.id), keeper)
        second.correct(1, to: .right)  // the last one of the first sitting
        #expect(store.history.sessions.map(results) == [[.wrong, .right]])
        #expect(store.history.sessions[0].answers[1].corrected)
        second.answer(.wrong)
        second.correct(2, to: .right)  // one of its own
        #expect(store.history.sessions.map(results) == [[.wrong, .right], [.right]])
        #expect(store.progress.cards.isEmpty)  // nothing counts before the end
        second.answer(.right)
        second.send(.finished)
        #expect(biology.cards.map { store.progress.cards[$0.id]?.missed } == [true, false, false, false])
        #expect(store.progress.cards[biology.cards[1].id]?.difficulty == 0.35)
    }

    @Test func aCorrectionLeavesOlderRoundsAlone() throws {
        let (store, keeper) = open()
        let old = try start(keeper.newRound(of: biology.id), keeper)
        old.answer(.wrong, .wrong, .wrong, .wrong)
        old.send(.finished)
        let first = try start(keeper.newRound(of: biology.id), keeper)
        first.answer(.wrong)
        first.send(.left)
        try start(keeper.continueRound(of: biology.id), keeper).correct(0, to: .right)
        #expect(store.history.sessions.map(results) == [[.wrong, .wrong, .wrong, .wrong], [.right]])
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

    // MARK: Days

    @Test func midnightDoesNotSplitASitting() throws {
        let (store, keeper) = open()
        outside.date = Date(timeIntervalSince1970: 1_798_070_395)  // 5 seconds before midnight
        let first = try start(keeper.newRound(of: biology.id), keeper)
        first.answer(.right, .right)
        #expect(store.history.sessions[0].day == "2026-12-23")
        first.send(.left)
        try start(keeper.continueRound(of: biology.id), keeper).answer(.right)
        #expect(store.history.sessions.map(\.day) == ["2026-12-23", "2026-12-24"])
    }

    @Test func theDayFollowsTheTimeZoneOfTheStart() throws {
        let (store, keeper) = open()
        let first = try start(keeper.newRound(of: biology.id), keeper)
        outside.calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!  // still the evening of the 22nd there
        first.answer(.right)
        first.send(.left)
        try start(keeper.continueRound(of: biology.id), keeper).answer(.right)
        #expect(store.history.sessions.map(\.day) == ["2026-12-23", "2026-12-22"])
    }

    @Test(arguments: [Calendar.Identifier.buddhist, .islamicUmmAlQura, .japanese])
    func theDayIsWrittenTheSameInEveryCalendar(_ identifier: Calendar.Identifier) throws {
        let (store, keeper) = open()
        outside.calendar = Calendar(identifier: identifier)
        outside.calendar.locale = Locale(identifier: "ar_SA")
        outside.calendar.timeZone = TimeZone(identifier: "UTC")!
        try start(keeper.newRound(of: biology.id), keeper).answer(.right)
        #expect(store.history.sessions[0].day == "2026-12-23")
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
        #expect(store.history.sessions.count == 1)
        flipping.round.position = 2
        flipping.pass(7)
        flipping.send(.moved)
        #expect(store.history.sessions.count == 2 && store.history.sessions[1].answers.isEmpty)  // flipping has no answers
        #expect(store.history.sessions[1].kind == .flipping && store.history.sessions[1].activeSeconds == 7)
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
        #expect(store.progress.places.isEmpty && store.progress.cards.isEmpty)
        sitting.send(.left)  // leaving ends it and keeps the answers
        #expect(store.progress.places.isEmpty)
        #expect(store.progress.cards[picked[0]]?.missed == true && store.progress.cards.count == 1)
        #expect(store.history.sessions.map(results) == [[.wrong]] && store.history.finished.isEmpty)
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
        #expect(store.history.sessions.map(results) == [[.wrong, .right]])  // what was studied stays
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
        request.place = picker.repaired(try #require(request.place), cards: request.cards, optionCount: request.optionCount)
        let second = try start(request, keeper)
        #expect(second.round.queue[second.round.position].card == biology.cards[3].id)
        second.answer(.right)
        second.send(.finished)
        #expect(store.history.sessions.map(results) == [[.wrong, .right], [.right]])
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

    @Test func anOpenPlaceGoesOnAfterAReset() throws {
        let (store, keeper) = open()
        let first = try start(keeper.newRound(of: biology.id), keeper)
        first.answer(.wrong, .right)
        first.send(.left)
        store.resetStats()
        let second = try start(keeper.continueRound(of: biology.id), keeper)
        #expect(second.round.position == 2 && second.round.answers.count == 2)
        second.correct(1, to: .skipped)  // its record is gone, and stays gone
        #expect(store.history.sessions.isEmpty)
        second.answer(.right, .right)
        second.send(.finished)
        #expect(store.history.sessions.map(results) == [[.right, .right]])
        // The missed list says the same as Set finished, which shows the whole round.
        #expect(keeper.newRound(of: biology.id)?.missed == [biology.cards[0].id, biology.cards[1].id])
    }
}
