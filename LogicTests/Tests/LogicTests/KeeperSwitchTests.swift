import Foundation
import Testing
@testable import Logic

/// A round of test flashcards leaves nothing behind, and every other round is saved as before.
@MainActor
struct KeeperSwitchTests {
    private let real = FakeKeeper()

    private func engine(_ keeper: any SessionKeeping, _ clock: FakeClock) -> SessionEngine {
        let log = OutputLog()
        return SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                             picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: keeper)
    }
    /// Without a microphone. Practice is always known.
    private func play(_ engine: SessionEngine, _ clock: FakeClock, missing: Set<UUID> = []) throws {
        for _ in 0..<200 where engine.state.phase != .finished {
            let card = try #require(engine.state.card)
            engine.answerMyself(knewIt: engine.state.isPractice || !missing.contains(card.id))
            clock.advance(3)  // after Missed it
            if engine.state.phase == .feedback { (engine.voice as? FakeVoice)?.finish() }  // the other side was read
            clock.advance(1.1)
        }
        #expect(engine.state.phase == .finished)
    }

    // MARK: The cards

    @Test func theCardsAreAlwaysTheSame() {
        let ids = TestFlashcards.all.map(\.id)
        #expect(ids.count == 13 && Set(ids + [TestFlashcards.set]).count == 14)
        #expect(TestFlashcards.osmosis.id.uuidString == "F1A5CA2D-0000-4000-8000-000000000001")
        #expect(TestFlashcards.all.allSatisfy { $0.kind == .flashcard && SessionRound.canBeAsked($0) })
    }

    @Test func theyAreNotInTheStarterSets() throws {
        let sets = try StarterSets.load(from: StarterSetsTests.repo.appendingPathComponent("My App.swiftpm/Resources/starter-sets.json"))
        #expect(!sets.isEmpty && !sets.contains { $0.id == TestFlashcards.set })
        #expect(!sets.flatMap(\.cards).contains { $0.kind == .flashcard })
    }

    // MARK: A test round

    @Test func aTestRoundChangesNoFile() throws {
        let folder = try TestFolder(), clock = FakeClock(), biology = testSet("Biology")
        let store = Store(folder: folder.url, starterSets: [biology])
        let keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000) }, calendar: { StudyBench.utc })
        let engine = engine(KeeperSwitch(real: keeper), clock)
        func files() throws -> [String] { try folder.names().map { try $0 + folder.text($0) } }

        // First a real round that is left open, so there is something to lose.
        engine.start(try #require(keeper.newRound(of: biology.id)))
        engine.tapAnswer(1)
        clock.advance(1.1)
        engine.exit()
        let before = try files()
        #expect(store.sessions.count == 1 && store.progress.places.count == 1)

        engine.start(TestFlashcards.round())
        #expect(engine.state.phase == .question && engine.state.total == 13)
        engine.pause(.button)
        engine.resume()
        try play(engine, clock, missing: [TestFlashcards.ion.id])
        engine.studyMissed()
        engine.skip()
        engine.exit()
        #expect(try files() == before)

        // Continue goes on where the real round was.
        engine.start(try #require(keeper.continueRound(of: biology.id)))
        engine.tapAnswer(0)
        #expect(store.sessions.count == 2 && store.sessions.allSatisfy { $0.set == biology.id })
    }

    @Test func studyMissedAndStudyAgain() throws {
        let clock = FakeClock(), engine = engine(KeeperSwitch(real: real), clock)
        engine.start(TestFlashcards.round())
        #expect(engine.state.name == "Test flashcards")
        try play(engine, clock, missing: [TestFlashcards.ion.id, TestFlashcards.water.id])
        #expect(engine.state.score?.right == 11)

        engine.studyMissed()
        #expect(engine.state.phase == .question && engine.state.total == 2)
        try play(engine, clock)
        engine.studyMissed()  // nothing was missed
        #expect(engine.state.phase == .finished)

        engine.studyAgain()
        #expect(engine.state.phase == .question && engine.state.total == 13)
        #expect(real.events.isEmpty && real.askedForMissed.isEmpty)
    }

    // MARK: Every other round

    @Test func otherRoundsAreHandedOn() throws {
        let clock = FakeClock(), engine = engine(KeeperSwitch(real: real), clock)
        engine.start(TestFlashcards.round())
        engine.exit()
        real.next = Bench.request(Bench.cards(.flashcard, .flashcard))
        let first = Bench.request(Bench.cards(.flashcard))
        engine.start(first)
        try play(engine, clock)
        #expect(real.events == ["started", "right", "finished"] && real.rounds.allSatisfy { $0.set == first.set })
        engine.studyAgain()
        #expect(real.askedForMissed == [false] && engine.state.total == 2)
        engine.exit()
    }

    /// Picked cards from several sets have no set.
    @Test func aRoundWithoutASetIsHandedOn() {
        let engine = engine(KeeperSwitch(real: real), FakeClock())
        var request = Bench.request(Bench.cards(.flashcard), kind: .picked)
        request.set = nil
        engine.start(request)
        engine.exit()
        #expect(real.events == ["started", "left"])
    }
}
