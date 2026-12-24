import Testing
@testable import Logic

/// What `Speaking` promises, kept by the voice whose sound is made while it plays.
@MainActor
struct PhononVoiceTests {
    private struct Broken: Error {}

    /// Makes nothing by itself: the test sends the pieces.
    private final class Maker: SpeechMaking {
        var isLoaded = true
        var texts: [String] = []
        var making: AsyncThrowingStream<[Float], any Error>.Continuation?
        func pieces(of text: String) -> AsyncThrowingStream<[Float], any Error>? {
            guard isLoaded else { return nil }
            texts.append(text)
            return AsyncThrowingStream { making = $0 }
        }
    }

    /// Remembers what it must play. `hear()` is the moment all of that was heard.
    private final class Player: PiecePlaying {
        var onLost: () -> Void = {}
        var canStart = true
        var starts: [(ear: Ear, rate: Float)] = []
        var added: [[Float]] = []
        var stops = 0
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
    }

    private final class Heard { var reports: [String] = [] }
    private let maker = Maker(), player = Player(), heard = Heard()
    private let voice: PhononVoice

    init() { voice = PhononVoice(maker: maker, player: player) }

    private func settle() async { for _ in 0..<200 { await Task.yield() } }
    private func speak(_ text: String, in ear: Ear = .both) {
        voice.speak(text, in: ear) { [heard] in heard.reports.append("\(text) \($0 ? "stopped" : "finished")") }
    }

    @Test func finishesOnceAndOnlyWhenTheLastPieceWasHeard() async {
        speak("A")
        await settle()
        maker.making?.yield([1])
        maker.making?.yield([2])
        await settle()
        player.hear()
        await settle()
        #expect(player.added.suffix(2) == [[1], [2]])
        #expect(heard.reports == [])  // everything so far was heard, but more can come
        maker.making?.finish()
        await settle()
        #expect(heard.reports == [])
        player.hear()
        #expect(heard.reports == [])
        await settle()
        voice.stop()
        await settle()
        #expect(heard.reports == ["A finished"])
    }

    @Test func stopReportsOnceAndNeverBeforeItReturns() async {
        speak("A")
        await settle()
        maker.making?.yield([1])
        await settle()
        var isStillMaking = true
        maker.making?.onTermination = { _ in Task { @MainActor in isStillMaking = false } }
        voice.stop()
        voice.stop()
        #expect(heard.reports == [])
        #expect(player.stops == 1)
        await settle()
        #expect(heard.reports == ["A stopped"])
        #expect(!isStillMaking)
        let count = player.added.count
        maker.making?.yield([2])
        await settle()
        #expect(player.added.count == count)
    }

    @Test func stoppedBeforeItBeganItNeverPlays() async {
        speak("A")
        voice.stop()
        #expect(heard.reports == [])
        await settle()
        #expect(heard.reports == ["A stopped"])
        #expect(maker.texts == [])
        #expect(player.starts.isEmpty)
    }

    @Test func aNewTextStopsTheOneBefore() async {
        speak("A")
        await settle()
        maker.making?.yield([1])
        await settle()
        speak("B")
        await settle()
        #expect(heard.reports == ["A stopped"])
        maker.making?.yield([2])
        maker.making?.finish()
        await settle()
        player.hear()
        await settle()
        #expect(heard.reports == ["A stopped", "B finished"])
    }

    @Test func withoutAModelItGoesOnAsIfItWasRead() async {
        maker.isLoaded = false
        speak("A")
        #expect(heard.reports == [])
        await settle()
        #expect(heard.reports == ["A finished"])
        #expect(player.starts.isEmpty)
    }

    @Test func aBlankTextCountsAsRead() async {
        speak(" \n")
        await settle()
        #expect(heard.reports == [" \n finished"])
        #expect(maker.texts == [])
    }

    @Test func countsAsCutOffWhenIOSGivesNoSound() async {
        player.canStart = false
        speak("A")
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test func countsAsCutOffWhenTheModelFailsHalfway() async {
        speak("A")
        await settle()
        maker.making?.yield([1])
        maker.making?.finish(throwing: Broken())
        await settle()
        #expect(heard.reports == ["A stopped"])
        #expect(player.stops == 1)
    }

    @Test func countsAsCutOffWhenIOSTakesTheSoundAway() async {
        speak("A")
        await settle()
        player.onLost()
        player.onLost()
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test func speedOptionsAndEarReachThePlayer() async {
        for (speed, isOption) in [(VoiceSpeed.slow, false), (.normal, false), (.fast, false), (.normal, true)] {
            voice.speed = speed
            voice.isOption = isOption
            speak("A", in: .left)
            await settle()
        }
        let settings = PhononSettings()
        #expect(player.starts.map(\.rate) == [settings.slow, 1, settings.fast, settings.option])
        #expect(player.starts.allSatisfy { $0.ear == .left })
    }

    @Test func theFirstSoundIsReportedOncePerText() async {
        var seconds: [Double] = []
        voice.onFirstSound = { seconds.append($0) }
        speak("A")
        await settle()
        maker.making?.yield([1])
        await settle()
        player.hear()
        maker.making?.yield([2])
        await settle()
        player.hear()
        #expect(seconds.count == 1)
        speak("B")
        await settle()
        maker.making?.yield([1])
        await settle()
        voice.stop()  // before it was heard
        #expect(seconds.count == 1)
    }
}
