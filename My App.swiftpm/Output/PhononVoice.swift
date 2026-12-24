import Foundation

/// Every tunable number for the Phonon voice ([P]). 1 is the voice's own speed. Slower and faster keep the pitch.
struct PhononSettings {
    var slow: Float = 0.85
    var normal: Float = 1
    var fast: Float = 1.2
    var option: Float = 0.83  // on top of the speed: an option takes about 20% longer
    var marker = 240          // samples of quiet, 0.01 s, that tell when the sound around them was heard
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
    /// iOS took the sound away. What was playing never comes back.
    var onLost: () -> Void { get set }
    /// False if iOS gives no sound now, such as during a call.
    func start(in ear: Ear, rate: Float) -> Bool
    /// `whenHeard` comes when this piece has been heard, or after stop().
    func add(_ samples: [Float], whenHeard: (@MainActor @Sendable () -> Void)?)
    func stop()
}

/// Reads text aloud with a voice whose sound is made while it plays. Keeps the promises of `Speaking`, as `Speaker` does.
@MainActor
final class PhononVoice: Speaking {
    private final class Reading {}

    var speed = VoiceSpeed.normal
    var isOption = false                          // options are read slower. Counts from the next text on, as `speed`
    var onFirstSound: (_ seconds: Double) -> Void = { _ in }  // from speak() until it was heard
    private let settings = PhononSettings()
    private let maker: any SpeechMaking
    private let player: any PiecePlaying
    private let now = NowReading<Reading>()
    private var work: Task<Void, Never>?

    init(maker: any SpeechMaking, player: any PiecePlaying) {
        self.maker = maker
        self.player = player
        player.onLost = { [weak self] in self?.stop() }
    }

    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void) {
        stop()
        let reading = Reading(), asked = ContinuousClock.now
        var rate = switch speed {
        case .slow: settings.slow
        case .normal: settings.normal
        case .fast: settings.fast
        }
        if isOption { rate *= settings.option }
        now.start(reading, whenDone: whenDone)
        work = Task {
            guard now.isReading(reading) else { return }  // stopped before it began
            // Nothing to say it with, or nothing to say: go on as if it was read, or the session would wait for ever.
            guard text.contains(where: { !$0.isWhitespace }), let pieces = maker.pieces(of: text) else {
                now.end(wasStopped: false)
                return
            }
            guard player.start(in: ear, rate: rate) else { return stop() }  // nobody heard it, so it counts as cut off
            let quiet = [Float](repeating: 0, count: settings.marker)
            var isFirst = true
            do {
                for try await piece in pieces {
                    guard now.isReading(reading) else { return }
                    if isFirst {
                        isFirst = false
                        player.add(quiet) { [self] in
                            guard now.isReading(reading) else { return }
                            onFirstSound((ContinuousClock.now - asked) / .seconds(1))
                        }
                    }
                    player.add(piece, whenHeard: nil)
                }
                guard now.isReading(reading) else { return }  // a cancelled loop ends as if all was made
                player.add(quiet) { [self] in
                    if now.isReading(reading) { now.end(wasStopped: false) }
                }
            } catch {
                if now.isReading(reading) { stop() }
            }
        }
    }

    func stop() {
        // Ended first, so what the player says about it later is ignored.
        guard now.end(wasStopped: true) else { return }
        work?.cancel()
        player.stop()
    }
}
