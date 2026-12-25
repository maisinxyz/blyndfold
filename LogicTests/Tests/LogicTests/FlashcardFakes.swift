import Foundation
import Testing
@testable import Logic

// Stand-ins for the microphone and the matching of speech.

/// Keeps the promises of `Listening`. It fails the test when the voice reads while the microphone is open, or the other way round.
@MainActor
final class FakeListener: Listening {
    var access: ListeningAccess
    var asked = 0  // how often iOS asked for the microphone
    var stops = 0  // every call, also when the microphone was closed already
    var isOpen: Bool { open != nil }
    var isAsking: Bool { box != nil }  // the box of iOS is on the screen
    private typealias Listen = (heard: (String) -> Void, done: (ListeningEnd) -> Void)
    private var open: Listen?
    private var late: [Listen] = []
    private var box: (() -> Void)?
    private let log: OutputLog, voice: FakeVoice

    init(log: OutputLog, voice: FakeVoice, access: ListeningAccess) {
        (self.log, self.voice, self.access) = (log, voice, access)
        voice.onSpeak = { [weak self] in if self?.isOpen == true { Issue.record("The voice speaks into the open microphone") } }
    }

    // MARK: What the engine calls

    func askForAccess(whenDone: @escaping () -> Void) {
        #expect(access == .notAsked && box == nil)
        asked += 1
        box = whenDone
    }
    func listen(whenHeard: @escaping (String) -> Void, whenDone: @escaping (ListeningEnd) -> Void) {
        if voice.isReading { Issue.record("The microphone opens while the voice reads") }
        #expect(access == .ready)
        stop()
        open = (whenHeard, whenDone)
        log.lines.append("micOn")
    }
    func stop() {
        stops += 1
        guard let open else { return }
        late.append(open)
        self.open = nil
        log.lines.append("micOff")
    }

    // MARK: What the test makes happen

    /// The text so far. Late reports always come in first, so every test also checks that they do nothing.
    func hear(_ text: String) {
        deliverLate()
        #expect(isOpen, "nobody listens")
        open?.heard(text)
    }
    /// It stops by itself: finished, cut off or failed.
    func end(_ end: ListeningEnd) {
        deliverLate()
        let done = open?.done
        #expect(done != nil, "nobody listens")
        open = nil
        done?(end)
    }
    /// The reports of listening that was stopped come in now. The words are more than the protocol allows, to be sure.
    func deliverLate() {
        let old = late
        late = []
        for listen in old {
            listen.heard("meaning")
            listen.done(.stopped)
        }
    }
    /// The user answers the box of iOS.
    func answerBox(_ answer: ListeningAccess) {
        access = answer
        let done = box
        box = nil
        done?()
    }
}

/// Right when every word of the card is heard. "um" says nothing.
final class FakeMatcher: SpeechMatching {
    var asked: [String] = []  // what was expected, such as "term Q2"

    func match(_ heard: String, with expected: String, isTerm: Bool) -> SpeechMatch {
        asked.append((isTerm ? "term " : "meaning ") + expected)
        let words = heard.split(separator: " ").map(String.init), wanted = expected.split(separator: " ").map(String.init)
        return SpeechMatch(isRight: wanted.allSatisfy(words.contains), saysSomething: words.contains { $0 != "um" },
                           words: words.map { HeardWord(text: $0, matches: wanted.contains($0)) })
    }
}

extension Bench {
    /// The states a flashcard can stand in.
    enum Spot: String, CaseIterable, Sendable {
        case reading, beforeAnswerNow, listening, speaking  // with a microphone
        case right, readingTheAnswer, afterTheAnswer, notQuite, flipped
    }

    /// Card 2 of 3 is a flashcard: term Q2, meaning "meaning". Card 1 was answered right.
    static func flashcard(_ access: ListeningAccess? = .ready, at spot: Spot = .reading) -> Bench {
        let bench = Bench(access: access)
        bench.start(.trueFalse, .flashcard, .trueFalse)
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)
        bench.go(to: spot)
        return bench
    }
    /// Reads the flashcard that just started, until Answer now.
    func readFlashcard() {
        voice.finish()
        clock.advance(1)
    }
    /// Speaks, and is quiet long enough.
    func answer(_ text: String) {
        listener.hear(text)
        clock.advance(1.5)
    }
    func go(to spot: Spot) {
        switch spot {
        case .reading: break
        case .beforeAnswerNow: voice.finish()
        case .listening: readFlashcard()
        case .speaking: readFlashcard(); listener.hear("some")
        case .right: readFlashcard(); answer("meaning")
        case .readingTheAnswer: go(to: .right); clock.advance(1.1)
        case .afterTheAnswer: go(to: .readingTheAnswer); voice.finish()
        case .notQuite: readFlashcard(); answer("nonsense")
        case .flipped: readFlashcard(); engine.tapCard()
        }
    }
    /// The voice, the microphone and the clock all rest.
    var isStill: Bool { !voice.isReading && !listener.isOpen && clock.running == 0 }
}
