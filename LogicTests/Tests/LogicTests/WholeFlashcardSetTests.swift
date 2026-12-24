import Foundation
import Testing
@testable import Logic

/// Sets with flashcards from start to finish: the real engine, matcher, card picker, saving and files together.
/// Only the voice, the microphone, the sounds, the word knowledge of Apple and the clock are fake.
@MainActor
struct WholeFlashcardSetTests {
    typealias Cards = TestFlashcards

    /// What a user says: the meaning when the term shows, and the term when the meaning shows.
    private struct Spoken { var meaning, wrongMeaning, term, wrongTerm: String }
    private static let spoken: [UUID: Spoken] = [
        Cards.osmosis.id: Spoken(meaning: "water going through a membrane", wrongMeaning: "when cells split", term: "I think it's ozmosis", wrongTerm: "photosynthesis"),
        Cards.mitochondria.id: Spoken(meaning: "the part of the cell that releases energy", wrongMeaning: "it carries information", term: "the mitochondria", wrongTerm: "my toe"),
        Cards.photosynthesis.id: Spoken(meaning: "plants using light to make sugar", wrongMeaning: "plants moving", term: "photo synthesis", wrongTerm: "synthesis"),
        Cards.dna.id: Spoken(meaning: "a molecule that holds genetic information", wrongMeaning: "a small animal", term: "D N A", wrongTerm: "a cell"),
        Cards.ion.id: Spoken(meaning: "atoms with an electrical charge", wrongMeaning: "a metal", term: "ions", wrongTerm: "in the cell"),
        Cards.prokaryote.id: Spoken(meaning: "a cell that doesn't have a nucleus", wrongMeaning: "a cell with a nucleus", term: "prokaryote", wrongTerm: "eukaryote"),
        Cards.inert.id: Spoken(meaning: "it doesn't react with other substances", wrongMeaning: "it reacts with other substances", term: "inert", wrongTerm: "water"),
        Cards.water.id: Spoken(meaning: "water", wrongMeaning: "sugar", term: "h two o", wrongTerm: "H3O"),
        Cards.boiling.id: Spoken(meaning: "one hundred degrees", wrongMeaning: "200 degrees Celsius", term: "the boiling point of water", wrongTerm: "osmosis"),
        Cards.chromosomes.id: Spoken(meaning: "forty six", wrongMeaning: "47", term: "chromosomes in a human cell", wrongTerm: "the nucleus"),
        Cards.secondLaw.id: Spoken(meaning: "force is mass times acceleration", wrongMeaning: "it carries information", term: "newtons second law", wrongTerm: "Newton's third law"),
        Cards.worldWar.id: Spoken(meaning: "the war from nineteen thirty nine to nineteen forty five", wrongMeaning: "the war from 1914 to 1918", term: "World War 2", wrongTerm: "World War I"),
        Cards.brasilia.id: Spoken(meaning: "Brazil's capital", wrongMeaning: "a small animal", term: "Brasilia", wrongTerm: "Brazil"),
    ]

    private enum Way: CaseIterable {
        case right, notQuite, tapped, skipped
        /// A tapped flashcard counts as skipped (engineering-spec 3.3).
        var result: Logic.Result { self == .right ? .right : self == .notQuite ? .wrong : .skipped }
    }

    /// The app as it is between opening and closing. Dropping it is iOS closing the app without a goodbye.
    @MainActor
    private final class App {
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
        func play(_ way: Way) throws {
            let card = try #require(state.card)
            #expect(state.phase == .question)
            if card.kind == .flashcard { try playFlashcard(card, way) } else { try press(card, way) }
        }

        private func wait(_ seconds: Double) {
            clock.advance(seconds)
            active += seconds
        }

        private func press(_ card: Card, _ way: Way) throws {
            #expect(state.flashcard == nil && !listener.isOpen)
            wait(5)
            saved = active
            if way.result == .skipped { return engine.skip() }
            let right = try #require(state.answers.firstIndex { card.kind == .trueFalse ? $0.lowercased() == card.answer : $0 == card.answer })
            engine.tapAnswer(way == .right ? right : (right + 1) % state.answers.count)
            wait(1.1)
        }

