import Foundation
import Testing
@testable import Logic

/// The Biology starter set from start to finish, with the real card picker, files and saving. Only time, voice and sounds are fake.
@MainActor
struct WholeSetTests {
    /// The app as it is between opening and closing.
    @MainActor
    private final class App {
        let store: Store, keeper: SessionKeeper, engine: SessionEngine, voice: FakeVoice
        init(folder: URL, starterSets: [StudySet], clock: FakeClock, date: Date, random: UInt64) {
            let log = OutputLog(), opened = clock.now
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            let utc = calendar
            store = Store(folder: folder, starterSets: starterSets)
            keeper = SessionKeeper(store: store, date: { date.addingTimeInterval(clock.now - opened) }, calendar: { utc })
            voice = FakeVoice(log: log)
            engine = SessionEngine(voice: voice, sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: random)), keeper: keeper)
        }
    }

    @Test(arguments: [1, 2, 3, 4, 5] as [UInt64])
    func biologyFromStartToFinish(random: UInt64) throws {
        let sets = try StarterSets.load(from: StarterSetsTests.repo.appendingPathComponent("My App.swiftpm/Resources/starter-sets.json"))
        let biology = try #require(sets.first)
        let ids = biology.cards.map(\.id)
        let folder = try TestFolder(), clock = FakeClock()
        let evening = try #require(ISO8601DateFormatter().date(from: "2026-12-23T20:00:00Z")), morning = try #require(ISO8601DateFormatter().date(from: "2026-12-24T07:00:00Z"))

        // Question 2 goes wrong first and is corrected. Every other question is right.
        let wrong: Set = [ids[2], ids[6]], skipped: Set = [ids[4], ids[9]]
        var asked: [UUID] = []       // new questions, in the order they came
        var atLastSave = clock.now

        /// Listens to the question for 5 seconds, then answers it. A tap, as a finger would.
        func play(_ engine: SessionEngine, _ result: Logic.Result) throws {
            let state = engine.state, card = try #require(state.card)
            clock.advance(5)
            atLastSave = clock.now
            if result == .skipped { return engine.skip() }
            let right = try #require(state.answers.firstIndex { card.kind == .trueFalse ? $0.lowercased() == card.answer : $0 == card.answer })
            engine.tapAnswer(result == .right ? right : (right + 1) % state.answers.count)
            clock.advance(1.1)
        }
        func plan(_ card: UUID) -> Logic.Result { wrong.contains(card) ? .wrong : skipped.contains(card) ? .skipped : .right }
        /// Plays until this question, or to the end. Practice is always right.
        func play(_ engine: SessionEngine, until number: Int) throws {
            while engine.state.phase != .finished, engine.state.isPractice || engine.state.number < number {
                let card = try #require(engine.state.card).id
                if engine.state.isPractice { try play(engine, .right); continue }
                #expect(engine.state.number == asked.count + 1 && engine.state.total == 15)
                asked.append(card)
                try play(engine, plan(card))
            }
        }

        // The first evening. It stops in the middle of question 9, with no goodbye: nothing is told that the app closes.
        var app: App? = App(folder: folder.url, starterSets: sets, clock: clock, date: evening, random: random)
        weak var gone: SessionEngine?
        gone = app?.engine
        let firstStart = clock.now
        do {
            let engine = try #require(app).engine
            engine.start(try #require(app?.keeper.newRound(of: biology.id)))
            try play(engine, until: 2)
            asked.append(ids[1])
            try play(engine, .wrong)
            engine.movement(GestureEvent(gesture: .turnLeft, confidence: 1, start: clock.now, end: clock.now, fromTouch: true,
                                         question: engine.state.question))
            #expect(engine.state.number == 2 && engine.state.card?.id == ids[1])
            try play(engine, .right)
            try play(engine, until: 9)
            app?.voice.finish()
        }
        let firstSeconds = atLastSave - firstStart
        app = nil
        #expect(gone == nil)
        clock.advance(300)  // nothing left behind may still run

        // The next morning, everything comes from the files.
        let again = App(folder: folder.url, starterSets: [], clock: clock, date: morning, random: random + 100)
        #expect(again.store.problems.isEmpty && again.store.appState.currentSet == biology.id)
        let place = try #require(again.store.progress.places.first)
        #expect(again.store.progress.places.count == 1 && place.answers.count == 8)
        #expect(place.queue[place.position].card == ids[8])
        #expect(abs(place.activeSeconds - firstSeconds) < 1e-6)

        let secondStart = clock.now
        again.engine.start(try #require(again.keeper.continueRound(of: biology.id)))
        #expect(again.engine.state.phase == .question && again.engine.state.number == 9 && again.engine.state.total == 15)
        #expect(again.engine.state.bar.prefix(9) == [.right, .right, .wrong, .right, .skipped, .right, .wrong, .right, nil])
        try play(again.engine, until: 99)
        let secondSeconds = atLastSave - secondStart

        // The score. The first time through is in set order.
        #expect(asked == ids)
        let score = try #require(again.engine.state.score)
        #expect((score.right, score.wrong, score.skipped) == (11, 2, 2))
        #expect(score.percent == 73 && score.missed == [ids[2], ids[4], ids[6], ids[9]] && score.bestRun == 5)

        // What the next opening finds.
        let saved = Store(folder: folder.url, starterSets: [])
        #expect(saved.progress.places.isEmpty)
        #expect(Set(saved.progress.cards.filter { $0.value.missed }.keys) == wrong.union(skipped))
        #expect(saved.progress.cards.count == 15)
        let sessions = saved.history.sessions
        try #require(sessions.count == 2)
        #expect(sessions.map(\.answers.count) == [8, 7] && sessions.map(\.day) == ["2026-12-23", "2026-12-24"])
        #expect(sessions.allSatisfy { $0.set == biology.id && $0.kind == .wholeSet })
        #expect(sessions[0].answers.map(\.corrected) == [false, true] + Array(repeating: false, count: 6))
        #expect(saved.history.finished == [sessions[1].id])
        #expect(abs(sessions[0].activeSeconds - firstSeconds) < 1e-6)
        #expect(abs(sessions[1].activeSeconds - secondSeconds) < 1e-6)
        let days = StudyDays(sessions: sessions, finished: saved.history.finished)
        #expect(abs(days.seconds(on: try #require(LocalDay(name: "2026-12-24"))) - secondSeconds) < 1e-6)

        // A new round now asks about the missed cards, and is shuffled.
        let next = try #require(again.keeper.newRound(of: biology.id))
        #expect(next.missed == wrong.union(skipped) && !next.inSetOrder)
        again.engine.start(next)
        #expect(again.engine.state.phase == .askingScope && again.engine.state.missedCount == 4)
    }
}
