import Combine
import Foundation
import Observation

/// Makes the parts of a session once and connects them. Screens read it and call `engine`. It decides nothing itself.
@MainActor @Observable
final class SessionModel {
    private(set) var state = SessionState()
    private(set) var problems: [String] = []  // about the files, in words for the user
    private(set) var message: String?         // why a set did not start
    var read: GestureEvent?                   // the movement whose label shows now
    private(set) var history = ""             // every label since the question screen opened, for the drag tests

    let engine: SessionEngine
    let source = ManualSource()
    let phonon: PhononModel  // shortcut: the voice test page reads it, make it private when that page goes
    private let store: Store
    private let keeper: SessionKeeper
    @ObservationIgnored private var watching: Set<AnyCancellable> = []

    /// Fails when the starter sets cannot be read. Then nothing is made, so an empty list can never be saved.
    init() throws {
        let sets = try StarterSets.load(from: AppFiles.url("starter-sets", ext: "json"))
        store = Store(folder: .applicationSupportDirectory, starterSets: sets)
        keeper = SessionKeeper(store: store, date: { Date() }, calendar: { .current })
        let haptics = Haptics()
        haptics.isOn = store.settings.vibration
        phonon = PhononModel(voice: store.settings.phononVoice)
        phonon.load()  // goes on by itself, the start does not wait for it
        let voice = SessionVoice(apple: Speaker(), phonon: PhononVoice(maker: phonon, player: PiecePlayer()))
        engine = SessionEngine(voice: voice, sounds: SoundPlayer(), vibration: haptics, clock: LiveClock(),
                               picker: CardPicker(), keeper: KeeperSwitch(real: keeper),
                               speech: (SpeechListener(), SpeechMatcher(knowledge: AppleWords())))
        // shortcut: read once, when the app opens. Module 9 builds Settings, then a change there must come here too.
        engine.mode = store.settings.answerWith ?? .manual
        engine.strictness = store.settings.strictness
        engine.voiceSpeed = store.settings.voiceSpeed
        engine.hasHeadphones = AudioSession.hasHeadphones
        problems = store.problems.map(\.text)

        engine.onChange = { [weak self] in self?.show($0) }
        source.onMovement = { [weak self] in self?.moved($0) }
        AudioSession.causes.sink { [weak self] in self?.engine.pause($0) }.store(in: &watching)
        AudioSession.routeChanges.sink { [weak self] in self?.engine.hasHeadphones = AudioSession.hasHeadphones }.store(in: &watching)
    }

    // MARK: Start

    /// Every set, with the words for its button.
    var starts: [(set: StudySet, words: String)] {
        store.sets.map { ($0, request(for: $0.id)?.startWords ?? "Nothing to study yet") }
    }

    func start(_ set: UUID) { play(request(for: set)) }
    /// shortcut: goes when real flashcards can be made, with KeeperSwitch.
    func startTestFlashcards() { play(TestFlashcards.round()) }

    private func play(_ request: RoundRequest?) {
        if let request {
            // Every card that can come is in here, also for the rounds after this one. So it is set once, before the first
            // text, and changes nothing between the voice and the microphone.
            if request.cards.contains(where: { $0.kind == .flashcard }) {
                AudioSession.recordsToo = true
                Task.detached { AppleWords.load() }
            }
            engine.start(request)
        }
        // Also when the engine found nothing in it that can be asked.
        message = state.phase == .idle ? "There is nothing to study in this set yet." : nil
    }

    private func request(for set: UUID) -> RoundRequest? { keeper.continueRound(of: set) ?? keeper.newRound(of: set) }

    // MARK: The numbers

    var numbers: Numbers { Numbers(sessions: store.sessions, sets: store.sets, now: Date(), calendar: .current) }

    func resetStats() {
        store.resetStats()
        problems = store.problems.map(\.text)
    }

    // MARK: What comes in

    private func show(_ new: SessionState) {
        if new.question != state.question { source.setUp(for: new.kind, question: new.question) }
        state = new
        // The user left the round, or it never began. Not at Set finished: its sound still plays, and the next round can follow.
        if new.phase == .idle, AudioSession.recordsToo { AudioSession.recordsToo = false }
        problems = store.problems.map(\.text)
    }

    private func moved(_ event: GestureEvent) {
        if state.counts(event) {  // or a label would show for a movement that did nothing, such as during the feedback
            read = event
            history += "," + event.gesture.label
        }
        engine.movement(event)
    }

    /// The question screen is gone. A finger that was on the head, or a label, must not come back with the next one.
    func putHeadAway() {
        source.cancel()
        read = nil
        history = ""
    }
}
