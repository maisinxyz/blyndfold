import Foundation
@testable import Logic

// Stand-ins for the clock, the voice, the sounds, the card picker and the saving. No test waits for real seconds.

/// Everything the user would hear, in order.
@MainActor
final class OutputLog { var lines: [String] = [] }

@MainActor
final class FakeClock: SessionClock {
    final class Timer: SessionTimer {
        let time: TimeInterval, action: () -> Void
        var isOver = false
        init(time: TimeInterval, action: @escaping () -> Void) { self.time = time; self.action = action }
        func cancel() { isOver = true }
    }
    private(set) var now: TimeInterval = 100
    private var timers: [Timer] = []
    var running: Int { timers.filter { !$0.isOver }.count }

    func after(_ seconds: TimeInterval, _ action: @escaping () -> Void) -> any SessionTimer {
        timers.append(Timer(time: now + seconds, action: action))
        return timers[timers.count - 1]
    }
    func advance(_ seconds: TimeInterval) {
        let end = now + seconds
        while let next = timers.filter({ !$0.isOver && $0.time <= end + 1e-9 }).min(by: { $0.time < $1.time }) {
            now = max(now, next.time)
            next.isOver = true
            next.action()
        }
        now = end
    }
}

@MainActor
final class FakeVoice: Speaking {
    let log: OutputLog
    var speed = VoiceSpeed.normal
    private var reading: ((Bool) -> Void)?
    private var late: [(Bool) -> Void] = []
    private var next: (text: String, pause: Double)?
    var inARow: [String] = []  // the texts that were still prepared when they were read, and the pause before them
    init(log: OutputLog) { self.log = log }
    var isReading: Bool { reading != nil }
    var onSpeak: () -> Void = {}  // for a bench that also listens

    func speak(_ text: String, in ear: Ear, whenDone: @escaping (Bool) -> Void) {
        onSpeak()
        if isReading { stop() }
        if let next, next.text == text { inARow.append("\(next.pause) \(text)") }
        next = nil
        reading = whenDone
        log.lines.append("say \(text)" + (ear == .both ? "" : " (\(ear))"))
    }
    func prepare(_ text: String, pause: Double) { if isReading { next = (text, pause) } }
    func stop() {
        next = nil
        if let reading { late.append(reading) }
        reading = nil
    }
    /// The reports of texts that were cut off come in now, long after they stopped.
    func deliverLate() {
        let old = late
        late = []
        old.forEach { $0(true) }
    }
    /// The text was read to its end. Late reports always come in first, so every test also checks that they do nothing.
    func finish() {
        deliverLate()
        let done = reading
        reading = nil
        done?(false)
    }
    /// iOS cuts the voice off.
    func cutOff() {
        stop()
        deliverLate()
    }
}

@MainActor
final class FakeSounds: SoundPlaying {
    let log: OutputLog
    var calls: [String] = []  // also the stops, which nobody hears
    var lengths: [String: Double] = [:]  // by file. One that is not in here is a missing sound
    init(log: OutputLog) { self.log = log }
    func play(_ sound: Sound) {
        log.lines.append("\(sound)")
        calls.append("\(sound)")
    }
    func length(of sound: Sound) -> Double { lengths[sound.file] ?? 0 }
    func stop() { calls.append("stop") }
}

@MainActor
final class FakeVibration: Vibrating {
    var isOn = true
    var felt: [String] = []
    func right(inARow: Int) { felt.append("right \(inARow)") }
    func wrong() { felt.append("wrong") }
    func stop() { felt.append("stop") }
}

/// For the real card picker: the same start gives the same order.
struct RepeatingRandom: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state ^ (state >> 32)
    }
}

/// Keeps the order of the cards. Practice comes back after `practiceAfter` other cards, or never when it is nil.
struct FakePicker: CardPicking {
    var practiceAfter: Int?
    var difficulties = Difficulties()  // what afterAnswer was given
    final class Difficulties { var seen: [[UUID: Double]] = [] }
    var repair: (Place) -> Place = { $0 }

    /// The right answer of a multiple choice card is the second one, of a this or that card the right-hand one.
    static func entry(_ card: Card) -> QueuedCard {
        let shown: [String] = switch card.kind {
        case .multipleChoice: ["A", "B", "C"]
        case .thisOrThat: ["L", "R"]
        case .trueFalse: ["true", "false"]
        case .flashcard: []
        }
        return QueuedCard(card: card.id, isPractice: false, shownAnswers: shown, termFirst: true)
    }
    mutating func queue(for cards: [Card], inSetOrder: Bool, difficulty: [UUID: Double], optionCount: Int) -> [QueuedCard] {
        cards.map(Self.entry)
    }
    mutating func afterAnswer(_ result: Logic.Result, at position: Int, in queue: [QueuedCard], difficulty: [UUID: Double]) -> [QueuedCard] {
        difficulties.seen.append(difficulty)
        let turn = queue[position]
        var new = queue.enumerated().filter { $0.offset <= position || $0.element.card != turn.card }.map(\.element)
        if result != .right, let practiceAfter, position + 1 + practiceAfter <= new.count {
            var practice = turn
            practice.isPractice = true
            new.insert(practice, at: position + 1 + practiceAfter)
        }
        return new
    }
    mutating func repaired(_ place: Place, cards: [Card], difficulty: [UUID: Double], optionCount: Int) -> Place { repair(place) }
}

