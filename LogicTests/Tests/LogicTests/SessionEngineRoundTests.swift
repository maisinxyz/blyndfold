import Foundation
import Testing
@testable import Logic

/// A whole round: scope, answers, practice, previous question, Continue, finishing and time (engineering-spec 3.2 to 3.5).
@MainActor
struct SessionEngineRoundTests {
    private func place(_ cards: [Card], position: Int, answers: [AnswerRecord]) -> Place {
        Place(set: UUID(), kind: .wholeSet, queue: cards.map(FakePicker.entry), position: position,
              answers: answers, activeSeconds: 50, saved: Date(timeIntervalSince1970: 0))
    }
    private func answer(_ card: Card, _ result: Logic.Result) -> AnswerRecord {
        AnswerRecord(card: card.id, result: result, seconds: 1, peeled: false, corrected: false, mode: .manual)
    }

    // MARK: Scope

    @Test func scopeIsOnlyAskedWhenItMakesSense() {
        let cards = Bench.cards(.trueFalse, .trueFalse)
        let missed: Set = [cards[1].id]
        let bench = Bench()
        #expect(bench.after { bench.engine.start(Bench.request(cards, missed: missed)) } == "say You missed 1 last time. > askingScope")
        #expect(bench.state.missedCount == 1 && bench.state.total == 2 && bench.state.name == "Biology")
        bench.engine.exit()
        #expect(bench.keeper.events == [])  // nothing started, nothing saved

        for request in [
            Bench.request(cards), Bench.request(cards, missed: [UUID()]),  // a missed card that is gone
            Bench.request(cards, kind: .missedOnly, missed: missed), Bench.request(cards, kind: .picked, missed: missed),
            Bench.request(cards, missed: missed, place: place(cards, position: 0, answers: [])),
        ] {
            #expect(bench.after { bench.engine.start(request) } == "say Q1 > question")
            bench.engine.exit()
        }
    }

    @Test func onlyTheMissedIsARoundOfItsOwn() {
        let cards = Bench.cards(.trueFalse, .multipleChoice, .trueFalse)
        let bench = Bench()
        bench.engine.start(Bench.request(cards, missed: [cards[0].id, cards[2].id]))
        bench.engine.chooseScope(onlyMissed: true)
        #expect(bench.state.roundKind == .missedOnly)  // the exit card needs it (ui-spec 4.9)
        #expect(bench.last.kind == .missedOnly && bench.last.queue.map(\.card) == [cards[0].id, cards[2].id])
        #expect(bench.keeper.events == ["started"])
    }

    /// In manual mode the buttons answer, so nothing is said about nodding.
    @Test(arguments: [(AnswerMode.manual, ""), (.camera, "Nod"), (.airPods, "Nod")])
    func theVoiceOnlyOffersANodWhenAHeadIsRead(mode: AnswerMode, nod: String) {
        let cards = Bench.cards(.trueFalse, .trueFalse, .trueFalse)
        for (missed, which) in [(1, "that one"), (2, "those")] {
            let bench = Bench()
            bench.engine.mode = mode
            bench.engine.start(Bench.request(cards, missed: Set(cards.prefix(missed).map(\.id))))
            #expect(bench.log.lines == ["say You missed \(missed) last time." + (nod.isEmpty ? "" : " \(nod) for only \(which). Shake for the whole set.")])
        }
    }

