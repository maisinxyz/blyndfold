import Foundation
import Testing
@testable import Logic

/// What a user says: the meaning when the term shows, and the term when the meaning shows.
private struct Spoken { var meaning, wrongMeaning, term, wrongTerm: String }
private let spoken: [UUID: Spoken] = [
    TestFlashcards.osmosis.id: Spoken(meaning: "water going through a membrane", wrongMeaning: "when cells split", term: "I think it's ozmosis", wrongTerm: "photosynthesis"),
    TestFlashcards.mitochondria.id: Spoken(meaning: "the part of the cell that releases energy", wrongMeaning: "it carries information", term: "the mitochondria", wrongTerm: "my toe"),
    TestFlashcards.photosynthesis.id: Spoken(meaning: "plants using light to make sugar", wrongMeaning: "plants moving", term: "photo synthesis", wrongTerm: "synthesis"),
    TestFlashcards.dna.id: Spoken(meaning: "a molecule that holds genetic information", wrongMeaning: "a small animal", term: "D N A", wrongTerm: "a cell"),
    TestFlashcards.ion.id: Spoken(meaning: "atoms with an electrical charge", wrongMeaning: "a metal", term: "ions", wrongTerm: "in the cell"),
    TestFlashcards.prokaryote.id: Spoken(meaning: "a cell that doesn't have a nucleus", wrongMeaning: "a cell with a nucleus", term: "prokaryote", wrongTerm: "eukaryote"),
    TestFlashcards.inert.id: Spoken(meaning: "it doesn't react with other substances", wrongMeaning: "it reacts with other substances", term: "inert", wrongTerm: "water"),
    TestFlashcards.water.id: Spoken(meaning: "water", wrongMeaning: "sugar", term: "h two o", wrongTerm: "H3O"),
    TestFlashcards.boiling.id: Spoken(meaning: "one hundred degrees", wrongMeaning: "200 degrees Celsius", term: "the boiling point of water", wrongTerm: "osmosis"),
    TestFlashcards.chromosomes.id: Spoken(meaning: "forty six", wrongMeaning: "47", term: "chromosomes in a human cell", wrongTerm: "the nucleus"),
    TestFlashcards.secondLaw.id: Spoken(meaning: "force is mass times acceleration", wrongMeaning: "it carries information", term: "newtons second law", wrongTerm: "Newton's third law"),
    TestFlashcards.worldWar.id: Spoken(meaning: "the war from nineteen thirty nine to nineteen forty five", wrongMeaning: "the war from 1914 to 1918", term: "World War 2", wrongTerm: "World War I"),
    TestFlashcards.brasilia.id: Spoken(meaning: "Brazil's capital", wrongMeaning: "a small animal", term: "Brasilia", wrongTerm: "Brazil"),
]

enum FlashcardWay: CaseIterable {
    case right, notQuite, tapped, skipped
    /// A tapped flashcard counts as skipped (engineering-spec 3.3).
    var result: Logic.Result { self == .right ? .right : self == .notQuite ? .wrong : .skipped }
}

/// The app with the real engine, matcher, card picker, keeper and files, as it is between opening and closing. Dropping it is iOS closing the app without a goodbye.
@MainActor
final class FlashcardApp {
    let store: Store, keeper: SessionKeeper, engine: SessionEngine, voice: FakeVoice, listener: FakeListener
    let log = OutputLog(), clock: FakeClock
    var state: SessionState { engine.state }
    /// The study time of this sitting, added up by hand. `saved` is the time at the last answer: what the files know.
    var active = 0.0, saved = 0.0

    init(_ folder: TestFolder, _ sets: [StudySet], _ clock: FakeClock, date: String = "2026-12-23T20:00:00Z", random: UInt64 = 7,
         access: ListeningAccess? = .ready) throws {
        self.clock = clock
        let opened = clock.now, start = try #require(ISO8601DateFormatter().date(from: date))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let utc = calendar
        store = Store(folder: folder.url, starterSets: sets)
        keeper = SessionKeeper(store: store, date: { start.addingTimeInterval(clock.now - opened) }, calendar: { utc })
        voice = FakeVoice(log: log)
        listener = FakeListener(log: log, voice: voice, access: access ?? .no)
        engine = SessionEngine(voice: voice, sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                               picker: CardPicker(random: RepeatingRandom(state: random)), keeper: keeper,
                               speech: access == nil ? nil : (listener, SpeechMatcher(knowledge: FakeWords())))
    }

