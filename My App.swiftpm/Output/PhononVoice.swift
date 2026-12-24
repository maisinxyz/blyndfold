import Foundation

/// Every tunable number for the Phonon voice ([P]). 1 is the voice's own speed. Slower and faster keep the pitch.
struct PhononSettings {
    var slow: Float = 0.85
    var normal: Float = 1
    var fast: Float = 1.2
    var overlap: Float = 32   // of the time stretch, for slow and fast. Apple's own 8 makes this voice fuzzy
    var marker = 240          // samples of quiet, 0.01 s, that tell when the sound around them was heard
    var longestWait = 4.0     // seconds for the first sound, and for each next piece. Then the model hangs, and Apple's voice reads
    var restAfter = 30.0      // seconds without a text until the player rests. Longer than the 8 s of silence in a session

    // Short texts are made equally loud. For that all of it must be made first, about 0.1 s for each second of speech.
    var shortText = 30        // letters. Every answer of the starter sets is shorter, also with "Right: " before it
    var level: Float = 0.095  // the usual level of a question, measured: the same for Zoey, Toby and Easton within 0.6 dB
    var loudest: Float = 0.9  // no sample gets higher, or it would crack
    var part = 480            // samples, 0.02 s. The level is measured in parts this long
    var speaking: Float = 0.1 // a part counts as speaking above this share of the loudest part
    var silence: Float = 0.003  // if the loudest part is below this, nobody speaks
}

/// Turns text into sound, piece by piece. A protocol, so a fake can stand in during tests.
@MainActor
protocol SpeechMaking: AnyObject {
    /// Nil if there is no voice to say it with. Making starts at once and ends when the reading task is cancelled.
    func pieces(of text: String) -> AsyncThrowingStream<[Float], any Error>?
}

/// Plays pieces one after the other. A protocol, so a fake can stand in during tests.
@MainActor
protocol PiecePlaying: AnyObject {
    /// What was playing never comes back. True if iOS took the sound away, such as for a call or lost headphones.
    /// False if there is still a way to be heard, such as when other headphones were connected.
    var onLost: (_ isCutOff: Bool) -> Void { get set }
    /// False if iOS gives no sound now, such as during a call.
    func start(in ear: Ear, rate: Float) -> Bool
    /// `whenHeard` comes when this piece has been heard, or after stop().
    func add(_ samples: [Float], whenHeard: (@MainActor @Sendable () -> Void)?)
    func stop()
    /// Lets go of all that costs battery. The next start() works as always, only a little slower.
    func rest()
}

/// Reads text aloud with a voice whose sound is made while it plays. Keeps the promises of `Speaking`, as `Speaker` does.
@MainActor
final class PhononVoice: Speaking {
    private final class Reading {}

    var speed = VoiceSpeed.normal
    var onFirstSound: (_ seconds: Double) -> Void = { _ in }  // from speak() until it was heard
    /// About the last text: the voice failed, so another one can still read it. Not when it was stopped or iOS took the sound away.
    private(set) var couldNotRead = false
    private let settings = PhononSettings()
    private let maker: any SpeechMaking
    private let player: any PiecePlaying
    private let now = NowReading<Reading>()
    private let clock: any SessionClock
    private var work: Task<Void, Never>?
    private var timer: (any SessionTimer)?  // while it reads: the model hangs. After that: the player can rest

    init(maker: any SpeechMaking, player: any PiecePlaying, clock: (any SessionClock)? = nil) {
        self.maker = maker
        self.player = player
        self.clock = clock ?? LiveClock()
        player.onLost = { [weak self] in self?.cutOff(couldNotRead: !$0) }
    }

    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void) {
        stop()
        let reading = Reading(), asked = ContinuousClock.now
        let rate = switch speed {
        case .slow: settings.slow
        case .normal: settings.normal
        case .fast: settings.fast
        }
        couldNotRead = false
        timer?.cancel()
        now.start(reading, whenDone: whenDone)
        work = Task {
            guard now.isReading(reading) else { return }  // stopped before it began
            // Nothing to say it with, or nothing to say: go on as if it was read, or the session would wait for ever.
            let isBlank = !text.contains { !$0.isWhitespace }
            guard !isBlank, let pieces = maker.pieces(of: text) else {
                couldNotRead = !isBlank
                end(wasStopped: false)
                return
            }
            guard player.start(in: ear, rate: rate) else { return cutOff(couldNotRead: true) }  // nobody heard it, so it counts as cut off
            giveUpLater()
            let quiet = [Float](repeating: 0, count: settings.marker)
            let isShort = text.count <= settings.shortText
            var whole: [Float] = []  // of a short text
            var isFirst = true
            @MainActor func play(_ piece: [Float]) {
                if isFirst {
                    isFirst = false
                    player.add(quiet) { [self] in
                        guard now.isReading(reading) else { return }
                        onFirstSound((ContinuousClock.now - asked) / .seconds(1))
                    }
                }
                player.add(piece, whenHeard: nil)
            }
            do {
                for try await piece in pieces {
                    guard now.isReading(reading) else { return }
                    if isShort { whole += piece } else {
                        play(piece)
                        giveUpLater()
                    }
                }
                guard now.isReading(reading) else { return }  // a cancelled loop ends as if all was made
                timer?.cancel()  // from here on it only plays, and that can take long
                if !whole.isEmpty { play(Loudness.even(whole, settings)) }
                guard !isFirst else { return cutOff(couldNotRead: true) }  // it made no sound at all
                player.add(quiet) { [self] in
                    if now.isReading(reading) { end(wasStopped: false) }
                }
            } catch {
                if now.isReading(reading) { cutOff(couldNotRead: true) }
            }
        }
    }

    func stop() { cutOff(couldNotRead: false) }

    private func cutOff(couldNotRead: Bool) {
        // Ended first, so what the player says about it later is ignored.
        guard end(wasStopped: true) else { return }
        self.couldNotRead = couldNotRead
        work?.cancel()
        player.stop()
    }

    /// The first sound, or the next piece, must come before this ends.
    private func giveUpLater() {
        timer?.cancel()
        timer = clock.after(settings.longestWait) { [weak self] in self?.cutOff(couldNotRead: true) }
    }

    /// Every text ends here, so the player always gets its rest.
    @discardableResult
    private func end(wasStopped: Bool) -> Bool {
        guard now.end(wasStopped: wasStopped) else { return false }
        timer?.cancel()
        timer = clock.after(settings.restAfter) { [weak self] in self?.player.rest() }
        return true
    }
}