    @Test func silenceAtTheScopeQuestion() {
        let cards = Bench.cards(.trueFalse)
        let words = "say You missed 1 last time. Nod for only that one. Shake for the whole set."
        let bench = Bench()
        bench.engine.mode = .camera
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        #expect(bench.after { bench.clock.advance(20) } == " > askingScope")
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(8) } == "\(words) > askingScope")
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(60) } == " > askingScope")
        #expect(bench.clock.running == 0)
        #expect(bench.after { bench.head(.nod) } == "say Q1 > question")
    }

    // MARK: Answers

    @Test func anAnswerIsSavedWithItsTimeAndMode() {
        let bench = Bench()
        bench.engine.mode = .camera
        bench.start(.multipleChoice, .trueFalse, .trueFalse, .trueFalse)
        bench.voice.finish()          // option A starts: movements can count
        bench.clock.advance(2)
        bench.head(.turnRight)
        bench.clock.advance(1.5)
        bench.head(.nod, end: bench.clock.now - 0.5)
        bench.clock.advance(1.1)
        bench.clock.advance(3)
        bench.engine.tapAnswer(1)     // before anything could count
        bench.clock.advance(1.1)
        bench.play(to: .window)
        bench.head(.nod, end: bench.clock.now - 5)
        let answers = bench.last.answers
        #expect(answers.map(\.seconds) == [3, 0, 0])
        #expect(answers.map(\.result) == [.right, .wrong, .right])
        #expect(answers.allSatisfy { $0.mode == .camera && !$0.corrected && !$0.peeled })
        #expect(bench.last.position == 3)
        #expect(bench.state.bar == [.right, .wrong, .right, nil])
        #expect(bench.state.number == 3 && bench.state.total == 4)
    }

    @Test func aCheckedAnswerEndsWithItsOwnMovement() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse)
        bench.play(to: .window)
        bench.clock.advance(2)
        bench.head(.nod, confidence: 0)
        bench.clock.advance(3)
        bench.engine.confirm(true)
        #expect(bench.last.answers[0].seconds == 2)
    }

    @Test func theScreenSeesWhatWasPicked() {
        let bench = Bench()
        bench.start(.trueFalse)
        #expect(bench.state.answers == ["True", "False"])
        bench.engine.tapAnswer(1)
        #expect(bench.state.picked?.answer == 1 && bench.state.picked?.isRight == false)
        #expect(bench.vibration.felt.last == "wrong")
    }

    @Test func theLastAnswerFinishesTheRound() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse, .trueFalse)
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)
        bench.engine.skip()
        #expect(bench.after { bench.engine.tapAnswer(1) } == "wrong > feedback")
        #expect(bench.keeper.events == ["started", "right", "skipped", "wrong", "finished"])
        #expect(bench.after { bench.clock.advance(1.1) } == "setFinished > finished")
        #expect(bench.state.score == Score(bench.last.answers) && bench.state.score?.total == 3)
        bench.engine.exit()
        #expect(bench.state.phase == .idle && bench.keeper.events.count == 5)
    }

    @Test func skippingTheLastCard() {
        let bench = Bench()
        bench.start(.multipleChoice)
        #expect(bench.after { bench.engine.skip() } == "setFinished > finished")
        #expect(bench.keeper.events == ["started", "skipped", "finished"])
    }

    @Test func studyMissedAndStudyAgain() {
        let bench = Bench()
        bench.start(.trueFalse)
        bench.engine.skip()
        #expect(bench.after { bench.engine.studyMissed() } == " > finished")  // nothing to play
        bench.keeper.next = Bench.request(Bench.cards(.trueFalse, .trueFalse), kind: .missedOnly)
        let session = bench.last.session
        #expect(bench.after { bench.engine.studyMissed() } == "say Q1 > question")
        #expect(bench.last.session != session && bench.state.score == nil)
        bench.engine.skip()
        bench.engine.skip()
        bench.engine.studyAgain()
        #expect(bench.keeper.askedForMissed == [true, true, false])
    }

    @Test func aStartDuringARoundIsIgnored() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .window)
        #expect(bench.after { bench.start(.multipleChoice) } == " > window")
        #expect(bench.keeper.events == ["started", "right"])
    }

    // MARK: Practice

    @Test func practiceIsHeardOnOneSideAndNeverScored() {
        let bench = Bench(picker: FakePicker(practiceAfter: 1))
        bench.start(.thisOrThat, .trueFalse, .trueFalse)
        bench.engine.tapAnswer(0)                       // wrong, so it comes back after card 2
        bench.clock.advance(1.1)
        bench.engine.tapAnswer(0)
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q1 (right) > question")
        #expect(bench.state.isPractice && bench.state.number == 2 && bench.state.total == 3)
        #expect(bench.after { bench.voice.finish() } == "say L (left) > option")
        #expect(bench.after { bench.voice.finish() } == "say R (right) > option")
        #expect(bench.after { bench.engine.tapAnswer(1) } == "right(inARow: 2) > feedback")
        #expect(bench.state.bar == [.wrong, .right, nil])
        bench.clock.advance(1.1)
        #expect(bench.state.number == 3 && !bench.state.isPractice)
        #expect(bench.keeper.events == ["started", "wrong", "right", "moved"])
        #expect(bench.last.answers.count == 2 && bench.last.position == 3)
    }

    @Test func practiceStillWaitingIsDropped() {
        let bench = Bench(picker: FakePicker(practiceAfter: 1))
        bench.start(.trueFalse, .trueFalse)
        bench.engine.skip()
        bench.engine.tapAnswer(0)
        #expect(bench.keeper.events == ["started", "skipped", "right", "finished"])
        bench.clock.advance(1.1)
        #expect(bench.state.score?.right == 1 && bench.state.score?.skipped == 1)
    }

    // MARK: Right answers in a row

    @Test func rightInARowStartsOverAfterASkip() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse, .trueFalse, .trueFalse)
        #expect(bench.after { bench.engine.tapAnswer(0) } == "right(inARow: 1) > feedback")
        bench.clock.advance(1.1)
        #expect(bench.after { bench.engine.tapAnswer(0) } == "right(inARow: 2) > feedback")
        #expect(bench.vibration.felt.contains("right 2"))
        bench.clock.advance(1.1)
        bench.engine.skip()
        #expect(bench.after { bench.engine.tapAnswer(0) } == "right(inARow: 1) > feedback")
    }

    @Test func aCorrectionCountsTheRowAgain() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse, .trueFalse)
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)
        bench.engine.tapAnswer(1)
        bench.clock.advance(1.1)
        bench.finger(.turnLeft)
        #expect(bench.after { bench.engine.tapAnswer(0) } == "right(inARow: 2) > feedback")
        bench.clock.advance(1.1)
        #expect(bench.after { bench.engine.tapAnswer(0) } == "right(inARow: 3) > feedback")
    }

    // MARK: Previous question

    @Test func previousQuestionReplacesTheAnswerOnce() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse, .trueFalse)
        bench.play(to: .window)
        bench.head(.shake)
        bench.clock.advance(1.1)
        bench.play(to: .window)
        bench.head(.turnLeft)
        #expect(bench.state.number == 1 && bench.state.bar == [.wrong, nil, nil])
        #expect(bench.last.position == 0 && bench.last.queue.map(\.usedPrevious) == [false, true, false])
        #expect(bench.last.queue.map(\.isCorrecting) == [true, false, false])
        #expect(bench.last.answers.map(\.result) == [.wrong])  // the old answer still stands
        bench.play(to: .window)
        #expect(bench.after { bench.head(.turnLeft) } == " > window")  // not while correcting
        bench.head(.nod)
        #expect(bench.last.answers.map(\.result) == [.right] && bench.last.answers[0].corrected)
        #expect(bench.last.position == 1)
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q2 > question")
        #expect(bench.keeper.events == ["started", "wrong", "moved", "right corrected"])
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)
        bench.play(to: .window)
        #expect(bench.after { bench.head(.turnLeft) } == "gotIt, say Q2 > question")  // once for each question
    }

    @Test func goingBackCanStillTurnTheOldAnswerIntoASkip() {
        let bench = Bench()
        bench.stand(.trueFalse, in: .window)
        bench.head(.turnLeft)
        #expect(bench.after { bench.engine.skip() } == "say Q2 > question")
        #expect(bench.keeper.events == ["started", "right", "moved", "skipped corrected"])
    }

    @Test func goingBackToPracticeChangesNoAnswers() {
        let bench = Bench(picker: FakePicker(practiceAfter: 1))
        bench.start(.trueFalse, .trueFalse, .trueFalse)
        bench.engine.skip()
        bench.engine.skip()           // the queue is now 1, 2, 1 again, 2 again, 3
        bench.engine.tapAnswer(1)     // practice of card 1
        bench.clock.advance(1.1)
        bench.finger(.turnLeft)
        #expect(bench.state.isPractice)
        bench.engine.tapAnswer(0)
        #expect(bench.last.answers.map(\.result) == [.skipped, .skipped])
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q2 (right) > question")
        #expect(bench.keeper.events == ["started", "skipped", "skipped", "moved", "moved", "moved"])
    }

    // MARK: Continue

    @Test func continueGoesOnWhereItWas() {
        let cards = Bench.cards(.trueFalse, .multipleChoice, .trueFalse)
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: place(cards, position: 1, answers: [answer(cards[0], .wrong)])))
        #expect(bench.log.lines == ["say Q2"])
        #expect(bench.state.number == 2 && bench.state.total == 3 && bench.state.bar == [.wrong, nil, nil])
        bench.clock.advance(4)
        bench.engine.pause(.button)
        #expect(bench.last.roundSeconds == 54 && bench.last.sessionSeconds == 4)
        #expect(bench.keeper.events == ["started", "paused"])
    }

    /// Opens the last snapshot again, as after the app was closed. `position`: where the user flipped to on Study.
    private func again(_ old: Bench, _ cards: [Card], position: Int? = nil) -> Bench {
        var saved = place(cards, position: position ?? old.last.position, answers: old.last.answers)
        saved.queue = old.last.queue
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: saved))
        return bench
    }

    @Test func flippingBackKeepsTheFirstTry() {
        let cards = Bench.cards(.trueFalse, .trueFalse, .trueFalse)
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: place(cards, position: 0, answers: [answer(cards[1], .wrong)])))
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)
        #expect(bench.after { bench.engine.tapAnswer(0) } == "right(inARow: 2) > feedback")  // asked and heard as always
        #expect(bench.state.bar == [.right, .wrong, nil])
        bench.clock.advance(1.1)
        bench.engine.tapAnswer(0)
        #expect(bench.keeper.events == ["started", "right", "moved", "right", "finished"])
        #expect(bench.last.answers.count == 3 && bench.last.answers.first { $0.card == cards[1].id }?.result == .wrong)
    }

    /// The last card was deleted after the user flipped back: nothing new is answered, but the round must end.
    @Test func aRoundCanEndOnACardThatKeepsItsAnswer() {
        let cards = Bench.cards(.trueFalse)
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: place(cards, position: 0, answers: [answer(cards[0], .wrong)])))
        #expect(bench.after { bench.engine.skip() } == "setFinished > finished")
        #expect(bench.keeper.events == ["started", "moved", "finished"] && bench.state.score?.wrong == 1)
    }

    @Test func aCorrectionGoesOnAfterTheAppWasClosed() {
        let cards = Bench.cards(.trueFalse, .trueFalse, .trueFalse)
        let first = Bench()
        first.engine.start(Bench.request(cards))
        first.engine.tapAnswer(1)
        first.clock.advance(1.1)
        first.finger(.turnLeft)
        let second = again(first, cards)
        #expect(second.state.number == 1)
        second.engine.tapAnswer(0)
        #expect(second.keeper.events == ["started", "right corrected"] && second.last.answers.count == 1)
        second.clock.advance(1.1)
        #expect(second.after { second.finger(.turnLeft) } == " > question")  // still only once
    }

    /// The card the user came from was deleted before Continue. The mark on this card is enough.
    @Test func aCorrectionCountsWhenTheNextCardIsGone() {
        let cards = Bench.cards(.trueFalse, .thisOrThat, .trueFalse)
        var broken = cards
        broken[1].wrong = []
        for left in [[cards[0], cards[2]], broken] {
            let first = Bench()
            first.engine.start(Bench.request(cards))
            first.engine.tapAnswer(1)
            first.clock.advance(1.1)
            first.finger(.turnLeft)
            let second = again(first, left)
            second.engine.tapAnswer(0)
            #expect(second.keeper.events == ["started", "right corrected"])
            #expect(second.last.answers.map(\.result) == [.right])
        }
    }

    /// A correction is left open, the user flips on, answers, and flips back: that is flipping, no correction any more.
    @Test func flippingOnEndsACorrection() {
        let cards = Bench.cards(.trueFalse, .trueFalse, .trueFalse)
        let first = Bench()
        first.engine.start(Bench.request(cards))
        first.engine.tapAnswer(1)
        first.clock.advance(1.1)
        first.finger(.turnLeft)
        let second = again(first, cards, position: 1)
        second.engine.tapAnswer(0)
        let third = again(second, cards, position: 0)
        third.engine.tapAnswer(0)
        #expect(third.keeper.events == ["started", "moved"] && third.last.answers.map(\.result) == [.wrong, .right])
    }

    /// The marks of an old correction must not make a flipped back card look like one that is being corrected.
    @Test(arguments: [0, 1, 2])
    func flippingBackAfterCorrectionsKeepsThem(position: Int) {
        let cards = Bench.cards(.trueFalse, .trueFalse, .trueFalse, .trueFalse)
        let first = Bench()
        first.engine.start(Bench.request(cards))
        first.engine.tapAnswer(1)
        first.clock.advance(1.1)
        for _ in 0..<2 {                // corrects card 1 from card 2, then card 2 from card 3
            first.finger(.turnLeft)
            first.engine.tapAnswer(0)
            first.clock.advance(1.1)
            first.engine.tapAnswer(1)
            first.clock.advance(1.1)
        }
        #expect(first.last.answers.map(\.result) == [.right, .right, .wrong])
        let second = again(first, cards, position: position)
        while second.state.number < 4 {
            second.engine.skip()
            #expect(second.last.answers.map(\.result) == [.right, .right, .wrong])
        }
        second.engine.tapAnswer(0)
        #expect(second.keeper.events.suffix(2) == ["right", "finished"])
    }

    /// Flip back, then Previous question, then on: the marks of before are no correction either.
    @Test func previousQuestionAfterFlippingBack() {
        let cards = Bench.cards(.trueFalse, .trueFalse, .trueFalse, .trueFalse)
        let first = Bench()
        first.engine.start(Bench.request(cards))
        for _ in 0..<2 { first.engine.skip() }
        first.finger(.turnLeft)         // card 2 from card 3
        first.engine.skip()
        first.engine.skip()
        let second = again(first, cards, position: 1)
        second.finger(.turnLeft)
        second.engine.tapAnswer(0)      // card 1 is corrected
        second.clock.advance(1.1)
        for _ in 0..<2 { second.engine.tapAnswer(0); second.clock.advance(1.1) }
        #expect(second.last.answers.map(\.result) == [.right, .skipped, .skipped])
    }

    @Test func thePickerHearsTheDifficulty() {
        let cards = Bench.cards(.trueFalse, .trueFalse)
        for old in [nil, place(cards, position: 0, answers: [])] {
            let picker = FakePicker()
            let bench = Bench(picker: picker)
            var request = Bench.request(cards, place: old)
            request.difficulty = [cards[1].id: 0.9]
            for inSetOrder in [false, true] {
                request.inSetOrder = inSetOrder
                bench.engine.start(request)
                bench.engine.tapAnswer(0)
                bench.engine.exit()
            }
            #expect(picker.difficulties.seen == [[cards[1].id: 0.9], [:]])  // in set order nothing may move
        }
    }

    /// Such as a this or that card without a second answer.
    @Test func cardsThatCannotBeAskedDoNotStartARound() {
        var broken = Bench.cards(.thisOrThat, .multipleChoice)
        for index in broken.indices { broken[index].wrong = [] }
        let missed = Set(broken.map(\.id))
        for picker in [FakePicker() as any CardPicking, CardPicker()] {
            let bench = Bench(picker: picker)
            #expect(bench.after { bench.engine.start(Bench.request(broken, missed: missed)) } == " > idle")
            #expect(bench.keeper.events == [])
            bench.engine.start(Bench.request(broken + Bench.cards(.trueFalse), missed: missed))
            #expect(bench.state.phase == .question && bench.state.total == 1)
        }
    }

    @Test func aRoundThatBeginsInTheMiddleHasNoPreviousQuestion() {
        // The first five Biology cards were another round (engineering-spec 4.3).
        let cards = Bench.cards(.trueFalse, .trueFalse)
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: place(cards, position: 1, answers: [])))
        #expect(bench.after { bench.finger(.turnLeft) } == " > question")
        bench.engine.tapAnswer(0)
        #expect(bench.last.answers.count == 1 && bench.keeper.events.last == "finished")
    }

    @Test func aPlaceWithNothingLeftIsFinished() {
        let cards = Bench.cards(.trueFalse)
        let full = place(cards, position: 1, answers: [answer(cards[0], .right)])
        for (request, picker) in [
            (Bench.request(cards, place: full), FakePicker() as any CardPicking),
            (Bench.request(cards, place: full), CardPicker()),
        ] {
            let bench = Bench(picker: picker)
            bench.engine.start(request)
            #expect(bench.log.lines == ["setFinished"] && bench.state.phase == .finished)
            #expect(bench.keeper.events == ["started", "finished"])
        }
    }

    /// Its cards are gone, cannot be asked, or are flashcards with an empty side, and nothing was answered: no round, and no streak day for it.
    @Test func aPlaceWithNothingToAskAndNoAnswersDoesNotStart() {
        let cards = Bench.cards(.thisOrThat, .flashcard)
        var broken = cards
        broken[0].wrong = []
        broken[1].answer = " "
        let answered = place(cards, position: 1, answers: [answer(cards[0], .right)])
        for (request, picker) in [
            (Bench.request(broken, place: place(cards, position: 0, answers: [])), FakePicker() as any CardPicking),
            (Bench.request(broken, place: place(cards, position: 0, answers: [])), CardPicker()),
            (Bench.request([], place: answered), CardPicker()),  // the answers of deleted cards go too
        ] {
            let bench = Bench(picker: picker)
            #expect(bench.after { bench.engine.start(request) } == " > idle")
            #expect(bench.keeper.events == [] && bench.state.name == "" && bench.clock.running == 0)
        }
    }

    @Test(arguments: [-3, 99])
    func aBrokenPositionDoesNotCrash(position: Int) {
        let cards = Bench.cards(.trueFalse)
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: place(cards, position: position, answers: [])))
        #expect(bench.state.phase == (position < 0 ? .question : .idle))
    }

    @Test func leavingHandsOverThePlace() {
        let bench = Bench()
        bench.stand(.multipleChoice, in: .option)
        bench.engine.exit()
        #expect(bench.sounds.calls.last == "stop" && bench.vibration.felt.last == "stop")
        #expect(bench.keeper.events == ["started", "right", "left"])
        #expect(bench.last.position == 1 && bench.last.answers.count == 1)
        #expect(!bench.voice.isReading && bench.clock.running == 0 && bench.state.card == nil)
    }

    // MARK: With the real card picker

    /// Every new card wrong, every practice right, with a correction and a Continue on the way.
    @Test(arguments: 1...20)
    func aWholeRoundWithTheRealPicker(seed: Int) {
        let cards = (1...12).map { Bench.card([.multipleChoice, .trueFalse, .thisOrThat][$0 % 3], $0) }
        func bench() -> Bench { Bench(picker: CardPicker(random: RepeatingRandom(state: UInt64(seed)))) }
        /// Answers through the state only, as a screen does.
        func play(_ bench: Bench, right: Bool) {
            guard let card = bench.state.card else { return }
            let good = bench.state.answers.firstIndex { $0.lowercased() == card.answer.lowercased() } ?? -1
            bench.engine.tapAnswer(right ? good : (good == 0 ? 1 : 0))
            #expect(bench.state.picked?.isRight == right)
            bench.clock.advance(1.1)
        }
        let first = bench()
        first.engine.start(Bench.request(cards))
        for _ in 0..<5 { play(first, right: first.state.isPractice) }
        first.engine.exit()
        let left = first.last
        let saved = Place(set: UUID(), kind: left.kind, queue: left.queue, position: left.position, answers: left.answers,
                          activeSeconds: left.roundSeconds, saved: Date(timeIntervalSince1970: 0))
        let second = bench()
        second.engine.start(Bench.request(cards, place: saved))
        var turns = 0, practice = 0
        while second.state.phase != .finished, turns < 60 {
            if second.state.isPractice { practice += 1 }
            play(second, right: second.state.isPractice)
            turns += 1
        }
        #expect(practice > 0)
        #expect(second.state.score?.wrong == 12 && second.state.score?.total == 12)
        #expect(second.state.bar.count == 12 && second.keeper.events.last == "finished")
    }

    /// After a correction the session goes on where it was (3.2). Random rounds with hard cards, practice and corrections.
    /// Between two answers the app can close, cards can be deleted, and other rounds can make cards harder or easier.
    @Test(arguments: [false, true])
    func afterACorrectionTheSameQuestionComesBack(reopens: Bool) throws {
        var corrections = 0, fromPractice = 0, moved = 0
        for seed in UInt64(1)...600 {
            var random = RepeatingRandom(state: seed &* 7919)
            var cards = (1...Int.random(in: 5...20, using: &random)).map { Bench.card(.trueFalse, $0) }
            func request(_ place: Place? = nil) -> RoundRequest {
                var request = Bench.request(cards, place: place)
                request.inSetOrder = false
                request.difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, Bool.random(using: &random) ? 0.9 : 0.2) })
                return request
            }
            func answer(_ bench: Bench) {
                switch Int.random(in: 0...2, using: &random) {
                case 0: bench.engine.skip()
                case let tap: bench.engine.tapAnswer(tap - 1)
                }
                if bench.state.phase == .feedback { bench.clock.advance(1.1) }
            }
            var bench = Bench(picker: CardPicker(random: RepeatingRandom(state: seed)))
            bench.engine.start(request())
            var turns = 0
            while bench.state.phase == .question, turns < 200 {
                turns += 1
                if reopens, Int.random(in: 0...2, using: &random) == 0 {
                    bench.engine.exit()
                    let left = bench.last, done = Set(left.queue[...left.position].map(\.card))
                    if Bool.random(using: &random), let index = cards.indices.randomElement(using: &random),
                       !done.contains(cards[index].id) || cards.count > 8 { cards.remove(at: index) }
                    let place = Place(set: UUID(), kind: .wholeSet, queue: left.queue, position: left.position, answers: left.answers,
                                      activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
                    bench = Bench(picker: CardPicker(random: RepeatingRandom(state: seed &+ UInt64(turns))))
                    bench.engine.start(request(place))
                    guard bench.state.phase == .question else { break }
                }
                let before = bench.last, cameFrom = before.queue[before.position]
                bench.finger(.turnLeft)
                guard bench.last.position == before.position - 1 else { answer(bench); continue }
                answer(bench)
                corrections += 1
                if cameFrom.isPractice { fromPractice += 1 }
                let back = bench.last.queue[bench.last.position]
                if back.card != cameFrom.card || back.isPractice != cameFrom.isPractice || !back.usedPrevious
                    || bench.state.card?.id != cameFrom.card { moved += 1 }
                answer(bench)
            }
            #expect(bench.state.phase == .finished, "seed \(seed)")
        }
        #expect(corrections > 1000 && fromPractice > 100)
        #expect(moved == 0, "of \(corrections)")
    }

    // MARK: Flashcards with an empty side

    @Test func flashcardsWithAnEmptySideAreLeftOut() {
        var cards = Bench.cards(.flashcard, .trueFalse, .flashcard, .trueFalse)
        cards[0].answer = ""
        cards[2].prompt = " "
        let bench = Bench()
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        #expect(bench.log.lines == ["say Q2"] && bench.state.total == 2)
        bench.engine.exit()
        #expect(bench.after { bench.engine.start(Bench.request([cards[0]])) } == " > idle")
        #expect(bench.after { bench.engine.start(Bench.request([])) } == " > idle")
        let saved = place(cards, position: 2, answers: [answer(cards[1], .right)])
        #expect(bench.after { bench.engine.start(Bench.request(cards, place: saved)) } == "say Q4 > question")
        #expect(bench.state.number == 2 && bench.last.position == 1)
    }

    // MARK: Voice

    @Test func withoutHeadphonesTheVoiceSaysTheSides() {
        let bench = Bench(picker: FakePicker(practiceAfter: 1))
        bench.engine.hasHeadphones = false
        bench.start(.thisOrThat, .trueFalse, .trueFalse)
        #expect(bench.after { bench.voice.finish() } == "say Left: L > option")
        #expect(bench.after { bench.voice.finish() } == "say Right: R > option")
        bench.engine.skip()
        bench.engine.skip()
        #expect(bench.log.lines.last == "say Q1")  // practice, but there is only one speaker
    }

    @Test func voiceSpeedGoesToTheVoice() {
        let bench = Bench()
        bench.engine.voiceSpeed = .fast
        #expect(bench.voice.speed == .fast)
    }

    // MARK: Time

    @Test func activeTimeLeavesOutPausesBoxesAndTheEnd() {
        let cards = Bench.cards(.trueFalse, .trueFalse)
        let bench = Bench()
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        bench.clock.advance(30)       // the scope question
        bench.engine.chooseScope(onlyMissed: false)
        bench.clock.advance(2)
        bench.engine.pause(.button)
        bench.clock.advance(100)
        bench.engine.resume()
        bench.clock.advance(3)
        bench.engine.permissionBox(isOpen: true)
        bench.clock.advance(100)
        bench.engine.permissionBox(isOpen: false)
        bench.engine.skip()
        bench.clock.advance(4)
        bench.engine.tapAnswer(0)
        bench.clock.advance(50)
        #expect(bench.last.sessionSeconds == 9 && bench.last.roundSeconds == 9)
    }

    // MARK: Pocket mode

    private func finishedInPocket() -> Bench {
        let bench = Bench()
        bench.engine.mode = .airPods
        bench.engine.pocketMode = true
        bench.start(.trueFalse, .trueFalse)
        bench.engine.skip()
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)
        return bench
    }

    @Test func pocketModeSaysTheScoreAndTheOfferEndsByItself() {
        let bench = finishedInPocket()
        #expect(bench.state.phase == .finished && bench.state.head == [])
        #expect(bench.after { bench.clock.advance(1.5) } == "say 1 of 2 right. Nod to go again. > finished")
        bench.voice.finish()
        #expect(bench.after { bench.clock.advance(7.9) } == " > finished")
        // Everything stops, but Set finished is still there when the phone comes out (Vince, 2026-12-24).
        #expect(bench.state.head == [.nod])
        bench.sounds.calls = []
        #expect(bench.after { bench.clock.advance(0.1) } == " > finished")
        #expect(bench.sounds.calls == ["stop"] && !bench.voice.isReading && bench.clock.running == 0)
        #expect(bench.state.head == [] && !bench.state.keepsScreenOn)
        bench.keeper.next = Bench.request(Bench.cards(.trueFalse))
        #expect(bench.after { bench.head(.nod) } == " > finished" && bench.keeper.askedForMissed == [])
        #expect(bench.after { bench.clock.advance(60) } == " > finished")
        #expect(bench.keeper.events.last == "finished")
        #expect(bench.state.page?.title == "Set finished" && bench.state.score?.right == 1)
        #expect(bench.after { bench.engine.studyMissed() } == "say Q1 > question")  // the buttons still work
    }

    @Test func aNodInPocketModeGoesAgain() {
        let bench = finishedInPocket()
        bench.clock.advance(1.5)
        #expect(bench.state.head == [.nod] && bench.state.finger == [])
        #expect(bench.after { bench.head(.shake) } == " > finished")
        bench.keeper.next = Bench.request(Bench.cards(.trueFalse))
        #expect(bench.after { bench.head(.nod) } == "say Q1 > question")
        #expect(bench.keeper.askedForMissed == [false])
    }

    @Test func aNodInPocketModeAsksWhichCardsWhenSomeWereMissed() {
        let bench = finishedInPocket()
        bench.clock.advance(1.5)
        let cards = Bench.cards(.trueFalse, .trueFalse)
        bench.keeper.next = Bench.request(cards, missed: [cards[0].id])
        #expect(bench.after { bench.head(.nod) }
            == "say You missed 1 last time. Nod for only that one. Shake for the whole set. > askingScope")
    }

    @Test func leavingPocketModeOrTheAppStopsTheOffer() {
        let stops: [(Bench) -> Void] = [
            { $0.engine.pocketMode = false }, { $0.engine.pause(.leftApp) }, { $0.voice.cutOff() },
        ]
        for stop in stops {
            let bench = finishedInPocket()
            bench.clock.advance(1.5)
            stop(bench)
            #expect(!bench.voice.isReading && bench.state.head == [])
            #expect(bench.after { bench.clock.advance(60) } == " > finished")
        }
        let early = finishedInPocket()  // before the words
        early.engine.pocketMode = false
        #expect(early.after { early.clock.advance(60) } == " > finished")
    }

    // MARK: Being called at odd moments

    @Test func aScreenMayCallTheEngineWhileItListens() {
        let bench = Bench()
        var seen: [SessionPhase] = []
        bench.engine.onChange = { [weak engine = bench.engine] state in
            seen.append(state.phase)
            if state.phase == .question { engine?.pause(.leftApp) }
        }
        bench.start(.trueFalse)
        #expect(seen == [.question, .paused] && bench.keeper.events == ["started", "paused"])
    }

    @Test func nothingKeepsTheEngineAlive() {
        let clock = FakeClock(), log = OutputLog()
        let voice = FakeVoice(log: log)
        weak var gone: SessionEngine?
        func use() {
            let engine = SessionEngine(voice: voice, sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                       picker: FakePicker(), keeper: FakeKeeper())
            engine.start(Bench.request(Bench.cards(.trueFalse)))
            voice.finish()  // now a timer runs
            gone = engine
        }
        use()
        #expect(gone == nil)
        clock.advance(10)
    }

    @Test func theLiveClockRunsLaterAndCanBeCancelled() async {
        let clock = LiveClock()
        #expect(abs(clock.now - ProcessInfo.processInfo.systemUptime) < 1)
        var ran: [String] = []
        clock.after(0) { ran.append("cancelled") }.cancel()
        await withCheckedContinuation { done in
            _ = clock.after(0) { ran.append("ran"); done.resume() }
            #expect(ran == [])
        }
        #expect(ran == ["ran"])
    }
}