    func start(_ request: RoundRequest?) throws { engine.start(try #require(request)) }

    /// Plays the card that just started, until the next one starts.
    func play(_ way: FlashcardWay) throws {
        let card = try #require(state.card)
        #expect(state.phase == .question)
        if card.kind == .flashcard { try playFlashcard(card, way) } else { try press(card, way) }
    }

    private func wait(_ seconds: Double) {
        clock.advance(seconds)
        active += seconds
    }

    private func press(_ card: Card, _ way: FlashcardWay) throws {
        #expect(state.flashcard == nil && !listener.isOpen)
        wait(5)
        saved = active
        if way.result == .skipped { return engine.skip() }
        let right = try #require(state.answers.firstIndex { card.kind == .trueFalse ? $0.lowercased() == card.answer : $0 == card.answer })
        engine.tapAnswer(way == .right ? right : (right + 1) % state.answers.count)
        wait(1.1)
    }

    /// 2 s are read, 1 s later the user has the turn, and answers after 4 s.
    private func playFlashcard(_ card: Card, _ way: FlashcardWay) throws {
        let flashcard = try #require(state.flashcard)
        let shown = flashcard.termFirst ? card.prompt : card.answer, other = flashcard.termFirst ? card.answer : card.prompt
        #expect(state.shownSide == shown && log.lines.last == "say \(shown)")
        wait(2)
        voice.finish()
        wait(1)
        wait(2)
        if flashcard.canListen { try speak(card, way, termFirst: flashcard.termFirst) } else { answerMyself(way, other: other) }

        switch way {
        case .right:
            #expect(state.phase == .feedback && state.flashcard?.result == .right && state.shownSide == other)
            wait(1.1)
            #expect(log.lines.last == "say \(other)")
            wait(2)
            voice.finish()
            wait(1.1)
        case .notQuite:
            #expect(state.phase == .feedback && state.flashcard?.result == .wrong && log.lines.last == "wrong")
            // Nothing is revealed. Without a microphone the user turned it before.
            #expect(state.shownSide == (flashcard.canListen ? shown : other))
            wait(2.9)
            #expect(state.card?.id == card.id && log.lines.last == "wrong")
            wait(0.1)
        case .tapped where flashcard.canListen:
            #expect(state.phase == .feedback && state.flashcard?.result == .skipped && state.shownSide == other)
            wait(3)
        default: break
        }
        #expect(!listener.isOpen)
    }

    private func speak(_ card: Card, _ way: FlashcardWay, termFirst: Bool) throws {
        #expect(state.phase == .listening && listener.isOpen)
        listener.hear("um")
        wait(2)
        if way.result == .skipped {
            saved = active
            return way == .tapped ? engine.tapCard() : engine.skip()
        }
        let words = try #require(spoken[card.id])
        let text = switch (way == .right, termFirst) {
        case (true, true): words.meaning
        case (true, false): words.term
        case (false, true): words.wrongMeaning
        case (false, false): words.wrongTerm
        }
        listener.hear("um, " + text)
        wait(1.5)
        saved = active
    }

    /// Turns the card to look, which saves nothing, then says how it went.
    private func answerMyself(_ way: FlashcardWay, other: String) {
        let records = store.sessions.flatMap(\.answers).count
        #expect(state.phase == .window)
        engine.tapCard()
        #expect(state.phase == .window && state.shownSide == other && store.sessions.flatMap(\.answers).count == records)
        wait(2)
        saved = active
        if way.result == .skipped { engine.skip() } else { engine.answerMyself(knewIt: way == .right) }
    }

    /// Plays to the end. Practice is always right.
    func finish(_ plan: (UUID) -> FlashcardWay = { _ in .right }) throws {
        for _ in 0..<200 where state.phase != .finished { try play(state.isPractice ? .right : plan(try #require(state.card).id)) }
        #expect(state.phase == .finished)
    }
}
