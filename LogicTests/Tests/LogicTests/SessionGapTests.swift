import Foundation
import Testing
@testable import Logic

/// Rules of a session that worked but had no test, found by the check of modules 5 and 7 (work/reports/26-*.md).
@MainActor
struct SessionGapTests {
    private func standing(_ kind: CardKind, _ phase: SessionPhase) -> Bench {
        let bench = Bench()
        bench.stand(kind, in: phase)
        return bench
    }

    // MARK: Movements

    /// 4.4, nod and shake on true or false. Every other test of them has a true statement.
    @Test(arguments: [false, true])
    func onAFalseStatementAShakeIsRight(byFinger: Bool) {
        for (gesture, expected) in [(Gesture.nod, "wrong > feedback"), (.shake, "right(inARow: 1) > feedback")] {
            var card = Bench.card(.trueFalse, 1)
            card.answer = "false"
            let bench = Bench()
            bench.engine.start(Bench.request([card]))
            bench.play(to: .window)
            #expect(bench.after { if byFinger { bench.finger(gesture) } else { bench.head(gesture) } } == expected)
            #expect(bench.state.picked?.answer == (gesture == .nod ? 0 : 1))
        }
    }

    /// 4.4, "Turn left, Previous already used or first card": ignored, so the 8 s go on too.
    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat])
    func aTurnLeftThatLeadsNowhereGivesNoNewEightSeconds(kind: CardKind) {
        let bench = Bench()
        bench.start(kind, .trueFalse)
        bench.play(to: .window)
        bench.clock.advance(7)
        #expect(bench.after { bench.head(.turnLeft) } == " > window")
        #expect(bench.after { bench.clock.advance(1) } == "say Q1 > question")
    }

    /// 4.4, turn left: at option 2 it is the option before, also when Previous question is used up.
    @Test func turnLeftAtTheSecondOptionWorksWithPreviousUsed() {
        let bench = standing(.multipleChoice, .window)
        bench.head(.turnLeft)       // back to card 1
        bench.engine.tapAnswer(0)
        bench.clock.advance(1.1)    // card 2 again, Previous is used
        bench.play(to: .window)
        bench.head(.turnRight)
        bench.voice.finish()
        #expect(bench.after { bench.head(.turnLeft) } == "gotIt, say A > option")
        bench.voice.finish()
        #expect(bench.after { bench.head(.turnLeft) } == " > window")
    }

    /// 4.4, head down on true or false: the statement, 1 s, Answer now and the window again.
    @Test func afterRepeatATrueOrFalseWaitsOneSecondAgain() {
        let bench = standing(.trueFalse, .window)
        bench.head(.headDown)
        #expect(bench.after { bench.voice.finish(); bench.clock.advance(0.9) } == " > question")
        #expect(bench.state.head == [])
        #expect(bench.after { bench.clock.advance(0.1) } == "answerNow > window")
    }

    // MARK: 8 seconds of nothing

    /// 4.4, Input not live: the 8 s do not run. At "whole set or missed" and in a check, as in the window.
    @Test func withTheCameraOffNoSilenceIsCounted() {
        let cards = Bench.cards(.trueFalse, .trueFalse), scope = Bench(), check = standing(.trueFalse, .confirming)
        scope.engine.start(Bench.request(cards, missed: [cards[0].id]))
        for (bench, phase, next) in [(scope, "askingScope", "say You missed 1 last time. > askingScope"), (check, "confirming", "say Q2 > question")] {
            bench.engine.inputIsLive = false
            bench.voice.finish()
            #expect(bench.after { bench.clock.advance(100) } == " > \(phase)")
            bench.engine.inputIsLive = true
            #expect(bench.after { bench.clock.advance(7.9) } == " > \(phase)")
            #expect(bench.after { bench.clock.advance(0.1) } == next)
        }
    }

    /// 4.4: the 8 s start at the Answer now sound, and a cancelled check plays it again.
    @Test func aCancelledCheckGivesEightNewSeconds() {
        let bench = standing(.trueFalse, .window)
        bench.clock.advance(7)
        bench.head(.nod, confidence: 0)
        bench.voice.finish()
        bench.clock.advance(5)
        #expect(bench.after { bench.head(.shake) } == "answerNow > window")
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q2 > question")
    }

    // MARK: Things that happen at odd moments

    /// 4.4, Mode switch: the same card goes on. The window only opens when the option was read.
    @Test func aModeSwitchWhileAnOptionIsReadGoesOnReading() {
        let bench = standing(.multipleChoice, .option), old = bench.state.question
        #expect(bench.after { bench.engine.mode = .camera } == " > option")
        #expect(bench.voice.isReading && bench.state.litOption == 0 && bench.state.question != old)
        #expect(bench.after { bench.voice.finish() } == "answerNow > window")
    }

    /// 4.4, the state diagram: every state except idle and finished can pause.
    @Test func setFinishedNeverPauses() {
        for cause in [PauseCause.button, .back, .stemPress, .airPodOut, .headphonesLost, .leftApp, .interruption, .inputLost] {
            let bench = Bench()
            bench.start(.trueFalse)
            bench.engine.skip()
            #expect(bench.after { bench.engine.pause(cause) } == " > finished")
            #expect(bench.state.page?.title == "Set finished" && bench.keeper.events.last == "finished")
        }
    }

    // MARK: What is saved

    /// 4.3, seconds: from Answer now for true or false, from the first side for this or that.
    @Test func theAnswerTimeStartsWhenAMovementCanCount() {
        let bench = Bench()
        bench.start(.trueFalse, .thisOrThat, .trueFalse)
        bench.clock.advance(3)      // the statement is read
        bench.play(to: .window)
        bench.clock.advance(2)
        bench.head(.nod)
        bench.clock.advance(1.1)
        bench.clock.advance(3)      // the question is read
        bench.play(to: .option)
        bench.clock.advance(1.5)
        bench.head(.leanRight)
        #expect(bench.last.answers.map(\.seconds) == [2, 1.5])
    }

    /// 4.3, the Biology example: the first five cards were another round, so the score counts the ten that are left.
    @Test func aRoundFromQuestionSixScoresTheTenThatAreLeft() {
        let cards = (1...15).map { Bench.card(.trueFalse, $0) }, bench = Bench()
        bench.engine.start(Bench.request(cards, place: Place(set: UUID(), kind: .wholeSet, queue: cards.map(FakePicker.entry), position: 5,
                                                             answers: [], activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))))
        #expect(bench.state.whereItIs == "Biology, question 6 of 15")
        for _ in 0..<10 {
            bench.engine.tapAnswer(0)
            bench.clock.advance(1.1)
        }
        #expect(bench.state.phase == .finished && bench.state.score?.total == 10 && bench.state.score?.percent == 100)
    }

    // MARK: Practice

    /// 3.4 Score: the first try counts. The same round, with its practice right, wrong and skipped, and without any practice.
    @Test func practiceDoesNotChangeTheScore() {
        /// Card 1 wrong, card 2 right, then the practice of card 1 if there is any, card 3 right.
        func score(practiceAfter: Int?, _ practice: (Bench) -> Void) -> Score? {
            let bench = Bench(picker: FakePicker(practiceAfter: practiceAfter))
            bench.start(.trueFalse, .trueFalse, .trueFalse)
            for answer in [1, 0] {
                bench.engine.tapAnswer(answer)
                bench.clock.advance(1.1)
            }
            #expect(bench.state.isPractice == (practiceAfter != nil))
            practice(bench)
            bench.clock.advance(1.1)
            #expect(bench.state.number == 3 && !bench.state.isPractice)
            bench.engine.tapAnswer(0)
            bench.clock.advance(1.1)
            #expect(bench.state.phase == .finished)
            #expect(bench.state.score?.missed == [bench.last.queue[0].card])  // card 1 is missed, whatever its practice was
            return bench.state.score
        }
        func numbers(_ score: Score?) -> [Int?] { [score?.right, score?.wrong, score?.skipped, score?.total, score?.percent, score?.bestRun] }
        #expect(numbers(score(practiceAfter: nil) { _ in }) == [2, 1, 0, 3, 67, 2])
        for practice: (Bench) -> Void in [{ $0.engine.tapAnswer(0) }, { $0.engine.tapAnswer(1) }, { $0.engine.skip() }] {
            #expect(numbers(score(practiceAfter: 1, practice)) == [2, 1, 0, 3, 67, 2])
        }
    }

    /// 3.4 Score and Card order, through the real round and picker with Previous question: practice comes after 3 to 5 others and at
    /// most twice, and no new hard card is a third one in a row while a new easier one is left.
    @Test func practiceAndHardCardsKeepTheirRulesWithPreviousQuestion() {
        var practised = 0, corrections = 0, afterTwoHard = 0
        for seed in UInt64(1)...300 {
            var random = RepeatingRandom(state: seed &* 104_729)
            let cards = (1...Int.random(in: 2...24, using: &random)).map { Bench.card(.trueFalse, $0) }
            let hardOfFour = Int.random(in: 0...4, using: &random)
            let hard = Set(cards.map(\.id).filter { _ in Int.random(in: 0...3, using: &random) < hardOfFour })
            let difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, hard.contains($0.id) ? 0.9 : 0.2) })
            var picker: any CardPicking = CardPicker(random: RepeatingRandom(state: seed))
            var round = SessionRound(set: nil, kind: .wholeSet, cards: cards, difficulty: difficulty,
                                     queue: picker.queue(for: cards, inSetOrder: false, difficulty: difficulty, optionCount: 3))
            var steps = 0
            while !round.isOver, steps < 300 {
                steps += 1
                if round.canGoBack, Int.random(in: 0...3, using: &random) == 0 {
                    round.goBack()
                    corrections += 1
                } else {
                    let result = [Logic.Result.right, .wrong, .wrong, .skipped].randomElement(using: &random)!
                    _ = round.answer(result, seconds: 1, mode: .manual, picker: &picker)
                }
            }
            #expect(round.isOver, "seed \(seed)")

            let played = Array(round.queue[..<round.position])
            var lastTurn: [UUID: Int] = [:], practiceTurns: [UUID: Int] = [:]
            for (index, turn) in played.enumerated() {
                if turn.isPractice {
                    practised += 1
                    practiceTurns[turn.card, default: 0] += 1
                    #expect(lastTurn[turn.card].map { (3...5).contains(index - $0 - 1) } == true, "seed \(seed)")
                } else if index >= 2, played[(index - 2)..<index].allSatisfy({ hard.contains($0.card) }) {
                    afterTwoHard += 1
                    let isEasierLeft = played[index...].contains { !$0.isPractice && !hard.contains($0.card) }
                    #expect(!hard.contains(turn.card) || !isEasierLeft, "seed \(seed)")
                }
                lastTurn[turn.card] = index
            }
            #expect(practiceTurns.values.allSatisfy { $0 <= 2 }, "seed \(seed)")
        }
        #expect(practised > 1000 && corrections > 500 && afterTwoHard > 100)  // or the loop proved nothing
    }
}
