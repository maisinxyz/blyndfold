import Testing
@testable import Logic

/// What `Speaking` promises, kept by the voice whose sound is made while it plays.
@MainActor
struct PhononVoiceTests {
    /// Too long to be collected first, so its pieces are played as they come.
    private static let long = "Which part of a cell releases most of the energy from food?"
    private struct Broken: Error {}

    private final class Heard { var reports: [String] = [] }
    private let maker = FakeMaker(), player = FakePlayer(), heard = Heard()
    private let voice: PhononVoice

    init() { voice = PhononVoice(maker: maker, player: player) }

    private func speak(_ text: String, in ear: Ear = .both) {
        voice.speak(text, in: ear) { [heard] in heard.reports.append("\(text) \($0 ? "stopped" : "finished")") }
    }

    @Test func finishesOnceAndOnlyWhenTheLastPieceWasHeard() async {
        speak(Self.long)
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
        #expect(heard.reports == ["\(Self.long) finished"])
    }

    @Test func stopReportsOnceAndNeverBeforeItReturns() async {
        speak(Self.long)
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
        #expect(heard.reports == ["\(Self.long) stopped"])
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
        #expect(voice.couldNotRead)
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
        player.onLost(true)
        player.onLost(true)
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test func speedAndEarReachThePlayer() async {
        for speed in [VoiceSpeed.slow, .normal, .fast] {
            voice.speed = speed
            speak("A", in: .left)
            await settle()
        }
        let settings = PhononSettings()
        #expect(player.starts.map(\.rate) == [settings.slow, 1, settings.fast])
        #expect(player.starts.allSatisfy { $0.ear == .left })
    }

    @Test func theFirstSoundIsReportedOncePerText() async {
        var seconds: [Double] = []
        voice.onFirstSound = { seconds.append($0) }
        speak(Self.long)
        await settle()
        maker.making?.yield([1])
        await settle()
        player.hear()
        maker.making?.yield([2])
        await settle()
        player.hear()
        #expect(seconds.count == 1)
        speak(Self.long + " B")
        await settle()
        maker.making?.yield([1])
        await settle()
        voice.stop()  // before it was heard
        #expect(seconds.count == 1)
    }

    @Test func aShortTextIsPlayedAtOnceWhenAllOfItIsMadeAndAsLoudAsAQuestion() async throws {
        speak("a plant,")
        await settle()
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        await settle()
        #expect(player.added.isEmpty)
        maker.making?.finish()
        await settle()
        #expect(player.added.map(\.count) == [240, 1920, 240])
        #expect(abs(try #require(player.added[1].first) - PhononSettings().level) < 0.001)
        player.hear()
        await settle()
        #expect(heard.reports == ["a plant, finished"])
    }

    @Test func stoppedWhileAShortTextIsMadeItEndsOnceAndNeverPlays() async {
        speak("a plant,")
        await settle()
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        await settle()
        voice.stop()
        maker.making?.finish()
        await settle()
        voice.stop()
        await settle()
        #expect(heard.reports == ["a plant, stopped"])
        #expect(player.added.isEmpty)
    }
}
