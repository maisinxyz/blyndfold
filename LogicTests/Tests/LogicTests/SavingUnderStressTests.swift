import Foundation
import Observation
import Testing
@testable import Logic

/// The saving when things go wrong: closed between two files, a disk that is full for a while, damaged files, and rounds of
/// many sittings. The real engine, card picker, keeper and files. Only time, voice and sounds are fake.
@MainActor
struct SavingUnderStressTests {
    /// The app between opening and closing. Dropping it is iOS closing the app without a goodbye.
    @MainActor
    private final class App {
        let store: Store, keeper: SessionKeeper, engine: SessionEngine, clock: FakeClock
        var card: UUID? { engine.state.card?.id }
        var isAsking: Bool { [.question, .option, .window].contains(engine.state.phase) }

        init(_ folder: URL, _ sets: [StudySet], _ clock: FakeClock, seed: UInt64 = 7) {
            self.clock = clock
            let log = OutputLog(), utc = TimeZone(identifier: "UTC")!
            store = Store(folder: folder, starterSets: sets)
            keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = utc
                return calendar
            })
            engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: seed)), keeper: keeper)
        }

        func start(_ request: RoundRequest?) throws { engine.start(try #require(request)) }
        /// Every card is true or false.
        func give(_ result: Logic.Result) {
            guard let card = engine.state.card else { return }
            clock.advance(5)
            if result == .skipped { return engine.skip() }
            engine.tapAnswer((card.answer == "true") == (result == .right) ? 0 : 1)
            clock.advance(1.1)
        }
        /// By card, all others right. Practice is always right.
        func finish(_ results: [UUID: Logic.Result] = [:]) {
            for _ in 0..<100 where isAsking { give(engine.state.isPractice ? .right : card.flatMap { results[$0] } ?? .right) }
        }
        func previous() {
            engine.movement(GestureEvent(gesture: .turnLeft, confidence: 1, start: clock.now, end: clock.now, fromTouch: true,
                                         question: engine.state.question))
        }
    }

    private let folder: TestFolder
    private let clock = FakeClock()
    private let set = testSet("Biology", cards: 6), other = testSet("History", cards: 4)

    init() throws { folder = try TestFolder() }
    private func open() -> App { App(folder.url, [set, other], clock) }
    private func copy(of url: URL) throws -> TestFolder {
        let copy = try TestFolder()
        try FileManager.default.removeItem(at: copy.url)
        try FileManager.default.copyItem(at: url, to: copy.url)
        return copy
    }
    private func missed(_ store: Store) -> Set<UUID> { Set(store.progress.cards.filter { $0.value.missed }.keys) }

    // MARK: Closed between two files

    /// Copies the folder just before every write, so each copy is what a kill at that moment leaves behind.
    @MainActor
    private final class Kills {
        private(set) var copies: [URL] = []
        private let store: Store, from: URL, to: TestFolder

        init(_ store: Store, from: URL) throws {
            self.store = store
            self.from = from
            to = try TestFolder()
            watch { _ = $0.sets }
            watch { _ = $0.progress }
            watch { _ = $0.sessions }
            watch { _ = $0.appState }
        }
        private func watch(_ read: @escaping @MainActor (Store) -> Void) {
            withObservationTracking { read(store) } onChange: { [weak self] in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    let copy = self.to.file("\(self.copies.count)")
                    try? FileManager.default.copyItem(at: self.from, to: copy)
                    self.copies.append(copy)
                    self.watch(read)
                }
            }
        }
    }

    /// One round in two sittings with practice, a correction over sittings, a pause and an exit. Killed before each of its writes,
    /// opened again and played to the end: no answer is missing, and the score and the missed cards are those of the whole round.
    /// At most one answer is in the history twice, see SessionKeeper.keep. Then the newest one is right.
    @Test func closedBetweenAnyTwoWrites() throws {
        let ids = set.cards.map(\.id), plan: [UUID: Logic.Result] = [ids[0]: .wrong, ids[2]: .skipped, ids[5]: .wrong]
        var app = open()
        try app.start(app.keeper.newRound(of: set.id))
        app.engine.exit()  // the first files are there
        var kills: [Kills] = []
        do {
            kills.append(try Kills(app.store, from: folder.url))
            try app.start(app.keeper.continueRound(of: set.id))
            app.give(.wrong)
            app.give(.wrong)  // corrected in the next sitting
            app.engine.pause(.button)
            app.engine.resume()
            app.engine.exit()
        }
        app = open()
        kills.append(try Kills(app.store, from: folder.url))
        try app.start(app.keeper.continueRound(of: set.id))
        app.previous()
        #expect(app.card == ids[1])
        app.finish(plan)
        #expect(app.engine.state.phase == .finished)

        let copies = kills.flatMap(\.copies)
        #expect(copies.count > 25)
        for (number, copy) in copies.enumerated() {
            let app = App(copy, [set, other], clock)
            #expect(app.store.problems.isEmpty)
            if let place = app.keeper.continueRound(of: set.id) {
                app.engine.start(place)
                // The card to correct can be behind us in this copy.
                if app.card == ids[2], app.store.progress.places[0].answers.contains(where: { $0.card == ids[1] && $0.result == .wrong }) {
                    app.previous()
                }
                app.finish(plan)
                #expect(app.engine.state.score?.missed == [ids[0], ids[2], ids[5]] && app.engine.state.score?.total == 6, "copy \(number)")
                #expect(app.store.sessions.filter(\.finished).count == 1 && app.store.progress.places.isEmpty, "copy \(number)")
            }
            let answers = app.store.sessions.flatMap(\.answers)
            #expect(Set(answers.map(\.card)) == Set(ids) && answers.count <= 7, "copy \(number)")
            let newest = Dictionary(answers.map { ($0.card, $0.result) }, uniquingKeysWith: { $1 })
            #expect(newest.allSatisfy { $0.value == plan[$0.key] ?? .right }, "copy \(number)")
            #expect(missed(app.store) == [ids[0], ids[2], ids[5]], "copy \(number)")
        }
    }

    // MARK: A full disk

    /// Nothing can be saved during a round. The user is told, the old files stay, and the next change after that saves everything.
    @Test func aDiskThatIsFullForAWhile() throws {
        let app = open(), files = ["sessions.json", "progress.json"]
        try app.start(app.keeper.newRound(of: set.id))
        app.give(.right)
        let before = try files.map(folder.text)
        try files.forEach { try folder.block($0 + ".new") }
        app.give(.wrong)
        app.give(.skipped)
        #expect(app.store.problems.map(\.kind) == [.notSaved, .notSaved])
        let during = try files.map(folder.text)
        #expect(during == before)
        try files.forEach { try folder.unblock($0 + ".new") }
        app.give(.right)
        #expect(app.store.problems.isEmpty)
        let again = open()
        #expect(again.store.sessions.map { $0.answers.map(\.result) } == [[.right, .wrong, .skipped, .right]])
        #expect(again.store.progress.places.first?.answers.count == 4)
        try again.start(again.keeper.continueRound(of: set.id))
        again.finish()
        #expect(again.engine.state.score?.right == 4 && again.engine.state.score?.missed == [set.cards[1].id, set.cards[2].id])
    }

    // MARK: Damaged files

    private static let damage = ["null", "-1", "1e308", "NaN", "9223372036854775807", "[]"]

    /// One number, text or list at a time is replaced. Either the file is kept aside and the user is told, or its sets can be played.
    @Test func oneDamagedValueNeverStopsTheApp() throws {
        let first = open()
        try first.start(first.keeper.newRound(of: other.id))
        first.finish([other.cards[0].id: .wrong])
        first.engine.studyMissed()
        first.engine.exit()
        try first.start(first.keeper.newRound(of: set.id))
        first.give(.wrong)
        first.previous()
        first.engine.exit()
        let fields = ["progress": ["position", "activeSeconds", "saved", "answers", "queue", "shownAnswers", "card", "difficulty", "missed", "version"],
                      "sessions": ["activeSeconds", "start", "day", "answers", "seconds", "finished", "id", "version"]]
        var played = 0, startedOver = 0
        for (name, fields) in fields {
            let text = try folder.text(name + ".json")
            for field in fields {
                // The value of the first field with this name: a list to its end, or anything without a comma.
                let value = try #require(text.range(of: "(?<=\"\(field)\":)(\\[[^\\]]*\\]|[^,}\\]]+)", options: .regularExpression))
                for new in Self.damage {
                    let copy = try copy(of: folder.url), damaged = text.replacingCharacters(in: value, with: new)
                    try copy.write(damaged, to: name + ".json")
                    let app = App(copy.url, [set, other], clock)
                    if app.store.problems.isEmpty {
                        played += 1
                    } else {
                        startedOver += 1
                        #expect(app.store.problems.map(\.kind) == [.startedOver], "\(field) \(new)")
                        #expect(try copy.text(name + "-unreadable-1.json") == damaged)
                    }
                    for id in [set.id, other.id] {
                        while let place = app.keeper.continueRound(of: id) {
                            app.engine.start(place)
                            app.finish()
                            #expect(app.engine.state.phase == .finished, "\(field) \(new)")
                            app.engine.exit()
                            guard app.keeper.continueRound(of: id)?.kind != place.kind else {
                                Issue.record("Continue never ends: \(field) \(new)")
                                break
                            }
                        }
                    }
                    _ = Numbers(sessions: app.store.sessions, sets: app.store.sets, now: app.keeper.date(), calendar: .current)
                    #expect(!app.store.problems.contains { $0.kind == .notSaved }, "\(field) \(new)")
                    #expect(Store(folder: copy.url, starterSets: []).problems.isEmpty, "\(field) \(new)")
                }
            }
        }
        #expect(played > 15 && startedOver > 40, "\(played) \(startedOver)")
    }

    // MARK: Many sittings

    /// Card 2 is answered in the first sitting and corrected in the third. In between: a picked round with the same card.
    @Test func aCorrectionTwoSittingsLater() throws {
        let second = set.cards[1].id
        var app = open()
        try app.start(app.keeper.newRound(of: set.id))
        app.give(.right)
        app.give(.wrong)
        app = open()
        try app.start(app.keeper.continueRound(of: set.id))
        app.engine.pause(.leftApp)
        app = open()
        try app.start(app.keeper.pickedRound(of: [second]))
        app.give(.wrong)
        app = open()
        try app.start(app.keeper.continueRound(of: set.id))
        app.previous()
        #expect(app.card == second)
        app.give(.right)
        #expect(missed(app.store).isEmpty)
        app.finish()
        #expect(app.engine.state.score?.right == 6)
        #expect(app.store.sessions.map(\.kind) == [.wholeSet, .picked, .wholeSet])
        #expect(app.store.sessions.map { $0.answers.map(\.result) } == [[.right, .right], [.wrong], [.right, .right, .right, .right]])
        #expect(app.store.sessions[0].answers.map(\.corrected) == [false, true])
    }

    private final class Round {
        let kind: RoundKind
        var tries: [(card: UUID, result: Logic.Result)] = []
        var correcting: UUID?
        init(_ kind: RoundKind) { self.kind = kind }
    }

    /// Whole, missed and picked rounds of one set through each other, with exits, kills, corrections and edited cards.
    /// After every step the files must say the same as a simple model: every first try once, missed by the newest answer,
    /// difficulty once per round.
    @Test func roundsOfManySittingsAgainstAModel() throws {
        var corrections = 0, finished = 0, replaced = 0
        for seed in UInt64(1)...8 {
            var random = RepeatingRandom(state: seed &* 104_729)
            let folder = try TestFolder(), set = testSet("Set", cards: Int.random(in: 3...8, using: &random))
            var app = App(folder.url, [set], clock, seed: seed)
            var history: [(round: Round, card: UUID, result: Logic.Result)] = []
            var difficulty: [UUID: Double] = [:], missed: [UUID: Bool] = [:]
            var open: [RoundKind: Round] = [:], now: Round?, beforePicked: [UUID: Double] = [:]
            func end(_ tries: [(card: UUID, result: Logic.Result)]) {
                for (card, result) in tries {
                    let change = result == .right ? -0.15 : result == .wrong ? 0.25 : 0.1
                    difficulty[card] = min(1, max(0, difficulty[card, default: 0.5] + change))
                }
            }
            func start(_ request: RoundRequest, isContinue: Bool) {
                app.engine.start(request)
                app.engine.chooseScope(onlyMissed: Bool.random(using: &random))  // does nothing when it was not asked
                guard app.isAsking, let kind = app.engine.state.roundKind else { return }
                if isContinue, let round = open[kind] {
                    let left = Set(app.store.sets[0].cards.map(\.id))
                    end(round.tries.filter { !left.contains($0.card) })
                    round.tries.removeAll { !left.contains($0.card) }
                    if let card = round.correcting, !left.contains(card) { round.correcting = nil }
                    now = round
                } else {
                    now = Round(kind)
                    if kind == .picked { return beforePicked = difficulty }
                    if let old = open[kind] {
                        end(old.tries)
                        replaced += 1
                    }
                    open[kind] = now
                }
            }
            func answer(_ round: Round, _ card: UUID, _ result: Logic.Result) {
                let isPractice = app.engine.state.isPractice
                app.give(result)
                if !isPractice {
                    if let old = round.tries.firstIndex(where: { $0.card == card }) {
                        if round.correcting == card, let place = history.lastIndex(where: { $0.round === round && $0.card == card }) {
                            round.tries[old].result = result
                            history[place].result = result
                            missed[card] = result != .right
                            corrections += 1
                        }
                    } else {
                        round.tries.append((card, result))
                        history.append((round, card, result))
                        missed[card] = result != .right
                    }
                }
                round.correcting = nil
                if round.kind == .picked {
                    difficulty = beforePicked
                    end(round.tries)
                }
                guard app.engine.state.phase == .finished else { return }
                finished += 1
                #expect(app.engine.state.score?.total == round.tries.count, "seed \(seed)")
                #expect(app.engine.state.score?.missed == round.tries.filter { $0.result != .right }.map(\.card), "seed \(seed)")
                if round.kind != .picked {
                    end(round.tries)
                    open[round.kind] = nil
                }
                now = nil
            }

            for _ in 0..<50 {
                if let round = now, let card = app.card {
                    switch Int.random(in: 0...11, using: &random) {
                    case 0...6: answer(round, card, [.right, .wrong, .skipped].randomElement(using: &random)!)
                    case 7...8:
                        let question = app.engine.state.question
                        app.previous()
                        if app.engine.state.question != question { round.correcting = app.engine.state.isPractice ? nil : app.card }
                    case 9:
                        app.engine.exit()
                        now = nil
                    case 10:
                        app = App(folder.url, [set], clock, seed: seed + 1)
                        now = nil
                    default:
                        app.engine.pause(.leftApp)
                        app.engine.resume()
                    }
                } else {
                    app.engine.exit()
                    let cards = app.store.sets[0].cards
                    if cards.count > 2, let index = cards.indices.randomElement(using: &random) {
                        switch Int.random(in: 0...9, using: &random) {
                        case 0: app.store.sets[0].cards.remove(at: index)
                        case 1: app.store.sets[0].cards[index].answer = "false"
                        case 2: app.store.sets[0].cards.insert(testSet("New", cards: 1).cards[0], at: index)
                        default: break
                        }
                    }
                    let chance = Int.random(in: 0...9, using: &random)
                    if chance == 0, let request = app.keeper.pickedRound(of: Set(cards.prefix(3).map(\.id))) {
                        start(request, isContinue: false)
                    } else if chance < 7, let request = app.keeper.continueRound(of: set.id) {
                        start(request, isContinue: true)
                    } else if let request = app.keeper.newRound(of: set.id) {
                        start(request, isContinue: false)
                    }
                }
                let saved = app.store.sessions.flatMap { session in session.answers.map { "\(session.kind) \($0.card) \($0.result)" } }
                #expect(saved.sorted() == history.map { "\($0.round.kind) \($0.card) \($0.result)" }.sorted(), "seed \(seed)")
                let known = app.store.progress.cards
                #expect(missed.allSatisfy { known[$0.key]?.missed == $0.value }, "seed \(seed)")
                #expect(Set(known.keys).union(difficulty.keys).allSatisfy {
                    abs((known[$0]?.difficulty ?? 0.5) - difficulty[$0, default: 0.5]) < 1e-6
                }, "seed \(seed)")
            }
        }
        #expect(corrections > 10 && finished > 20 && replaced > 2, "\(corrections) \(finished) \(replaced)")
    }
}
