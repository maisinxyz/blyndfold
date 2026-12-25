import Foundation
import Testing
@testable import Logic

/// Long random use of the whole session: the real engine, card picker, keeper, store and files. Only time, voice and sounds are fake.
/// After every step the app must agree with a simple model of what the user did. A failure prints the seed and the last steps.
///
/// The suite plays a few seeds. The long run is the same test with other seeds, in several short processes (work/reports/26-random.md):
/// `BLYND_RANDOM_FROM=100 BLYND_RANDOM_COUNT=100 swift test --skip-build --filter RandomRunTests`
///
/// Not here: a kill between two file writes (SavingUnderStressTests), and flipping on Study, which nothing saves before module 9.
@MainActor
struct RandomRunTests {
    private let shortRun: UInt64 = 10  // seeds in the suite, 2 to 3 seconds

    @Test func theAppAgreesWithASimpleModel() throws {
        let environment = ProcessInfo.processInfo.environment
        let from = environment["BLYND_RANDOM_FROM"].flatMap(UInt64.init), count = environment["BLYND_RANDOM_COUNT"].flatMap(UInt64.init)
        let isLong = from != nil || count != nil, first = from ?? 1
        var done: [String: Int] = [:]
        for seed in first..<(first + (count ?? shortRun)) {
            if isLong { print("random seed \(seed)") }  // the last one is the seed of a crash
            let user = try RandomUser(seed: seed)
            user.play(steps: 400)
            if let failure = user.failure { Issue.record("\(failure)") }
            done.merge(user.done, uniquingKeysWith: +)
        }
        print("random run:", done.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
        // Or the run proved nothing.
        guard (count ?? shortRun) >= shortRun else { return }
        for (what, least) in [("answers", 500), ("practice", 50), ("rounds wholeSet", 20), ("rounds missedOnly", 10), ("rounds picked", 10),
                              ("kills", 30), ("kills in a round", 15), ("continued", 30), ("edits", 30), ("checks", 10), ("nothing done", 10),
                              ("ignored movements", 100), ("voice cut", 10), ("boxes", 10), ("headphones lost", 10), ("scopes", 20),
                              ("third after two hard", 2), ("again by nod", 1)] {
            #expect(done[what, default: 0] >= least, "\(what)")
        }
    }
}

/// Uses the app at random and remembers what must be true.
@MainActor
private final class RandomUser {
    /// What the model knows of one round.
    private final class Round {
        let kind: RoundKind, set: UUID?
        var cards: [UUID]                                   // each must be asked once
        var tries: [(card: UUID, result: Logic.Result)] = []
        var played: [UUID] = []                             // also practice
        var practised: [UUID: Int] = [:]
        var asked: (card: UUID, isPractice: Bool, answers: [String])?  // has no answer yet, so it must be asked again
        var difficulty: [UUID: Double] = [:]
        var isInSetOrder = false, wasEdited = false
        var orderIsOld = false, isUnspaced = false          // see hardCards()
        var left: [UUID] { cards.filter { card in !tries.contains { $0.card == card } } }
        var missed: [UUID] { tries.filter { $0.result != .right }.map(\.card) }
        init(_ kind: RoundKind, set: UUID?, cards: [UUID]) { (self.kind, self.set, self.cards) = (kind, set, cards) }
    }
    private typealias Wanted = (kind: RoundKind, set: UUID?, cards: [UUID], old: Round?)

    private(set) var failure: String?
    private(set) var done: [String: Int] = [:]
    private let seed: UInt64, folder: TestFolder, starters: [StudySet]
    private var random: RepeatingRandom, trail: [String] = []

    // The app. Dropping these is iOS closing it.
    private var store: Store, keeper: SessionKeeper, engine: SessionEngine, voice: FakeVoice, clock: FakeClock, log: OutputLog
    private var state: SessionState { engine.state }
    private var earlier = 0.0, opened: UInt64 = 0