        /// 2 s are read, 1 s later the user has the turn, and answers after 4 s.
        private func playFlashcard(_ card: Card, _ way: Way) throws {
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

        private func speak(_ card: Card, _ way: Way, termFirst: Bool) throws {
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
        private func answerMyself(_ way: Way, other: String) {
            let records = store.sessions.flatMap(\.answers).count
            #expect(state.phase == .window)
            engine.tapCard()
            #expect(state.phase == .window && state.shownSide == other && store.sessions.flatMap(\.answers).count == records)
            wait(2)
            saved = active
            if way.result == .skipped { engine.skip() } else { engine.answerMyself(knewIt: way == .right) }
        }

        /// The user turns left.
        func previous() {
            engine.movement(GestureEvent(gesture: .turnLeft, confidence: 1, start: clock.now, end: clock.now, fromTouch: true,
                                         question: state.question))
            saved = active
        }
        /// Plays to the end. Practice is always right.
        func finish(_ plan: (UUID) -> Way = { _ in .right }) throws {
            for _ in 0..<200 where state.phase != .finished { try play(state.isPractice ? .right : plan(try #require(state.card).id)) }
            #expect(state.phase == .finished)
        }
    }

    private let folder: TestFolder
    private let clock = FakeClock()

    init() throws { folder = try TestFolder() }

    private static func set(_ cards: [Card]) -> StudySet {
        StudySet(id: UUID(), name: "Cells", cover: "waves", folder: nil, cards: cards, isStarter: false, made: Date(timeIntervalSince1970: 0), lastStudied: nil)
    }
    private static func missed(_ store: Store) -> Set<UUID> { Set(store.progress.cards.filter { $0.value.missed }.keys) }
    /// In hundredths, so 0.5 - 0.15 is 35.
    private static func difficulty(_ store: Store, _ card: UUID) -> Int? { store.progress.cards[card].map { Int(($0.difficulty * 100).rounded()) } }
    private func isClose(_ a: Double?, _ b: Double) -> Bool { a.map { abs($0 - b) < 1e-6 } ?? false }

    // MARK: A set with every type

    /// 14 cards on two days. The app closes in the middle of listening to card 9, then come the rest, Set finished and Study missed.
    @Test func aMixedSetFromStartToFinish() throws {
        let cards = [
            Cards.osmosis,
            Card(id: UUID(), kind: .trueFalse, prompt: "Arteries carry blood toward the heart.", answer: "false", wrong: []),
            Cards.ion,
            Card(id: UUID(), kind: .multipleChoice, prompt: "Which part releases energy?", answer: "Mitochondria", wrong: ["Nucleus", "Ribosome", "Cell wall"]),
            Cards.prokaryote,
            Card(id: UUID(), kind: .thisOrThat, prompt: "Which is usually bigger?", answer: "A bacterium", wrong: ["A virus"]),
            Cards.water,
            Cards.chromosomes,
            Cards.worldWar,
            Cards.inert,
            Card(id: UUID(), kind: .trueFalse, prompt: "Plants make sugar.", answer: "true", wrong: []),
            Cards.brasilia,
            Card(id: UUID(), kind: .multipleChoice, prompt: "What do plants need?", answer: "Light", wrong: ["Iron", "Wind", "Rocks"]),
            Cards.secondLaw,
        ]
        let ids = cards.map(\.id)
        // Card 3 is corrected to right with Previous question.
        let plan: [Way] = [.right, .right, .notQuite, .notQuite, .notQuite, .right, .tapped, .skipped, .right, .right, .notQuite, .right, .right, .notQuite]
        let wrong = Set([3, 4, 10, 13].map { ids[$0] }), skipped = Set([6, 7].map { ids[$0] })
        var sides: [UUID: Set<Bool>] = [:]

        for seed in UInt64(1)...40 {
            let folder = try TestFolder(), set = Self.set(cards)
            var asked: [UUID] = [], practiced: [UUID: Int] = [:]
            /// Plays up to this question. Practice of card 4 is wrong the first time, practice of card 7 is tapped, all other practice is right.
            func play(_ app: App, until number: Int) throws {
                while app.state.phase != .finished, app.state.isPractice || app.state.number < number {
                    let card = try #require(app.state.card).id
                    if let flashcard = app.state.flashcard { sides[card, default: []].insert(flashcard.termFirst) }
                    if app.state.isPractice {
                        practiced[card, default: 0] += 1
                        #expect(app.state.number == asked.count && app.state.total == 14, "seed \(seed)")
                        let bar = app.state.bar
                        try app.play(card == ids[3] && practiced[card] == 1 ? .notQuite : card == ids[6] ? .tapped : .right)
                        #expect(app.state.bar == bar, "seed \(seed)")
                        continue
                    }
                    asked.append(card)
                    #expect(app.state.number == asked.count && app.state.total == 14, "seed \(seed)")
                    try app.play(plan[asked.count - 1])
                }
            }

            // The first evening.
            var app: App? = try App(folder, [set], clock, random: seed)
            weak var gone = app?.engine
            var firstSeconds = 0.0, termFirst: Bool?
            do {
                let app = try #require(app)
                try app.start(app.keeper.newRound(of: set.id))
                try play(app, until: 4)
                #expect(app.state.bar.prefix(4) == [.right, .right, .wrong, nil])
                app.previous()
                #expect(app.state.card?.id == ids[2] && app.state.number == 3)
                try app.play(.right)
                #expect(app.state.card?.id == ids[3] && app.state.bar.prefix(4) == [.right, .right, .right, nil])
                try play(app, until: 9)
                firstSeconds = app.saved
                termFirst = app.state.flashcard?.termFirst
                app.voice.finish()
                clock.advance(1)
                app.listener.hear("the war")
                #expect(app.state.phase == .listening)
            }
            app = nil
            #expect(gone == nil)
            clock.advance(300)  // nothing left behind may still run

            // The next morning, everything comes from the files.
            let again = try App(folder, [], clock, date: "2026-12-24T07:00:00Z", random: seed + 100)
            let place = try #require(again.store.progress.places.first)
            #expect(again.store.problems.isEmpty && again.store.progress.places.count == 1 && place.answers.count == 8)
            #expect(isClose(place.activeSeconds, firstSeconds), "seed \(seed)")
            try again.start(again.keeper.continueRound(of: set.id))
            #expect(again.state.card?.id == ids[8] && again.state.number == 9 && again.state.total == 14)
            #expect(again.state.flashcard?.termFirst == termFirst, "the same side as before")
            #expect(again.state.bar.prefix(9) == [.right, .right, .right, .wrong, .wrong, .right, .skipped, .skipped, nil])
            try play(again, until: 99)

            // Card 3 is right after all, so it is no practice. Card 14 is the last one, so nothing can come back.
            #expect(asked == ids)
            #expect(Set(practiced.keys).isSubset(of: [3, 4, 6, 7, 10].map { ids[$0] }), "seed \(seed)")
            #expect([3, 4, 6, 7].map { practiced[ids[$0]] } == [2, 1, 1, 1], "seed \(seed)")
            let score = try #require(again.state.score)
            #expect((score.right, score.wrong, score.skipped) == (8, 4, 2) && score.percent == 57 && score.bestRun == 3)
            #expect(score.missed == [3, 4, 6, 7, 10, 13].map { ids[$0] })

            // What the files know now.
            let saved = Store(folder: folder.url, starterSets: [])
            #expect(saved.progress.places.isEmpty && Self.missed(saved) == wrong.union(skipped))
            #expect(ids.map { Self.difficulty(saved, $0) } == [35, 35, 35, 75, 75, 35, 60, 60, 35, 35, 75, 35, 35, 75], "seed \(seed)")
            try #require(saved.sessions.count == 2)
            #expect(saved.sessions.map(\.answers.count) == [8, 6] && saved.sessions.map(\.day) == ["2026-12-23", "2026-12-24"])
            #expect(saved.sessions.map(\.finished) == [false, true] && saved.sessions.allSatisfy { $0.kind == .wholeSet && $0.set == set.id })
            #expect(isClose(saved.sessions[0].activeSeconds, firstSeconds) && isClose(saved.sessions[1].activeSeconds, again.saved), "seed \(seed)")
            let answers = saved.sessions.flatMap(\.answers)
            #expect(answers.map(\.card) == ids && answers.map(\.corrected) == ids.map { $0 == ids[2] })
            // 4 s from Answer now to the last word, the tap or the skip. The others were tapped before a movement could count.
            for (card, answer) in zip(cards, answers) { #expect(isClose(answer.seconds, card.kind == .flashcard ? 4 : 0), "seed \(seed)") }
            // Under 5 minutes, so only the day the round ended counts.
            let today = try #require(LocalDay(name: "2026-12-24")), days = StudyDays(sessions: saved.sessions)
            #expect(firstSeconds < 300 && days.streak(today: today) == 1 && days.bestStreak == 1)

            // Study missed.
            let secondSeconds = again.saved
            again.active = 0
            again.engine.studyMissed()
            #expect(again.state.roundKind == .missedOnly && again.state.total == 6 && again.state.number == 1)
            var order: [UUID] = []
            while again.state.phase != .finished, order.count < 20 {
                order.append(try #require(again.state.card).id)
                #expect(!again.state.isPractice)
                try again.play(.right)
            }
            #expect(order.count == 6 && Set(order) == wrong.union(skipped), "seed \(seed)")
            // Never three hard ones in a row while an easier one waits.
            for place in 2..<order.count where order[(place - 2)...place].allSatisfy(wrong.contains) {
                #expect(order[place...].allSatisfy(wrong.contains), "seed \(seed)")
            }
            #expect(again.state.score?.right == 6 && again.state.score?.missed == [])
            let end = Store(folder: folder.url, starterSets: [])
            #expect(Self.missed(end).isEmpty && end.progress.places.isEmpty)
            #expect(ids.map { Self.difficulty(end, $0) } == [35, 35, 35, 60, 60, 35, 45, 45, 35, 35, 60, 35, 35, 60], "seed \(seed)")
            #expect(end.sessions.map(\.kind) == [.wholeSet, .wholeSet, .missedOnly] && end.sessions.last?.finished == true)
            #expect(isClose(end.sessions.last?.activeSeconds, again.saved))
            #expect(isClose(StudyDays(sessions: end.sessions).seconds(on: today), secondSeconds + again.saved))
            #expect(again.keeper.newRound(of: set.id)?.missed == [])
        }
        #expect(sides.count == 9 && sides.values.allSatisfy { $0 == [true, false] }, "every flashcard started with each side")
    }

    // MARK: Only flashcards

    /// Every test flashcard, every way to answer. Then the question about the scope, and a round of only the missed.
    @Test(arguments: 1...8 as ClosedRange<UInt64>)
    func aSetOfOnlyFlashcards(seed: UInt64) throws {
        let set = Self.set(Cards.all), ids = set.cards.map(\.id)
        let bad: [UUID: Way] = [ids[1]: .notQuite, ids[4]: .tapped, ids[8]: .skipped]
        var app = try App(folder, [set], clock, random: seed)
        try app.start(app.keeper.newRound(of: set.id))
        #expect(app.state.phase == .question && app.state.total == 13)
        try app.finish { bad[$0] ?? .right }
        #expect(app.state.score?.right == 10 && app.state.score?.percent == 77)
        #expect(app.state.score?.missed == [ids[1], ids[4], ids[8]] && app.state.score?.bestRun == 4)

        app = try App(folder, [], clock, random: seed)
        #expect(app.keeper.continueRound(of: set.id) == nil)
        try app.start(app.keeper.newRound(of: set.id))
        #expect(app.state.phase == .askingScope && app.state.missedCount == 3 && !app.listener.isOpen)
        app.engine.chooseScope(onlyMissed: true)
        #expect(app.state.roundKind == .missedOnly && app.state.total == 3)
        // One is missed again. With only two cards left at most, nothing comes back.
        try app.finish { $0 == ids[4] ? .notQuite : .right }
        #expect(app.state.score?.total == 3 && app.state.score?.missed == [ids[4]])
        #expect(Self.missed(app.store) == [ids[4]])
        #expect([1, 4, 8, 0].map { Self.difficulty(app.store, ids[$0]) } == [60, 85, 45, 35])
        #expect(app.store.sessions.map(\.answers.count) == [13, 3] && app.store.sessions.map(\.finished) == [true, true])
    }

    /// Answered yesterday, corrected after Continue: the record of that sitting changes, and no card counts twice.
    @Test func previousQuestionCorrectsAFlashcardAfterContinue() throws {
        let set = Self.set([Cards.osmosis, Cards.water, Cards.inert, Cards.dna]), ids = set.cards.map(\.id)
        do {
            let app = try App(folder, [set], clock)
            try app.start(app.keeper.newRound(of: set.id))
            try app.play(.right)
            try app.play(.tapped)
            #expect(Self.missed(app.store) == [ids[1]])
            app.engine.exit()
        }
        do {
            let app = try App(folder, [], clock)
            try app.start(app.keeper.continueRound(of: set.id))
            app.voice.finish()
            clock.advance(1)
            #expect(app.state.phase == .listening)
            app.previous()  // the microphone was open
            #expect(app.state.card?.id == ids[1] && !app.listener.isOpen)
            try app.play(.right)
            #expect(app.state.card?.id == ids[2])
            // Closed here: this sitting has only the correction.
        }
        let app = try App(folder, [], clock)
        #expect(app.store.sessions.map { $0.answers.map(\.result) } == [[.right, .right], []])
        #expect(app.store.sessions[0].answers.map(\.corrected) == [false, true])
        #expect(isClose(app.store.sessions[1].activeSeconds, 1 + 8.5))  // 1 s of card 3, then until card 2 was matched
        #expect(Self.missed(app.store).isEmpty)
        try app.start(app.keeper.continueRound(of: set.id))
        try app.finish()
        #expect(app.state.score?.right == 4 && ids.allSatisfy { Self.difficulty(app.store, $0) == 35 })
    }

    // MARK: The set changes between leaving and Continue

    /// Card 1 right, card 2 not quite, then the user leaves on card 3 of 8.
    private func leftOnCardThree() throws -> (app: App, set: StudySet) {
        let set = Self.set([Cards.osmosis, Cards.ion, Cards.dna, Cards.water, Cards.boiling, Cards.brasilia, Cards.worldWar, Cards.inert])
        let app = try App(folder, [set], clock)
        try app.start(app.keeper.newRound(of: set.id))
        try app.play(.right)
        try app.play(.notQuite)
        #expect(app.state.card?.id == set.cards[2].id)
        app.engine.exit()
        return (app, set)
    }

    /// The new words are read and asked for, also in practice. Meaning and term change places, so the old words would be wrong.
    @Test func editedFlashcards() throws {
        let (first, set) = try leftOnCardThree()
        for index in [1, 2] {
            first.store.sets[0].cards[index].prompt = "Photosynthesis"
            first.store.sets[0].cards[index].answer = "How plants use sunlight to make sugar"
        }
        let app = try App(folder, [], clock)
        try app.start(app.keeper.continueRound(of: set.id))
        #expect(app.state.card?.id == set.cards[2].id && app.state.card?.prompt == "Photosynthesis" && app.state.total == 8)
        var edited = 0
        while app.state.phase != .finished, edited < 20 {
            guard let card = app.state.card, let flashcard = app.state.flashcard, card.prompt == "Photosynthesis" else {
                try app.play(.right)
                continue
            }
            edited += 1
            app.voice.finish()
            clock.advance(1)
            app.listener.hear(flashcard.termFirst ? "plants using light to make sugar" : "photosynthesis")
            clock.advance(1.5)
            #expect(app.state.flashcard?.result == .right)
            clock.advance(1.1)
            app.voice.finish()
            clock.advance(1.1)
        }
        #expect(edited == 2)  // card 3, and the practice of card 2
        #expect(app.state.score?.right == 7 && app.state.score?.missed == [set.cards[1].id])
    }

    private enum Change: CaseIterable { case noTerm, noMeaning, deleted }

    /// The card where the user stopped cannot be asked any more, and neither can card 6. The round goes on without them.
    @Test(arguments: Change.allCases)
    private func emptiedOrDeletedFlashcards(change: Change) throws {
        let (first, set) = try leftOnCardThree(), ids = set.cards.map(\.id)
        for index in [5, 2] {
            switch change {
            case .noTerm: first.store.sets[0].cards[index].prompt = ""
            case .noMeaning: first.store.sets[0].cards[index].answer = " \n"
            case .deleted: first.store.sets[0].cards.remove(at: index)
            }
        }
        let app = try App(folder, [], clock)
        try app.start(app.keeper.continueRound(of: set.id))
        #expect(app.state.card?.id == ids[3] && app.state.number == 3 && app.state.total == 6)
        #expect(app.state.bar == [.right, .wrong, nil, nil, nil, nil])
        var asked: [UUID] = []
        while app.state.phase != .finished, asked.count < 20 {
            if !app.state.isPractice { asked.append(try #require(app.state.card).id) }
            try app.play(.right)
        }
        #expect(asked == [3, 4, 6, 7].map { ids[$0] })
        #expect(app.state.score?.total == 6 && app.state.score?.percent == 83 && app.state.score?.missed == [ids[1]])
        #expect(app.store.progress.cards.count == 6 && app.store.progress.places.isEmpty)
        #expect(app.store.sessions.map(\.answers.count) == [2, 4] && app.store.sessions.last?.finished == true)
    }

    /// The practice of an emptied card does not come either.
    @Test func theMissedFlashcardIsEmptied() throws {
        let (first, set) = try leftOnCardThree()
        first.store.sets[0].cards[1].answer = ""
        let app = try App(folder, [], clock)
        try app.start(app.keeper.continueRound(of: set.id))
        while app.state.phase == .question {
            #expect(app.state.card?.id != set.cards[1].id && !app.state.isPractice)
            try app.play(.right)
        }
        #expect(app.state.phase == .finished)
        // It cannot be asked, so there is no question about the scope.
        app.engine.exit()
        try app.start(app.keeper.newRound(of: set.id))
        #expect(app.state.phase == .question && app.state.total == 7)
    }

    @Test func everyFlashcardThatWasLeftIsEmptied() throws {
        let (first, set) = try leftOnCardThree()
        for index in 2..<8 { first.store.sets[0].cards[index].answer = " " }
        let app = try App(folder, [], clock)
        #expect(app.keeper.continueRound(of: set.id) == nil)
        try app.start(app.keeper.newRound(of: set.id))
        #expect(app.state.phase == .askingScope && app.state.missedCount == 1)
        app.engine.chooseScope(onlyMissed: false)
        #expect(app.state.total == 2)
        // The old round counted when the new one took its place.
        #expect(set.cards.prefix(2).map { Self.difficulty(app.store, $0.id) } == [35, 75])
    }

    /// The type changed: the flashcard is now true or false, and a true or false card is now a flashcard.
    @Test func aFlashcardGetsAnotherType() throws {
        var set = Self.set([Cards.osmosis, Cards.ion, Cards.dna, Cards.water])
        set.cards[2] = Card(id: Cards.dna.id, kind: .trueFalse, prompt: "DNA is a rock.", answer: "false", wrong: [])
        do {
            let app = try App(folder, [set], clock)
            try app.start(app.keeper.newRound(of: set.id))
            try app.play(.right)
            app.engine.exit()
            app.store.sets[0].cards[1] = Card(id: Cards.ion.id, kind: .trueFalse, prompt: "An ion has a charge.", answer: "true", wrong: [])
            app.store.sets[0].cards[2] = Cards.dna
        }
        let app = try App(folder, [], clock)
        try app.start(app.keeper.continueRound(of: set.id))
        #expect(app.state.flashcard == nil && app.state.answers == ["True", "False"])
        try app.play(.right)
        #expect(app.state.flashcard?.canListen == true && app.state.answers.isEmpty)
        try app.finish()
        #expect(app.state.score?.right == 4)
    }

    // MARK: Without a microphone

    /// No speech at all, or the user refused: Knew it and Missed it save the same things.
    @Test(arguments: [nil, .no, .notAsked] as [ListeningAccess?])
    func withoutAMicrophone(access: ListeningAccess?) throws {
        let set = Self.set(Array(Cards.all.prefix(8))), ids = set.cards.map(\.id)
        let app = try App(folder, [set], clock, access: access)
        try app.start(app.keeper.newRound(of: set.id))
        if access == .notAsked {
            #expect(app.state.phase == .permissionBox)
            app.engine.pause(.leftApp)  // the box makes it look like that
            clock.advance(20)           // no study time
            app.listener.answerBox(.no)
        }
        let bad: [UUID: Way] = [ids[1]: .notQuite, ids[7]: .skipped]
        var practice = 0
        while app.state.phase != .finished, practice < 20 {
            #expect(app.state.flashcard?.canListen == false)
            if app.state.isPractice { practice += 1 }
            try app.play(app.state.isPractice ? .notQuite : bad[try #require(app.state.card).id] ?? .right)
        }
        // Card 2 comes back after 3 to 5 others. Then at most two are left, so it does not come again.
        #expect(practice == 1)
        #expect(app.listener.asked == (access == .notAsked ? 1 : 0) && !app.log.lines.contains("micOn"))
        #expect((app.state.score?.right, app.state.score?.wrong, app.state.score?.skipped) == (6, 1, 1))
        let saved = Store(folder: folder.url, starterSets: [])
        #expect(Self.missed(saved) == [ids[1], ids[7]] && saved.progress.places.isEmpty)
        #expect(ids.map { Self.difficulty(saved, $0) } == [35, 75, 35, 35, 35, 35, 35, 60])
        #expect(saved.sessions.map(\.finished) == [true] && saved.sessions[0].answers.allSatisfy { isClose($0.seconds, 4) })
        // Right: 2 + 1 + 4, then 1.1 + 2 + 1.1. Missed it: 7 + 3, twice. The last card ends the time with its skip.
        #expect(isClose(saved.sessions[0].activeSeconds, 6 * 11.2 + 2 * 10 + 7))
    }

    /// iOS asks at the first flashcard, once, and then the card starts and can be answered by speaking.
    @Test func theMicrophoneIsAllowedOnTheWay() throws {
        let question = Card(id: UUID(), kind: .trueFalse, prompt: "Plants make sugar.", answer: "true", wrong: [])
        let set = Self.set([question, Cards.osmosis, Cards.ion])
        let app = try App(folder, [set], clock, access: .notAsked)
        try app.start(app.keeper.newRound(of: set.id))
        #expect(app.listener.asked == 0)
        try app.play(.right)
        #expect(app.state.phase == .permissionBox && app.state.number == 2)
        clock.advance(20)
        app.listener.answerBox(.ready)
        try app.finish()
        #expect(app.listener.asked == 1 && app.state.score?.right == 3)
        #expect(isClose(app.store.sessions[0].activeSeconds, 6.1 + 12.7 + 8.5))
    }

    // MARK: Practice never changes the score

    /// Random answers, corrections and closings, compared with a simple model: only first tries and corrected ones count.
    @Test func practiceNeverChangesTheScore() throws {
        var practices = 0, corrections = 0, closings = 0
        for seed in UInt64(1)...80 {
            var random = RepeatingRandom(state: seed &* 7919)
            let folder = try TestFolder(), set = Self.set(Array(Cards.all.shuffled(using: &random).prefix(Int.random(in: 4...13, using: &random))))
            let ids = set.cards.map(\.id)
            var app = try App(folder, [set], clock, random: seed)
            var tries: [UUID: Logic.Result] = [:]
            var played: [(card: UUID, isPractice: Bool, result: Logic.Result)] = []  // a corrected answer takes the place of the old one
            try app.start(app.keeper.newRound(of: set.id))
            for _ in 0..<200 where app.state.phase != .finished {
                let way = try #require(Way.allCases.randomElement(using: &random))
                let card = try #require(app.state.card).id, isPractice = app.state.isPractice, before = app.state.bar
                try app.play(way)
                played.append((card, isPractice, way.result))
                if isPractice {
                    practices += 1
                    #expect(app.state.phase == .question && app.state.bar == before, "seed \(seed)")
                } else {
                    #expect(tries[card] == nil && card == ids[tries.count], "seed \(seed)")
                    tries[card] = way.result
                }
                guard app.state.phase != .finished else { break }

                if Int.random(in: 0...4, using: &random) == 0 {
                    let next = app.state.card?.id, new = try #require(Way.allCases.randomElement(using: &random))
                    app.previous()
                    #expect(app.state.card?.id == card && app.state.isPractice == isPractice, "seed \(seed)")
                    try app.play(new)
                    #expect(app.state.card?.id == next, "back to the card the user came from, seed \(seed)")
                    played[played.count - 1].result = new.result
                    if !isPractice { tries[card] = new.result; corrections += 1 }
                }
                if Int.random(in: 0...5, using: &random) == 0 {
                    if Bool.random(using: &random) { app.engine.exit() }
                    app = try App(folder, [], clock, random: seed + UInt64(played.count))
                    try app.start(app.keeper.continueRound(of: set.id))
                    closings += 1
                }
                #expect(app.state.bar == ids.map { tries[$0] } && Self.missed(app.store) == Set(tries.filter { $0.value != .right }.keys), "seed \(seed)")
            }

            #expect(app.state.phase == .finished && tries.count == ids.count, "seed \(seed)")
            let missed = ids.filter { tries[$0] != .right }
            #expect(app.state.score?.missed == missed && app.state.score?.total == ids.count, "seed \(seed)")
            let saved = Store(folder: folder.url, starterSets: [])
            #expect(Self.missed(saved) == Set(missed) && saved.progress.places.isEmpty, "seed \(seed)")
            #expect(ids.allSatisfy { Self.difficulty(saved, $0) == [.right: 35, .wrong: 75, .skipped: 60][tries[$0]!] }, "seed \(seed)")
            #expect(saved.sessions.flatMap(\.answers).map(\.card) == ids && saved.sessions.filter(\.finished).count == 1, "seed \(seed)")
            #expect(saved.sessions.flatMap(\.answers).allSatisfy { $0.result == tries[$0.card] }, "seed \(seed)")

            // Practice: after 3 to 5 others, at most twice, only of a miss, and not when practice was skipped.
            for (place, turn) in played.enumerated() {
                let earlier = played[..<place].filter { $0.isPractice && $0.card == turn.card }.count
                let again = played[(place + 1)...].firstIndex { $0.card == turn.card }
                let comesBack = (turn.result == .wrong || turn.result == .skipped && !turn.isPractice) && earlier + (turn.isPractice ? 1 : 0) < 2
                if let again {
                    #expect(comesBack && played[again].isPractice && (3...5).contains(again - place - 1), "seed \(seed), place \(place)")
                } else if comesBack {
                    // After the last new card the round is over, so with four new ones left it always comes back in time.
                    #expect(played[(place + 1)...].filter { !$0.isPractice }.count < 4, "seed \(seed), place \(place)")
                }
            }
        }
        #expect(practices > 150 && corrections > 50 && closings > 50, "\(practices) \(corrections) \(closings)")
    }
}
