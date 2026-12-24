import Testing
@testable import Logic

/// The voice of a session keeps the promises of `Speaking`, whoever reads and also when that changes halfway.
@MainActor
struct SessionVoiceTests {
    private struct Broken: Error {}
    private final class Heard { var reports: [String] = [] }
    private let maker = FakeMaker(), player = FakePlayer(), clock = FakeClock(), log = OutputLog(), heard = Heard()
    private let apple: FakeVoice, voice: SessionVoice

    init() {
        apple = FakeVoice(log: log)
        voice = SessionVoice(apple: apple, phonon: PhononVoice(maker: maker, player: player, clock: clock))
        voice.usesPhonon = true
    }

    private func speak(_ text: String, in ear: Ear = .both) async {
        voice.speak(text, in: ear) { [heard] in heard.reports.append("\(text) \($0 ? "stopped" : "finished")") }
        #expect(!heard.reports.contains { $0.hasPrefix(text) })
        await settle()
    }
    /// Phonon makes the whole text and it is heard.
    private func finishPhonon() async {
        maker.making?.yield([1])
        maker.making?.finish()
        await settle()
        player.hear()
        await settle()
    }

    @Test func withTheSwitchOffOnlyAppleReads() async {
        voice.usesPhonon = false
        await speak("A", in: .left)
        #expect(log.lines == ["say A (left)"])
        apple.finish()
        await settle()
        #expect(heard.reports == ["A finished"])
        #expect(maker.texts == [])
    }

    @Test func withTheSwitchOnOnlyPhononReads() async {
        await speak("A", in: .left)
        await finishPhonon()
        voice.stop()
        await settle()
        #expect(heard.reports == ["A finished"])
        #expect(player.starts.map(\.ear) == [.left])
        #expect(log.lines == [])
    }

    @Test(arguments: [true, false]) func stopReportsOnceAndStopsTheVoiceAtOnce(usesPhonon: Bool) async {
        voice.usesPhonon = usesPhonon
        await speak("A")
        voice.stop()
        #expect(heard.reports == [])
        #expect(player.stops == (usesPhonon ? 1 : 0))
        #expect(!apple.isReading)
        voice.stop()
        apple.deliverLate()
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test func aNewTextStopsTheOneBefore() async {
        await speak("A")
        await speak("B")
        await finishPhonon()
        #expect(heard.reports == ["A stopped", "B finished"])
    }

    @Test(arguments: [true, false]) func theSwitchStopsTheOldVoice(usesPhonon: Bool) async {
        voice.usesPhonon = usesPhonon
        await speak("A")
        voice.usesPhonon.toggle()
        #expect(heard.reports == [])
        #expect(player.stops == (usesPhonon ? 1 : 0))
        #expect(!apple.isReading)
        apple.deliverLate()
        await settle()
        #expect(heard.reports == ["A stopped"])
        await speak("B")
        if usesPhonon { apple.finish() } else { await finishPhonon() }
        await settle()
        #expect(heard.reports == ["A stopped", "B finished"])
    }

    @Test func theSameSwitchAgainStopsNothing() async {
        await speak("A")
        voice.usesPhonon = true
        await finishPhonon()
        #expect(heard.reports == ["A finished"])
    }

    enum Failure: CaseIterable { case notLoaded, noSound, brokenHalfway, madeNothing, otherHeadphones, hangs, hangsHalfway }

    @Test(arguments: Failure.allCases) func whenPhononCannotReadAppleReadsTheWholeText(failure: Failure) async {
        maker.isLoaded = failure != .notLoaded
        player.canStart = failure != .noSound
        await speak("A", in: .right)
        switch failure {
        case .notLoaded, .noSound: break
        case .brokenHalfway:
            maker.making?.yield([1])
            maker.making?.finish(throwing: Broken())
        case .madeNothing: maker.making?.finish()
        case .otherHeadphones: player.onLost(false)
        case .hangs: clock.advance(PhononSettings().longestWait)
        case .hangsHalfway:
            maker.making?.yield([1])
            await settle()
            clock.advance(PhononSettings().longestWait)
        }
        await settle()
        #expect(log.lines == ["say A (right)"])
        #expect(heard.reports == [])
        apple.finish()
        await settle()
        #expect(heard.reports == ["A finished"])
        // Only for that text: the next one goes to Phonon again.
        maker.isLoaded = true
        player.canStart = true
        await speak("B")
        await finishPhonon()
        #expect(heard.reports == ["A finished", "B finished"])
        #expect(log.lines == ["say A (right)"])
    }

    @Test func stoppedRightAfterPhononFailedAppleNeverBegins() async {
        await speak("A")
        player.onLost(false)
        voice.stop()
        await settle()
        #expect(log.lines == [])
        #expect(heard.reports == ["A stopped"])
    }

    @Test func stoppedWhileAppleReadsInsteadReportsOnce() async {
        maker.isLoaded = false
        await speak("A")
        voice.stop()
        #expect(!apple.isReading)
        apple.deliverLate()
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test(arguments: [true, false]) func aRealInterruptionCountsAsCutOff(usesPhonon: Bool) async {
        voice.usesPhonon = usesPhonon
        await speak("A")
        if usesPhonon { player.onLost(true) } else { apple.cutOff() }
        await settle()
        #expect(heard.reports == ["A stopped"])
        #expect(log.lines == (usesPhonon ? [] : ["say A"]))
    }

    @Test func aBlankTextCountsAsRead() async {
        await speak(" ")
        #expect(heard.reports == ["  finished"])
        #expect(log.lines == [])
    }

    @Test func theSpeedReachesBothVoices() async {
        voice.speed = .slow
        #expect(apple.speed == .slow)
        await speak("A")
        #expect(player.starts.map(\.rate) == [PhononSettings().slow])
    }
}
