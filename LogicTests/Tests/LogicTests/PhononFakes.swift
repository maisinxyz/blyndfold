@testable import Logic

// Stand-ins for the voice model and the player of the Phonon voice.

/// Makes nothing by itself: the test sends the pieces.
@MainActor
final class FakeMaker: SpeechMaking {
    var isLoaded = true
    var voice = "Zoey"
    var texts: [String] = []
    var temperatures: [Float?] = []  // of the same texts
    var dropped: [String] = []  // their making ended before all was made. Known after settle()
    var makings: [AsyncThrowingStream<[Float], any Error>.Continuation] = []  // of all texts
    var making: AsyncThrowingStream<[Float], any Error>.Continuation? { makings.last }
    var ended = 0  // makings that are over: all was made, or dropped
    func pieces(of text: String, temperature: Float?) -> AsyncThrowingStream<[Float], any Error>? {
        guard isLoaded else { return nil }
        texts.append(text)
        temperatures.append(temperature)
        return AsyncThrowingStream {
            makings.append($0)
            $0.onTermination = { [weak self] end in
                Task { @MainActor in
                    self?.ended += 1
                    if case .cancelled = end { self?.dropped.append(text) }
                }
            }
        }
    }
}

/// Remembers what it must play. `hear()` is the moment all of that was heard.
@MainActor
final class FakePlayer: PiecePlaying {
    var onLost: (Bool) -> Void = { _ in }
    var canStart = true
    var starts: [(ear: Ear, rate: Float)] = []
    var added: [[Float]] = []
    var stops = 0, rests = 0
    private var waiting: [@MainActor @Sendable () -> Void] = []

    func start(in ear: Ear, rate: Float) -> Bool {
        starts.append((ear, rate))
        return canStart
    }
    func add(_ samples: [Float], whenHeard: (@MainActor @Sendable () -> Void)?) {
        added.append(samples)
        if let whenHeard { waiting.append(whenHeard) }
    }
    func hear() {
        let all = waiting
        waiting = []
        all.forEach { $0() }
    }
    /// As AVAudioPlayerNode: whoever still waits is called too.
    func stop() { stops += 1; hear() }
    func rest() { rests += 1 }
}

/// Lets every report and every piece that waits come in.
@MainActor
func settle() async { for _ in 0..<200 { await Task.yield() } }