@MainActor
final class FakeKeeper: SessionKeeping {
    var events: [String] = []
    var rounds: [RoundSnapshot] = []
    var next: RoundRequest?
    var askedForMissed: [Bool] = []

    func keep(_ round: RoundSnapshot, because event: SessionEvent) {
        rounds.append(round)
        switch event {
        case .answered(let answer): events.append("\(answer.result)")
        default: events.append("\(event)")
        }
    }
    func nextRound(after round: RoundSnapshot, onlyMissed: Bool) -> RoundRequest? {
        askedForMissed.append(onlyMissed)
        return next
    }
}

/// An engine with fakes around it, and short ways to play it.
@MainActor
final class Bench {
    let log = OutputLog(), clock = FakeClock(), vibration = FakeVibration(), keeper = FakeKeeper()
    let voice: FakeVoice, sounds: FakeSounds, engine: SessionEngine
    let listener: FakeListener, matcher = FakeMatcher()  // only the engine of a bench with `access` knows them
    var state: SessionState { engine.state }
    var last: RoundSnapshot { keeper.rounds[keeper.rounds.count - 1] }

    /// `access` nil: an engine that was made without a microphone.
    init(picker: any CardPicking = FakePicker(), access: ListeningAccess? = nil) {
        voice = FakeVoice(log: log)
        sounds = FakeSounds(log: log)
        listener = FakeListener(log: log, voice: voice, access: access ?? .no)
        engine = SessionEngine(voice: voice, sounds: sounds, vibration: vibration, clock: clock,
                               picker: picker, keeper: keeper, speech: access == nil ? nil : (listener, matcher))
        engine.hasHeadphones = true
    }

    /// Right answers: B, true, R.
    static func card(_ kind: CardKind, _ number: Int) -> Card {
        switch kind {
        case .multipleChoice: Card(id: UUID(), kind: kind, prompt: "Q\(number)", answer: "B", wrong: ["A", "C", "D"])
        case .trueFalse: Card(id: UUID(), kind: kind, prompt: "Q\(number)", answer: "true", wrong: [])
        case .thisOrThat: Card(id: UUID(), kind: kind, prompt: "Q\(number)", answer: "R", wrong: ["L"])
        case .flashcard: Card(id: UUID(), kind: kind, prompt: "Q\(number)", answer: "meaning", wrong: [])
        }
    }
    static func cards(_ kinds: CardKind...) -> [Card] { kinds.enumerated().map { card($1, $0 + 1) } }
    static func request(_ cards: [Card], kind: RoundKind = .wholeSet, missed: Set<UUID> = [], place: Place? = nil) -> RoundRequest {
        RoundRequest(set: UUID(), name: "Biology", kind: kind, cards: cards, missed: missed, inSetOrder: true,
                     difficulty: [:], optionCount: 3, place: place)
    }
    func start(_ kinds: CardKind...) { engine.start(Self.request(kinds.enumerated().map { Self.card($1, $0 + 1) })) }

    /// Plays the card that just started until this state.
    func play(to phase: SessionPhase) {
        guard phase != .question, let kind = state.card?.kind else { return }
        voice.finish()
        if kind == .trueFalse { clock.advance(1) }
        guard phase != .option else { return }
        if kind == .thisOrThat { voice.finish() }
        if kind != .trueFalse { voice.finish() }
        switch phase {
        case .confirming: head(kind == .thisOrThat ? .leanRight : .nod, confidence: 0.1)
        case .feedback: engine.tapAnswer(0)
        case .paused: engine.pause(.button)
        default: break
        }
    }
    /// A card that stands in this state, with a card before it (answered right) and one after it.
    func stand(_ kind: CardKind, in phase: SessionPhase) {
        start(.trueFalse, kind, .trueFalse)
        engine.tapAnswer(0)
        clock.advance(1.1)
        play(to: phase)
    }

    func head(_ gesture: Gesture, confidence: Double = 1, question: UUID? = nil, end: TimeInterval? = nil) {
        send(gesture, confidence, touch: false, question, end)
    }
    func finger(_ gesture: Gesture) { send(gesture, 0, touch: true, nil, nil) }
    private func send(_ gesture: Gesture, _ confidence: Double, touch: Bool, _ question: UUID?, _ end: TimeInterval?) {
        let end = end ?? clock.now
        engine.movement(GestureEvent(gesture: gesture, confidence: confidence, start: end - 0.3, end: end,
                                     fromTouch: touch, question: question ?? state.question))
    }

    /// What is heard because of this, and the state after it. Such as "gotIt, say B > option".
    func after(_ step: () -> Void) -> String {
        log.lines = []
        step()
        return log.lines.joined(separator: ", ") + " > \(state.phase)"
    }
}