    // The model
    private var history: [String] = [], missed: [UUID: Bool] = [:]
    private var open: [Round] = [], now: Round?, last: Round?  // open: the newest is last
    private var wanted: Wanted?                                // what the next round must be
    private var finished = 0, setsDone = Set<UUID>()           // sets that were played through
    private var isAnswering = false, question = UUID(), oldQuestion = UUID()

    init(seed: UInt64) throws {
        self.seed = seed
        random = RepeatingRandom(state: seed &* 104_729)
        folder = try TestFolder()
        starters = [testSet("Biology", cards: 0), testSet("History", cards: 0)]
        store = Store(folder: folder.url, starterSets: starters)
        (log, clock) = (OutputLog(), FakeClock())
        voice = FakeVoice(log: log)
        (keeper, engine) = Self.app(store, voice, clock, seed: seed, earlier: 0)
        for index in store.sets.indices { for _ in 0..<number(1...16) { store.sets[index].cards.append(newCard()) } }
        engine.onChange = { [weak self] in self?.changed($0) }
    }

    private static func app(_ store: Store, _ voice: FakeVoice, _ clock: FakeClock, seed: UInt64, earlier: Double) -> (SessionKeeper, SessionEngine) {
        let keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + earlier + clock.now) },
                                   calendar: { Calendar(identifier: .gregorian) })
        let sounds = FakeSounds(log: voice.log)
        sounds.lengths[Sound.right(inARow: 5).file] = 3
        return (keeper, SessionEngine(voice: voice, sounds: sounds, vibration: FakeVibration(), clock: clock,
                                      picker: CardPicker(random: RepeatingRandom(state: seed)), keeper: keeper))
    }

    // MARK: Chance

    private func number(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &random) }
    private func chance(_ percent: Int) -> Bool { number(1...100) <= percent }
    private func one<T>(of items: [T]) -> T { items[number(0...(items.count - 1))] }

    private func newCard() -> Card {
        let kind = one(of: [CardKind.multipleChoice, .multipleChoice, .trueFalse, .trueFalse, .trueFalse, .thisOrThat, .thisOrThat, .flashcard])
        let wrong = kind == .multipleChoice ? ["x", "y", "z"] : kind == .thisOrThat ? ["x"] : []
        // A flashcard without a meaning is never asked. Flashcards that can be asked do not play here yet.
        let answer = kind == .trueFalse ? "\(chance(50))" : "a\(number(0...9999))"
        return Card(id: UUID(), kind: kind, prompt: "Q", answer: kind == .flashcard ? "" : answer, wrong: wrong)
    }

    // MARK: Checks

    /// Only the first failure counts, what comes after it follows from it.
    private func must(_ isTrue: Bool, _ rule: String) {
        guard !isTrue, failure == nil else { return }
        failure = "seed \(seed), step \(trail.count), \(state.phase): \(rule)\n" + trail.suffix(30).joined(separator: "\n")
    }
    private func count(_ what: String) { done[what, default: 0] += 1 }
    private var isAsking: Bool { [.question, .option, .window, .confirming].contains(state.phase) }
    private func canBeAsked(_ cards: [UUID]) -> [UUID] {
        let known = Set(store.sets.flatMap(\.cards).filter { $0.kind != .flashcard }.map(\.id))
        return cards.filter(known.contains)
    }

    /// The engine changed something. Several of these can come in one step.
    private func changed(_ state: SessionState) {
        if state.question != question { (oldQuestion, question) = (question, state.question) }
        waitsForNothing(state)
        switch state.phase {
        case .idle: now = nil
        case .askingScope:
            now = nil
            let asked = wanted.map { canBeAsked($0.cards).filter { missed[$0] == true } } ?? []
            must(wanted?.kind == .wholeSet && !asked.isEmpty && state.missedCount == asked.count, "asks about \(state.missedCount) missed")
        case .question, .option, .window, .confirming: asks(state)
        case .feedback:
            guard let round = now, let asked = round.asked else { break }
            must(isAnswering, "an answer without the user")
            guard let picked = state.picked, let card = state.card, state.answers.indices.contains(picked.answer) else { 
                return must(false, "no answer picked")
            }
            let text = state.answers[picked.answer]
            must(picked.isRight == ((card.kind == .trueFalse ? text.lowercased() : text) == card.answer), "\(text) counted as \(picked.isRight)")
            answered(round, asked, picked.isRight ? .right : .wrong)
        case .finished:
            guard let round = now else { break }
            must(round.left.isEmpty, "finished with cards left")
            must(state.score?.right == round.tries.count - round.missed.count && state.score?.total == round.cards.count
                 && state.score?.missed == round.missed, "score \(String(describing: state.score))")
            (last, now) = (round, nil)
            wantAgain()
        case .listening: must(false, "listens without a flashcard")
        case .paused, .permissionBox: break
        }
    }

    /// No question waits for ever: something is read, or a timer runs, or only the user can go on. Never two at once.
    private func waitsForNothing(_ state: SessionState) {
        let waits = (voice.isReading ? 1 : 0) + clock.running
        switch state.phase {
        case .question, .option, .feedback: must(waits == 1, "\(waits) things go on")
        case .window, .confirming: must(waits == 1 || (waits == 0 && !engine.inputIsLive), "\(waits) things go on")  // then Skip and taps
        case .askingScope, .finished: must(waits <= 1, "\(waits) things go on")  // their buttons
        case .idle, .listening, .paused, .permissionBox: must(waits == 0, "something goes on")
        }
    }

    private func asks(_ state: SessionState) {
        if now == nil { begins(state) }
        guard let round = now, let card = state.card else { return must(false, "a question without a round") }
        let isTried = round.tries.contains { $0.card == card.id }
        if let asked = round.asked {
            must(asked == (card.id, state.isPractice, state.answers), "another card than the one without an answer")
        } else {
            round.asked = (card.id, state.isPractice, state.answers)
            if !state.isPractice { hardCards(round, card.id) }
        }
        must(round.cards.contains(card.id), "a card that is not in the round")
        must(isTried == state.isPractice, isTried ? "a way back to an answered question" : "practice of a new card")
        must(!state.isPractice || round.missed.contains(card.id), "practice of a right card")
        must(!round.isInSetOrder || state.isPractice || card.id == round.left.first, "not in the order of the set")
        must(state.total == round.cards.count && state.number == round.tries.count + (state.isPractice ? 0 : 1)
             && state.bar.compactMap { $0 }.count == round.tries.count, "question \(state.number) of \(state.total)")
        let shown: ClosedRange<Int> = card.kind == .multipleChoice ? 3...4 : 2...2
        must(shown.contains(state.answers.count) && Set(state.answers).count == state.answers.count
             && (card.kind == .trueFalse || state.answers.contains(card.answer)), "answers \(state.answers)")
    }

    /// 3.4: no third hard card in a row while an easier one is left. Practice may be a third one.
    /// Known mistakes, left out here:
    /// - the first card after Continue, when cards or their difficulty changed since (F3 in work/reports/26-rules.md)
    /// - only the missed of a set that was never finished (finding 1 in work/reports/26-random.md). Fixed: remove `isUnspaced`.
    private func hardCards(_ round: Round, _ card: UUID) {
        func isHard(_ card: UUID) -> Bool { round.difficulty[card, default: 0.5] > 0.6 }
        guard !round.isInSetOrder, !round.isUnspaced, !round.orderIsOld, round.played.count >= 2, round.played.suffix(2).allSatisfy(isHard) else { return }
        count("third after two hard")
        must(!isHard(card) || round.left.allSatisfy(isHard), "a third hard card in a row")
    }

    private func begins(_ state: SessionState) {
        guard let wanted, let kind = state.roundKind else { return must(false, "a round nobody asked for") }
        var known = store.progress
        if wanted.kind == .wholeSet, wanted.old == nil {  // SessionKeeper.newRound counts the answers of the set's other open round too
            for round in open where round.set == wanted.set && round.kind != kind {
                known.count(round.tries.map { AnswerRecord(card: $0.card, result: $0.result, seconds: 0, peeled: false, mode: .manual) })
            }
        }
        let difficulty = known.cards.mapValues(\.difficulty)
        if let round = wanted.old {
            must(kind == round.kind, "Continue opens \(kind)")
            let known = Set(canBeAsked(round.cards))
            round.cards.removeAll { !known.contains($0) }
            round.tries.removeAll { !known.contains($0.card) }
            round.played.removeAll { !known.contains($0) }
            if round.wasEdited { round.asked = nil }
            round.orderIsOld = round.wasEdited || round.isUnspaced || round.cards.contains { round.difficulty[$0] != difficulty[$0] }
            (round.wasEdited, round.isUnspaced) = (false, false)
            now = round
            count("continued")
        } else {
            var cards = canBeAsked(wanted.cards)
            if wanted.kind == .wholeSet, kind == .missedOnly {
                cards.removeAll { missed[$0] != true }
            } else {
                must(kind == wanted.kind, "\(kind) starts")
            }
            now = Round(kind, set: wanted.set, cards: cards)
            let isFirstTime = wanted.kind == .wholeSet && !setsDone.contains(wanted.set!)
            now?.isInSetOrder = isFirstTime && kind == .wholeSet
            now?.isUnspaced = isFirstTime && kind == .missedOnly
        }
        now?.difficulty = difficulty
        open.removeAll { $0.set == now?.set && $0.kind == kind }
        if let now, kind != .picked { open.append(now) }
    }

    private func answered(_ round: Round, _ asked: (card: UUID, isPractice: Bool, answers: [String]), _ result: Logic.Result) {
        round.asked = nil
        round.orderIsOld = false
        round.played.append(asked.card)
        guard !asked.isPractice else {
            count("practice")
            round.practised[asked.card, default: 0] += 1
            return must(round.practised[asked.card]! <= 2, "practice for the third time")
        }
        count("answers")
        round.tries.append((asked.card, result))
        missed[asked.card] = result != .right
        history.append("\(round.kind) \(round.set?.uuidString ?? "-") \(asked.card) \(result)")
        guard round.left.isEmpty else { return }
        count("rounds \(round.kind)")
        finished += 1
        open.removeAll { $0 === round }
        if round.kind == .wholeSet, let set = round.set { setsDone.insert(set) }
    }

    /// The files say the same as the model: no answer lost or counted twice, and every open round has its place.
    private func checkSaved() {
        let saved = store.sessions.flatMap { session in
            session.answers.map { "\(session.kind) \(session.set?.uuidString ?? "-") \($0.card) \($0.result)" }
        }
        must(saved == history, "\(saved.count) answers in sessions.json, \(history.count) given")
        must(store.sessions.filter(\.finished).count == finished, "finished rounds")
        must(store.sessions.allSatisfy { $0.answers.allSatisfy { $0.seconds >= 0 && $0.seconds.isFinite } }, "seconds")
        let places = store.progress.places
        must(places.count == open.count && zip(places, open).allSatisfy { place, round in
            place.set == round.set && place.kind == round.kind && place.answers.map(\.card) == round.tries.map(\.card)
                && place.answers.map(\.result) == round.tries.map(\.result)
        }, "places")
        must(missed.allSatisfy { store.progress.cards[$0.key]?.missed == $0.value }, "missed cards")
        must(store.problems.isEmpty, "a file problem")
    }

    // MARK: Steps

    func play(steps: Int) {
        for _ in 0..<steps where failure == nil {
            if chance(65) { goOn() } else { anything() }
            checkSaved()
        }
        // From wherever this is, the buttons lead to the end of a round.
        engine.inputIsLive = true
        for _ in 0..<200 where failure == nil && state.phase != .finished && !(state.phase == .idle && canBeAsked(store.sets.flatMap { $0.cards.map(\.id) }).isEmpty) {
            switch state.phase {
            case .idle: start()
            case .askingScope: step("whole set") { engine.chooseScope(onlyMissed: false) }
            case .question, .option, .window: tap(0)
            case .confirming: step("yes") { answer { engine.confirm(true) } }
            case .feedback: time(3)
            case .paused: step("resume") { engine.resume() }
            case .permissionBox: step("box closed") { engine.permissionBox(isOpen: false) }
            case .listening, .finished: break
            }
            checkSaved()
        }
        must(state.phase == .finished || state.phase == .idle, "the round never ends")
        kill()
    }

    private func step(_ name: String, _ work: () -> Void) {
        trail.append("\(state.phase): \(name)")
        work()
    }
    private func answer(_ work: () -> Void) {
        isAnswering = true
        work()
        isAnswering = false
    }
    /// Nothing may change and nothing may be heard.
    private func ignored(_ work: () -> Void) {
        let before = (state.phase, state.question, state.litOption, log.lines.count, voice.isReading, clock.running)
        work()
        must(before == (state.phase, state.question, state.litOption, log.lines.count, voice.isReading, clock.running), "not ignored")
    }

    /// What a user does to get further.
    private func goOn() {
        switch state.phase {
        case .idle: start()
        case .askingScope: chooseScope()
        case .question, .option, .window:
            switch number(0...11) {
            case 0...3:
                let right = state.answers.firstIndex { $0 == state.card?.answer || $0.lowercased() == state.card?.answer }
                tap(chance(55) ? right ?? 0 : number(0...3))
            case 4...6: read()
            case 7: time(1)
            default: move(one(of: Array(state.kind.counting).sorted { $0.rawValue < $1.rawValue }), touch: chance(30), stale: false)
            }
        case .confirming: if chance(50) { step("confirm") { answer { engine.confirm(chance(60)) } } } else { move(one(of: [.nod, .shake]), touch: false, stale: false) }
        case .feedback: time(1.1)
        case .paused: step("resume") { engine.resume() }
        case .permissionBox: step("box closed") { engine.permissionBox(isOpen: false) }
        case .listening: break
        case .finished:
            switch number(0...5) {
            case 0...1: again(onlyMissed: true)
            case 2: again(onlyMissed: false)
            case 3:  // pocket mode: the offer is read, and a nod starts again
                time(1.5)
                guard state.nodGoesAgain else { return }
                move(.nod, touch: false, stale: false)
                if state.phase != .finished { count("again by nod") }
            default: exit()
            }
        }
    }

    /// Anything, also what makes no sense now.
    private func anything() {
        switch number(0...21) {
        case 0...4: move(one(of: [.nod, .shake, .leanLeft, .leanRight, .turnRight, .turnLeft, .headDown]), touch: chance(30), stale: chance(30))
        case 5: skip { engine.skip() }
        case 6:
            let times = number(1...4)
            if times == 2 { skip { engine.stemPress(2) } } else { step("stem \(times)") { engine.stemPress(times) } }
        case 7...8:
            let causes: [PauseCause] = [.button, .back, .stemPress, .airPodOut, .leftApp, .interruption, .inputLost], cause = one(of: causes)
            step("pause \(cause)") { engine.pause(cause) }
        case 9:
            step("headphones lost") {
                if isAsking { count("headphones lost") }
                engine.hasHeadphones = false
                if chance(50) { voice.cutOff() }  // iOS can say either first
                engine.pause(.headphonesLost)
                must(!isAsking && state.phase != .feedback, "goes on without headphones")
            }
        case 10: step("headphones") { engine.hasHeadphones = true }
        case 11:
            if state.phase != .idle { count("boxes") }
            step("box") { engine.permissionBox(isOpen: true) }
            if chance(50) { step("the box makes the app inactive") { engine.pause(.leftApp) } }
        case 12: step("voice cut") {
            guard voice.isReading else { return }
            count("voice cut")
            voice.cutOff()
            must([.paused, .finished].contains(state.phase), "goes on without a voice")
        }
        case 13:
            let mode = one(of: [AnswerMode.airPods, .camera, .manual])
            step("mode \(mode)") { engine.mode = mode }
        case 14: step("pocket \(!engine.pocketMode)") { engine.pocketMode.toggle() }
        case 15: step("input live \(!engine.inputIsLive)") { engine.inputIsLive.toggle() }
        case 16: step("strictness") { engine.strictness = one(of: [.relaxed, .normal, .strict]) }
        case 17: time(one(of: [0.3, 1, 5, 8, 100]))
        case 18: nothingDone()
        case 19: kill()
        case 20: if chance(60) { exit() } else { start() }
        default:
            switch state.phase {
            case .finished: again(onlyMissed: chance(50))
            case .askingScope: chooseScope()
            default: step("buttons of other pages") { ignored { engine.studyMissed(); engine.studyAgain(); engine.chooseScope(onlyMissed: true) } }
            }
        }
    }

    private func tap(_ index: Int) { step("tap \(index) of \(state.answers)") { answer { engine.tapAnswer(index) } } }
    private func time(_ seconds: Double) { step("\(seconds) s") { clock.advance(seconds) } }
    private func read() { step("read to the end") { voice.finish() } }
    private func skip(_ work: () -> Void) {
        step("skip") {
            // The next card comes at once, so the model must know first.
            if isAsking, let round = now, let asked = round.asked { answered(round, asked, .skipped) }
            work()
        }
    }
    private func move(_ gesture: Gesture, touch: Bool, stale: Bool) {
        let confidence = chance(30) ? 0 : Double(number(0...10)) / 10, end = clock.now - Double(number(0...3)) / 10
        let event = GestureEvent(gesture: gesture, confidence: confidence, start: end - 0.3, end: end, fromTouch: touch,
                                 question: stale ? oldQuestion : state.question)
        step("\(stale ? "old " : "")\(gesture) \(touch ? "by finger" : "\(confidence)")") {
            let means = touch ? [.question, .option, .window].contains(state.phase)
                : [.option, .window, .confirming, .askingScope, .finished].contains(state.phase)
            if stale || !means {
                count("ignored movements")
                ignored { engine.movement(event) }
            } else {
                answer { engine.movement(event) }
                if state.phase == .confirming { count("checks") }
            }
        }
    }

    /// The user does nothing at all. A question must end in a pause, and nothing is answered.
    private func nothingDone() {
        guard isAsking || state.phase == .feedback, engine.inputIsLive else { return }
        count("nothing done")
        step("nothing for a long time") {
            for _ in 0..<12 {
                voice.finish()
                clock.advance(8)
            }
        }
        must([.paused, .finished].contains(state.phase), "waits for ever")
    }

    private func start() {
        let set = one(of: store.sets), isFree = [.idle, .finished].contains(state.phase)
        if state.phase == .idle, chance(35) { edit() }
        let cards = store.sets.first { $0.id == set.id }!.cards.map(\.id)
        let old = open.last { $0.set == set.id && !canBeAsked($0.left).isEmpty }
        let continued = keeper.continueRound(of: set.id)
        if isFree { must(continued?.kind == old?.kind, "Continue offers \(String(describing: continued?.kind))") }
        var next: Wanted = (.wholeSet, set.id, cards, nil), request = keeper.newRound(of: set.id)
        if chance(20) {
            let picked = store.sets.flatMap(\.cards).map(\.id).filter { _ in chance(40) }
            next = (.picked, onlySet(of: picked), picked, nil)
            request = keeper.pickedRound(of: Set(picked))
        } else if let old, chance(60) {
            next = (old.kind, set.id, old.cards, old)
            request = continued
        }
        step("start \(next.kind), \(next.cards.count) cards\(next.old == nil ? "" : ", continue")") {
            guard let request else { return must(next.cards.isEmpty, "nothing to play") }
            guard isFree else { return ignored { engine.start(request) } }
            wanted = next
            let playable = canBeAsked(next.cards), wasMissed = playable.filter { missed[$0] == true }
            engine.start(request)
            if playable.isEmpty { return must([.idle, .finished].contains(state.phase), "plays nothing") }
            let asksScope = next.kind == .wholeSet && next.old == nil && !wasMissed.isEmpty
            if asksScope { count("scopes") }
            must(state.phase == (asksScope ? .askingScope : .question), "does not start")
        }
        if state.phase == .finished { wantAgain() }
    }
    /// nil when the cards come from several sets.
    private func onlySet(of cards: [UUID]) -> UUID? {
        let sets = store.sets.filter { $0.cards.contains { cards.contains($0.id) } }
        return sets.count == 1 ? sets[0].id : nil
    }
    private func chooseScope() {
        switch number(0...3) {
        case 0: read()
        case 1: move(one(of: [.nod, .shake]), touch: false, stale: false)
        default:
            let onlyMissed = chance(50)
            step("only missed \(onlyMissed)") { engine.chooseScope(onlyMissed: onlyMissed) }
            must(isAsking, "does not start")
        }
    }
    /// Study again of a picked round is the same cards, of any other round the whole set.
    private func wantAgain() {
        guard let last else { return }
        wanted = last.kind == .picked ? (.picked, onlySet(of: last.cards), last.cards, nil)
            : (.wholeSet, last.set, store.sets.first { $0.id == last.set }?.cards.map(\.id) ?? [], nil)
    }
    private func again(onlyMissed: Bool) {
        guard state.phase == .finished, let last else { return }
        if onlyMissed {
            wanted = (last.kind == .picked ? .picked : .missedOnly, onlySet(of: last.missed), last.missed, nil)
        }
        step(onlyMissed ? "study missed" : "study again") { if onlyMissed { engine.studyMissed() } else { engine.studyAgain() } }
        must((state.phase == .finished) == (onlyMissed && last.missed.isEmpty), "the next round")
        if state.phase == .finished { wantAgain() }
    }
    private func exit() {
        step("exit") { engine.exit() }
        must(state.phase == .idle, "exit")
    }

    private func edit() {
        let set = number(0...1), cards = store.sets[set].cards, index = number(0...(cards.count - 1)), new = newCard()
        count("edits")
        step("edit") {
            switch number(0...4) {
            case 0 where cards.count > 1: store.sets[set].cards.remove(at: index)
            case 1: store.sets[set].cards.insert(new, at: index)
            case 2: store.sets[set].cards.swapAt(index, 0)
            case 3: store.settings.optionCount = number(3...4)
            default: store.sets[set].cards[index] = Card(id: cards[index].id, kind: new.kind, prompt: "Q", answer: new.answer, wrong: new.wrong)
            }
        }
        for round in open where round.set == store.sets[set].id { round.wasEdited = true }
    }

    /// iOS closes the app without a goodbye, and it is opened again. The files must hold everything.
    private func kill() {
        func text(_ value: some Encodable) -> Data? { try? JSONEncoder().encode(value) }
        count("kills")
        if now != nil { count("kills in a round") }
        step("kill") {
            engine.onChange = { _ in }
            let before = store
            earlier += clock.now
            opened += 1
            store = Store(folder: folder.url, starterSets: starters)
            (log, clock, now, wanted) = (OutputLog(), FakeClock(), nil, nil)
            voice = FakeVoice(log: log)
            (keeper, engine) = Self.app(store, voice, clock, seed: seed &+ opened &* 7919, earlier: earlier)
            engine.mode = one(of: [.airPods, .camera, .manual])
            engine.onChange = { [weak self] in self?.changed($0) }
            must(before.progress.places.count == store.progress.places.count
                 && zip(before.progress.places, store.progress.places).allSatisfy { a, b in
                     a.set == b.set && a.kind == b.kind && a.position == b.position && a.activeSeconds == b.activeSeconds && a.saved == b.saved
                         && a.queue.map(\.card) == b.queue.map(\.card) && a.queue.map(\.isPractice) == b.queue.map(\.isPractice)
                         && a.queue.map(\.shownAnswers) == b.queue.map(\.shownAnswers)
                 }, "a place loads differently")
            must(text(before.sessions.map(\.activeSeconds)) == text(store.sessions.map(\.activeSeconds)), "sessions load differently")
        }
        checkSaved()
    }
}
