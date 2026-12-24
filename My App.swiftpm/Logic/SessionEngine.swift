import Foundation

/// Runs a study session (engineering-spec 4.4). This file is its outside: everything it can be told.
/// What happens then is in the files SessionEngineStartAndEnd, -Question, -Answer, -Flashcard and -Pause.
/// Screens read `state` and call the methods here. The rest is not private only because it is split over files.
@MainActor
final class SessionEngine {
    var state = SessionState()
    /// Called after every step, when the state is complete again.
    var onChange: (SessionState) -> Void = { _ in }

    // What the app knows and the engine cannot.
    var hasHeadphones = false  // counts from the next text on
    var strictness = Strictness.normal
    var voiceSpeed: VoiceSpeed { get { voice.speed } set { voice.speed = newValue } }
    var mode = AnswerMode.manual { didSet { if mode != oldValue { act { self.modeChanged() } } } }
    /// False while the chosen input cannot feel anything yet, such as a camera that is off. The 8 s wait for it.
    var inputIsLive = true { didSet { if inputIsLive != oldValue { act { self.inputChanged() } } } }
    var pocketMode = false { didSet { if !pocketMode, oldValue { act { self.endPocketOffer() } } } }

    let voice: any Speaking, sounds: any SoundPlaying, vibration: any Vibrating
    let clock: any SessionClock, keeper: any SessionKeeping
    var picker: any CardPicking
    let settings: SessionSettings
    let speech: (listener: any Listening, matcher: any SpeechMatching)?  // nil: no microphone

    // What is going on inside.
    var request: RoundRequest?           // waits for the scope
    var round: SessionRound?
    var textNumber = 0                   // of the text being read. A report about another one is old
    var timer: (any SessionTimer)?       // there is never more than one
    var waitsForAnswer = false           // the 8 s run, or would if the input was live
    var silences = 0                     // of this question
    var countsSince: TimeInterval?       // when a movement could first count for this question
    var secondsToConfirm = 0.0
    // Of the flashcard that listens.
    var listeningNumber = 0              // like textNumber. A report about another one is old
    var listeningSince: TimeInterval = 0
    var lastMatch: SpeechMatch?          // of the text so far
    var lastHeard: TimeInterval = 0      // when that text came
    enum SpeechBox { case notYet, open, closed }
    var speechBox = SpeechBox.notYet     // the question of iOS for the microphone

    var goesOnWithScope = false          // after a pause or a permission box: ask it again, else on with the cards
    private var steps: [() -> Void] = []
    private var isActing = false

    init(voice: any Speaking, sounds: any SoundPlaying, vibration: any Vibrating, clock: any SessionClock,
         picker: any CardPicking, keeper: any SessionKeeping, settings: SessionSettings = SessionSettings(),
         speech: (listener: any Listening, matcher: any SpeechMatching)? = nil) {
        self.voice = voice
        self.sounds = sounds
        self.vibration = vibration
        self.clock = clock
        self.picker = picker
        self.keeper = keeper
        self.settings = settings
        self.speech = speech
    }

    /// One thing at a time, and the rest wait in line. Every change goes through here, so a step is never cut in half by the next.
    /// The screen hears about it when the line is empty.
    func act(_ step: @escaping () -> Void) {
        steps.append(step)
        guard !isActing else { return }
        isActing = true
        while !steps.isEmpty { steps.removeFirst()() }
        isActing = false
        onChange(state)
    }

    // MARK: Rounds

    /// Only when no round is being played. If there is nothing to play, no question comes and nothing is saved.
    func start(_ request: RoundRequest) { act { self.begin(request) } }
    func chooseScope(onlyMissed: Bool) { act { self.beginAfterScope(onlyMissed: onlyMissed) } }
    func studyMissed() { act { self.nextRound(onlyMissed: true) } }
    func studyAgain() { act { self.nextRound(onlyMissed: false) } }
    /// Exit and Done. Also closes the question about the scope.
    func exit() { act { self.leave() } }

    // MARK: Answers

    func movement(_ event: GestureEvent) { act { self.read(event) } }
    func tapAnswer(_ answer: Int) { act { self.tapped(answer) } }
    func confirm(_ yes: Bool) { act { self.confirmed(yes) } }
    func skip() { act { self.skipCard() } }
    /// Flashcard: a tap turns the card. Before speaking it also counts as skipped, and after a word it ends listening.
    /// Without a microphone it only turns the card.
    func tapCard() { act { self.tappedCard() } }
    /// Flashcard without a microphone: Knew it and Missed it.
    func answerMyself(knewIt: Bool) { act { self.answeredMyself(knewIt: knewIt) } }

    // MARK: Pausing

    func pause(_ cause: PauseCause) { act { self.stopFor(cause) } }
    /// The back arrow.
    func back() { pause(.back) }
    /// Keep going and Keep studying.
    func resume() { act { self.goOn() } }
    /// Call it before the app makes iOS ask for a permission, and again when the user has answered.
    func permissionBox(isOpen: Bool) { act { if isOpen { self.waitForBox() } else { self.boxClosed() } } }

    /// 1: pause, or go on when paused. 2: skip. 3: repeat.
    func stemPress(_ times: Int) {
        act {
            switch (times, self.state.phase) {
            case (_, .askingScope): break  // only its two buttons
            case (1, .paused): self.goOn()
            case (1, .finished): break
            case (1, _): self.stopFor(.stemPress)
            case (2, _): self.skipCard()
            case (3, _): self.repeatCard()
            default: break
            }
        }
    }

    // MARK: Tools for the other files

    /// Reads a text. `then` runs only if it was read to its end and nothing else began.
    func say(_ text: String, in ear: Ear, then: @escaping () -> Void) {
        textNumber += 1
        let number = textNumber
        voice.speak(text, in: ear) { [weak self] wasStopped in
            guard let self, number == self.textNumber else { return }
            // Not stopped by us, so by iOS: a call, Siri, lost headphones. It was not heard, so nothing may follow from it.
            self.act { if wasStopped { self.stopFor(.voiceCut) } else { then() } }
        }
    }

    func after(_ seconds: Double, _ then: @escaping () -> Void) {
        timer?.cancel()
        timer = clock.after(seconds) { [weak self] in self?.act(then) }
    }

    /// Stops the microphone, the voice and the timer. What they would have started does not happen.
    func hush() {
        closeMicrophone()
        textNumber += 1
        voice.stop()
        timer?.cancel()
        timer = nil
        waitsForAnswer = false
    }

    func save(_ event: SessionEvent) {
        if let round { keeper.keep(round.snapshot(at: clock.now), because: event) }
    }
}
