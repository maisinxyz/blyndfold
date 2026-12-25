import Testing
@testable import Logic

/// The voice of a session keeps the promises of `Speaking`, whoever reads.
@MainActor
struct SessionVoiceTests {
    private struct Broken: Error {}
    private final class Heard { var reports: [String] = [] }
    private let maker = FakeMaker(), player = FakePlayer(), clock = FakeClock(), log = OutputLog(), heard = Heard()
    private let apple: FakeVoice, voice: SessionVoice

    init() {
        apple = FakeVoice(log: log)
        voice = SessionVoice(apple: apple, phonon: PhononVoice(maker: maker, player: player, clock: clock))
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

    /// It loads while the app is open already. Phonon never takes over in the middle of a text.
    @Test func untilPhononIsLoadedAppleReadsAndPhononBeginsWithTheNextText() async {
        maker.isLoaded = false
        await speak("A", in: .left)
        #expect(log.lines == ["say A (left)"])
        maker.isLoaded = true
        await settle()
        #expect(apple.isReading && maker.texts == [] && heard.reports == [])
        apple.finish()
        await settle()
        #expect(heard.reports == ["A finished"])
        await speak("B")
        await finishPhonon()
        #expect(heard.reports == ["A finished", "B finished"])
        #expect(log.lines == ["say A (left)"] && maker.texts == ["B"])
    }

    @Test func onceLoadedOnlyPhononReads() async {
        await speak("A", in: .left)
        await finishPhonon()
        voice.stop()
        await settle()
        #expect(heard.reports == ["A finished"])
        #expect(player.starts.map(\.ear) == [.left])
        #expect(log.lines == [])
    }

    @Test(arguments: [true, false]) func stopReportsOnceAndStopsTheVoiceAtOnce(isLoaded: Bool) async {
        maker.isLoaded = isLoaded
        await speak("A")
        voice.stop()
        #expect(heard.reports == [])
        #expect(player.stops == (isLoaded ? 1 : 0))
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

    enum Failure: CaseIterable { case notLoaded, noSound, brokenHalfway, madeNothing, otherHeadphonesTwice, hangs, hangsHalfway }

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
        case .otherHeadphonesTwice:
            player.onLost(false)
            await settle()
            #expect(maker.texts == ["A", "A"] && log.lines == [])
            player.onLost(false)
        case .hangs: clock.advance(PhononSettings().longestWait)
        case .hangsHalfway:
            maker.making?.yield([1])
            await settle()
            clock.advance(PhononSettings().longestWait + 0.1)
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

    // MARK: Other headphones

    @Test func withOtherHeadphonesPhononReadsTheWholeTextAgain() async {
        await speak("A", in: .left)
        maker.making?.yield([Float](repeating: 0.02, count: 960))
        await settle()
        player.onLost(false)
        await settle()
        #expect(player.stops == 1)
        #expect(player.starts.map(\.ear) == [.left, .left])
        #expect(heard.reports == [])
        await finishPhonon()
        #expect(heard.reports == ["A finished"])
        #expect(log.lines == [])
        // Every text gets this chance.
        await speak("B")
        player.onLost(false)
        await settle()
        await finishPhonon()
        #expect(heard.reports == ["A finished", "B finished"])
        #expect(maker.texts == ["A", "A", "B", "B"])
        #expect(log.lines == [])
    }

    @Test func whenPhononFailsTheSecondTimeAppleReads() async {
        await speak("A")
        player.onLost(false)
        await settle()
        maker.making?.finish(throwing: Broken())
        await settle()
        #expect(maker.texts == ["A", "A"])
        #expect(log.lines == ["say A"])
        apple.finish()
        await settle()
        #expect(heard.reports == ["A finished"])
    }

    @Test(arguments: [true, false]) func aCallAfterOtherHeadphonesCountsAsCutOff(atOnce: Bool) async {
        await speak("A")
        player.onLost(false)
        if !atOnce { await settle() }
        if atOnce { player.canStart = false }  // iOS gives no sound any more
        player.onLost(true)
        await settle()
        // At once, Phonon's text was over already. Apple's voice cannot start in a call either, so that ends the text.
        if atOnce { apple.cutOff() }
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test(arguments: [true, false]) func stoppedAfterOtherHeadphonesNobodyBeginsAgain(atOnce: Bool) async {
        await speak("A")
        player.onLost(false)
        if !atOnce { await settle() }
        voice.stop()
        await settle()
        #expect(maker.texts == (atOnce ? ["A"] : ["A", "A"]))
        #expect(log.lines == [])
        #expect(heard.reports == ["A stopped"])
    }

    @Test func aNewTextAfterOtherHeadphonesIsTheOnlyOneRead() async {
        await speak("A")
        player.onLost(false)
        await speak("B")
        await finishPhonon()
        #expect(maker.texts == ["A", "B"])
        #expect(log.lines == [])
        #expect(heard.reports == ["A stopped", "B finished"])
    }

    @Test func stoppedRightAfterPhononFailedAppleNeverBegins() async {
        await speak("A")
        clock.advance(PhononSettings().longestWait)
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

    @Test(arguments: [true, false]) func aRealInterruptionCountsAsCutOff(isLoaded: Bool) async {
        maker.isLoaded = isLoaded
        await speak("A")
        if isLoaded { player.onLost(true) } else { apple.cutOff() }
        await settle()
        #expect(heard.reports == ["A stopped"])
        #expect(log.lines == (isLoaded ? [] : ["say A"]))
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

    // MARK: The next text

    @Test func thePreparedTextIsMadeWhileTheOneBeforePlays() async {
        voice.speak("A", in: .both) { _ in }
        voice.prepare("B", pause: 0.5)
        await settle()
        #expect(maker.texts == ["A"])
        await finishPhonon()
        #expect(maker.texts == ["A", "B"])
        await speak("B")
        await finishPhonon()
        #expect(maker.texts == ["A", "B"] && maker.dropped == [])
        #expect(heard.reports == ["B finished"])
    }

    @Test(arguments: [true, false]) func aStopThrowsThePreparedTextAwayAlsoBetweenTwoTexts(isBetween: Bool) async {
        voice.speak("A", in: .both) { _ in }
        voice.prepare("B", pause: 0.5)
        await settle()
        maker.making?.yield([1])
        maker.making?.finish()
        await settle()
        if isBetween { player.hear() }
        await settle()
        #expect(maker.dropped == [])
        voice.stop()
        await settle()
        #expect(maker.dropped == ["B"])
        #expect(player.stops == (isBetween ? 0 : 1))
    }

    @Test(arguments: [true, false]) func nothingStaysPreparedWhenAppleReads(isLoaded: Bool) async {
        maker.isLoaded = isLoaded
        voice.speak("A", in: .both) { _ in }
        voice.prepare("B", pause: 0.5)
        await settle()
        maker.making?.finish(throwing: Broken())
        await settle()
        #expect(log.lines == ["say A"])
        voice.prepare("B", pause: 0.5)  // too late, and Apple's voice needs no hint
        maker.isLoaded = true
        apple.finish()
        await settle()
        await speak("B")
        #expect(maker.texts == (isLoaded ? ["A", "B"] : ["B"]))
        await finishPhonon()
        #expect(player.added.first?.count == PhononSettings().marker)  // no pause
        #expect(heard.reports == ["B finished"])
    }

    @Test(arguments: [true, false]) func whenTheQuestionWasReadAgainTheOptionComesWithoutAPause(byApple: Bool) async {
        voice.speak("A", in: .both) { [heard] in heard.reports.append("A \($0 ? "stopped" : "finished")") }
        voice.prepare("B", pause: 0.5)
        await settle()
        if byApple {
            maker.making?.finish(throwing: Broken())
            await settle()
            apple.finish()
            await settle()
        } else {
            player.onLost(false)  // other headphones
            await settle()
            await finishPhonon()
        }
        #expect(heard.reports == ["A finished"])
        let before = player.added.count
        await speak("B")
        await finishPhonon()
        #expect(player.added.dropFirst(before).first?.count == PhononSettings().marker)
        #expect(maker.texts == (byApple ? ["A", "B"] : ["A", "A", "B"]))
        #expect(log.lines == (byApple ? ["say A"] : []))
        #expect(heard.reports == ["A finished", "B finished"])
    }

    @Test func aPreparedTextThatFailedIsReadByApple() async {
        voice.speak("A", in: .both) { _ in }
        voice.prepare("B", pause: 0.5)
        await settle()
        await finishPhonon()
        maker.making?.finish(throwing: Broken())
        await speak("B", in: .left)
        #expect(log.lines == ["say B (left)"])
        apple.finish()
        await settle()
        #expect(heard.reports == ["B finished"])
    }
}
