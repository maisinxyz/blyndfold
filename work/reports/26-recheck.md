# Task 26, recheck of all findings on the new code

2026-12-25, branch `wt-recheck` at fb69f87. Linux, logic tests and probes only. Nothing in the app was changed. Nothing was committed.
Paths are inside `My App.swiftpm/` unless said otherwise.

## Summary
- Suite before the probes: 384 tests passed, no warning.
- **Fail.** Many findings are still there. 18 probes fail (block at the end).
- **Gone with Previous question: 2.** Saving 1 (a correction changes an older round) and rules F1 (Stats and the missed list disagree).
- **Changed: 1.** Review 3 (exit card, open round) now needs flipping back plus a deleted card.
- **Class (a), plain mistake, small fix, reachable today: 3.** Saving 2, 3 and 4.
- The changed rules (turns at the ends, true or false, this or that, practice in both ears, hints) **pass** in logic. The app, screens and real ears were not run.
- New mistakes: none that matters. Two small notes are under the table.
- Note: plain `swift test` in this worktree does not compile. Its `LogicTests/.build` holds paths of the main checkout. I ran with `--scratch-path` outside the repo.

Classes: (a) plain mistake against the spec in Logic/ or Store/ with a small fix. (b) needs Vince. (c) only a later module can meet it. (d) costs more code than it is worth. (e) not in Logic/ or Store/.

## Table
| Item | What | Now | Weight | Reachable | Class |
| --- | --- | --- | --- | --- | --- |
| Saving 2 | Failed save keeps the free space, so the place fails too | still there | medium | today (full disk) | a |
| Saving 3 | App dies right after the last answer: round never finished | still there | small | today | a |
| Saving 4 | Cut-off Reset stats looks done, old misses stay | still there | small | today | a |
| Saving 7 | Round that ended on a full disk is not saved again | still there | small | today | b |
| Rules F5, Tables not built 2 | No Space, arrows or S keys | still there | small | today with a keyboard | e |
| Tables not built 1 | No hint "Go left and right to shake" | still there | small | today | e |
| Review 1 | Head movement begun before the sound still counts | still there | medium | module 14 | c |
| Review 2 | Mode switch at "whole set or missed" says nothing about nodding | still there | small | module 14 | c |
| Review 3 | Exit card says "answers saved", the place is saved too | changed | small | modules 9 and 10 | c |
| Rules F2 | Exit card says "place saved", the round is finished | still there | small | modules 9, 11 | c |
| Rules F3 | Third hard card after the top card was deleted | still there | small | module 10 | c |
| Saving 6 | `sets.json` not opened once: Continue damages the place | still there | small | module 10 | c |
| Words F1 | "Start, 1 cards", "Biology, 1 cards" | still there | small | module 10 | c |
| Words F2 | Reset stats during a pause brings old answers back | still there | small | not today | e |
| Rules F4 | Flipping back: more than 2 practices | still there | small | module 9 | b |
| Review 4 = Review Q2 = Tables Q2 = Words Q1 | Nod after a picked round never asks which cards | still there | small | modules 9 and 15 | b |
| Review Q1 | "Whole set or missed" keeps listening after its voice stopped | still there, as built | question | modules 14, 15 | b |
| Rules Q1 | A pause over midnight counts for the first day | still there, as built | question | today | b |
| Rules Q2 | Screen may turn off while paused | still there, as built | question | today | b |
| Rules Q3 | Build keys now or in module 8? | open | question | today | b |
| Tables Q1 | "No" to a check never reads the right side | still there | question | module 14 | b |
| Words Q2 | Waiting practice counts as "cards left" | still there, as built | question | today | b |
| Words Q3 | Spec says "fewer than 3", app also stops at exactly 3 | still there | wording | today | b |
| Words Q4 | 199 of 200 shows 100% | still there, as built | question | module 10 | b |
| Saving 5 | Picked wrong answer in history, not on missed list after a kill | still there | small | module 9 | d |
| Review, not proven 3 | "Only the missed" may move cards before the set was ever finished | still there (by reading) | very small | module 10 | d |
| Review, not proven 2 | Study again throws away an open whole-set round | still there in the keeper | small | module 9 | c |
| Review, not proven 1 | Permission box may also send an interruption | not proven, not testable here | unknown | module 6 | e |
| Saving 1 | Correction changes an older round | gone with Previous question | - | - | - |
| Rules F1 | Stats and missed list disagree | gone with Previous question | - | - | - |

**New notes**
1. A place saved by the old build in the middle of a correction asks that answered card once more. The first answer stays. `RoundAndSavingTests.swift:241-254` expects this. Only Vince's test phone could have such a file. Very small (d).
2. The weak test `ScoreTests.practiceNeverChangesTheScore` (`LogicTests/Tests/LogicTests/ScoreTests.swift:35`) is still there. A real one was added next to it (`SessionGapTests.swift:133`).

## The changed rules
| Rule (spec now) | Code | Test | Result |
| --- | --- | --- | --- |
| Multiple choice: turn left at option 1 stays and reads it again (E 3.2, 4.4) | `Logic/SessionEngineAnswer.swift:25-28` | `turningThroughTheOptions`, `movement` | pass |
| Turn right at the last option: the same | same | same | pass |
| Finger turn while the question is read starts option 1 | same | probe `changed_fingerTurns...` | pass |
| True or false: turn left does nothing, no new 8 s | `Logic/CardKind.swift:9` | `movement`, `aTurnLeftThatMeansNothingGivesNoNewEightSeconds` | pass |
| No label for it | `App/SessionModel.swift:79` | none | pass by reading, not run |
| True or false: drag held left never answers | `Logic/GestureDetector.swift:92` | `trueFalseOneSideNeverCounts` | pass |
| This or that: turn left does nothing | `Logic/CardKind.swift:10` | `movement`, probe | pass |
| Flashcard: only head down counts | `Logic/CardKind.swift:11` | `CardKindTests` | pass. Listening not built |
| Practice in both ears: question, option, check | `Logic/SessionEngineQuestion.swift:36,52`, `SessionEngineAnswer.swift:62` | `practiceIsHeardInBothEarsAndNeverScored`, probe `changed_practice...` | pass. Real sound not testable here |
| This or that keeps its two ears, also in practice | `Logic/SessionEngineQuestion.swift:59-61` | `practiceIsHeardInBothEarsAndNeverScored` | pass |
| Hints name no previous question | `Logic/SessionWords.swift:91-103` | `SessionWordsTests.swift:126-135` | pass |
| Old files open, no answer lost | `Logic/SessionTypes.swift` | `RoundAndSavingTests.swift:232-255` | pass |

Drag tests (`work/ui-tests`): not run.

## Details of what is still there
"Actual" is today's probe output. "Fix" was not tried.

### Class (a)
**Saving 2.** `Store/JSONFile.swift:53-64`. E 4.3: "Write to a temporary file, then swap it in". A failed write should not stop the other files. Actual: `sessions.json.new` stays after a failed write. Fix: delete the `.new` file when anything in `save` fails, then pass the error on. The old warning "fix 1 first" no longer applies.

**Saving 3.** `Logic/SessionEngineAnswer.swift:108-115`, `Store/SessionKeeper+Rounds.swift:22-31`. E 3.9 [S]: "a day counts after one finished round or five active minutes". Actual: `finished == false`, no Continue, best streak 0. Fix: in the keeper, when no new card is left behind an answer, save it as finished in the same write.

**Saving 4.** `Store/Store.swift:63-66`. E 3.9 [S]: Reset stats clears "every round that is still open, so no old misses come back". Actual: `sessions` empty, old misses true. Fix: swap the two lines.

### Class (b), question for Vince
- **Saving 7.** `Store/Store.swift:77-84`. Message [P]: "The app tries again at the next change". Actual: 0 finished rounds after reopening. Ask: try again when the app comes back? Small fix then, but it also needs a call from the app.
- **Rules F4.** `Logic/CardPicker.swift:97`. E 3.4 [P]: "at most twice". Actual: `practised → 4`. Ask: does flipping back start those cards again?
- **Picked round, then nod.** `Store/SessionKeeper+Rounds.swift:47`, `Logic/SessionEngineStartAndEnd.swift:18`. E 4.4: "It asks "whole set or missed" first if some were missed". Actual: `question`, not `askingScope`.
- **Scope question keeps listening.** `Logic/SessionEngineQuestion.swift:91`. Probe passed: after 600 s the screen stays on and a shake starts the set.
- **Midnight.** `Store/SessionKeeper.swift:57`. E 3.9: a session belongs to the day it started. Actual: days `["2026-12-23"]`, 0 s on the 24th.
- **Screen while paused.** `Logic/SessionWords.swift`, `keepsScreenOn`. E 3.6 [S] says on during a session. Built: off while paused.
- **Cancelled check.** `Logic/SessionEngineAnswer.swift:67`. E 4.4: "After the second: Answer now, window". Actual: `answerNow > window`, the right side is never read.
- **3 cards left.** `Logic/CardPicker.swift:122`, `engineering-spec.md:200`. With 3 new cards and 1 practice waiting, the card comes back. The sentence still says "fewer than 3".
- **Percent.** `Logic/Score.swift:11`. 199 of 200 gives 100.

### Class (c), later module
- **Review 1.** `Logic/SessionState.swift:64-66`. E 3.2 [S]: "head movement is ignored while the question itself is read". Actual: `feedback`, the card is answered. Fix: remember when the head began to count, drop an earlier `event.start`.
- **Review 2.** `Logic/SessionEngineAnswer.swift:38-42`. E 3.4 [S]: the voice says "Nod for only those. Shake for the whole set." Actual: nothing is said. Fix: in `modeChanged`, ask the scope again.
- **Review 3 and Rules F2** share one cause, `Logic/SessionWords.swift:61` (`hasPlace` guesses from the bar). ui-spec line 710: "Your place is saved, so you can continue later.", and "Your answers are saved." where there is no place (task 25). Actual: each shows the other one. Fix for both: the engine puts `round.isOver` into the state.
- **Rules F3.** `Logic/CardPicker.swift:138-156`. E 3.4 [S]: never more than two hard cards in a row if an easier one is left. Actual: the third hard card plays.
- **Saving 6.** `Store/Store.swift:54`. Message: "Changes to them are not saved now." Actual: the own card and its answer leave the saved place.
- **Words F1.** `Logic/SessionWords.swift:45` and `:117`. Actual: "Start, 1 cards", "Biology, 1 cards".
- **Study again.** `Store/SessionKeeper+Rounds.swift:49`. Actual: the open whole-set round at position 1 becomes a new one at 0. The app today continues an open round first, so it cannot get there.

### Class (d) and (e)
- **Saving 5.** `Store/SessionKeeper.swift:50-51`. No small good fix. A picked round has no Continue, so the comment "that card is asked again" is not true for it.
- **Only the missed.** `Store/SessionKeeper+Rounds.swift:13` and `:33`. Not run.
- **Words F2.** `Store/Store.swift:63-66`, fix in `App/SessionModel.swift:65-68` (`engine.exit()` first). Actual: 3 answers after reset and one new answer.
- **Keys and hint.** `grep` finds no key handling and no "Go left and right" anywhere in the app. E 3.5: "Tap, or the space key". ui-spec: the hint shows for 1.6 seconds.

## Smaller points of the old reports
- **Tests worth a lasting one (rules, tables, words):** added in `SessionGapTests` and `SessionGapWordsTests`, all pass. Still unpinned: the three Reset stats texts (`Screens/NumbersView.swift:44-48`, needs a move to `Logic/`).
- **Tables note, finger held `turnLeft` on this or that:** gone. The arrow-key builder must still send left as lean left for this or that.
- **Tables note, first silence counts per question:** unchanged, as E 4.5 says.
- **Tables note, stem, live input, pocket mode, permission box:** still engine only. The app connects them later.
- **Words note, pocket mode:** still not switched on by the app. By reading, the sound engine is still not dropped when the phone comes out before 8 s (`Logic/SessionEngine.swift:19`). Known.
- **Words note, answer 9 (`isCorrecting`):** gone with Previous question.
- **Rules "not built" rows** (flashcard listening, See answers, peel, flipping screen, pocket sensor, AirPod out, input lost, AppName, Study tab, later items): `grep` shows no new caller. Still not built.
- **Saving remark, kind `flipping` in `progress.json`:** unchanged. The app never writes it.
- **Saving kill test:** the known "last card asked again" stays. `closedBetweenAnyTwoWrites` passes.

## Not run, not testable here
- Not run: Xcode, app build, Simulator, screens, drag tests, long random runs (another part).
- Saving checks 16 and 17 (kill signal, every bad value everywhere): not run. Saving checks 6 to 12 were not repeated by hand. The suite's stress tests pass.
- Not testable here: real voice and ears, calls, headphones, permission boxes, pocket sensor, touches, AirPods motion, camera, vibration, stem presses, a real iPhone disk.

## Probes for what is still there
Put in `LogicTests/Tests/LogicTests/ProbeRecheckTests.swift`, run `swift test --filter ProbeRecheckTests`. 18 tests, all fail today (22 issues). Some stand for a question: they fail under the other reading (`review4`, `tablesQ1`, `saving7`, `rules4`). Do not commit before the fixes.

```swift
import Foundation
import Testing
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif
@testable import Logic

/// Task 26, recheck. Every test here fails on the code as it is.
@MainActor
struct ProbeRecheckTests {
    /// Every card of `set` is true or false, and its right answer is "true".
    @MainActor private final class App {
        let store: Store, keeper: SessionKeeper, engine: SessionEngine, clock: FakeClock, log = OutputLog()
        init(_ folder: URL, _ sets: [StudySet], _ clock: FakeClock, through: (SessionKeeper) -> any SessionKeeping = { $0 }) {
            self.clock = clock
            store = Store(folder: folder, starterSets: sets)
            keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = TimeZone(identifier: "UTC")!
                return calendar
            })
            engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: through(keeper))
        }
        func start(_ request: RoundRequest?) throws { engine.start(try #require(request)) }
        func tap(_ isRight: Bool) {
            clock.advance(5)
            engine.tapAnswer(isRight ? 0 : 1)
            clock.advance(1.1)
        }
        func finish() { for _ in 0..<50 where engine.state.phase == .question { tap(true) } }
        func nod() {
            engine.movement(GestureEvent(gesture: .nod, confidence: 1, start: clock.now, end: clock.now, fromTouch: false,
                                         question: engine.state.question))
        }
        /// What a swipe back on Study does (module 9).
        func flipBack() { store.progress.places[0] = store.progress.places[0].flipped(forward: false) }
    }
    /// The app dies after the last answer is saved, just before `finished` is.
    @MainActor private final class DiesBeforeFinished: SessionKeeping {
        let keeper: SessionKeeper
        init(_ keeper: SessionKeeper) { self.keeper = keeper }
        func keep(_ round: RoundSnapshot, because event: SessionEvent) {
            if case .finished = event { return }
            keeper.keep(round, because: event)
        }
        func nextRound(after round: RoundSnapshot, onlyMissed: Bool) -> RoundRequest? { nil }
    }

    private let folder: TestFolder, clock = FakeClock(), set = testSet("Biology", cards: 4)
    init() throws { folder = try TestFolder() }
    private func open() -> App { App(folder.url, [set], clock) }

    // MARK: Review

    @Test func review1_aNodThatBeganBeforeAnswerNowIsIgnored() {
        let bench = Bench()
        bench.engine.mode = .airPods
        bench.start(.trueFalse, .trueFalse)
        bench.voice.finish()
        bench.clock.advance(0.7)
        let began = bench.clock.now
        bench.clock.advance(0.4)
        #expect(bench.state.phase == .window)
        bench.engine.movement(GestureEvent(gesture: .nod, confidence: 1, start: began, end: bench.clock.now, fromTouch: false,
                                           question: bench.state.question))
        #expect(bench.state.phase == .window)
    }

    @Test func review2_aModeSwitchAtTheScopeQuestionTellsHowToAnswer() {
        let cards = Bench.cards(.trueFalse, .trueFalse), bench = Bench()
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        for _ in 0..<2 {
            bench.voice.finish()
            bench.clock.advance(8)
        }
        #expect(bench.after {
            bench.engine.mode = .camera
            bench.clock.advance(60)
        } == "say You missed 1 last time. Nod for only that one. Shake for the whole set. > askingScope")
    }

    /// Needs flipping back (module 9) and a deleted card (module 10).
    @Test func review3_theExitCardOfAnOpenRoundWithEveryAnswerSaysThePlaceIsSaved() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: set.id))
        for _ in 0..<3 { app.tap(true) }
        app.engine.exit()
        app.flipBack()
        app.store.sets[0].cards.removeLast()
        try app.start(app.keeper.continueRound(of: set.id))
        app.engine.back()
        #expect(app.store.progress.places.count == 1)
        #expect(app.engine.state.page?.text.last == "Your place is saved, so you can continue later.")
    }

    @Test func review4_aNodAfterAPickedRoundAsksWhichCards() throws {
        let app = open()
        app.engine.mode = .airPods
        app.engine.pocketMode = true
        try app.start(app.keeper.pickedRound(of: Set(set.cards.map(\.id))))
        app.tap(false)
        for _ in 0..<3 { app.tap(true) }
        clock.advance(1.5)
        #expect(app.engine.state.phase == .finished && app.engine.state.score?.wrong == 1)
        app.nod()
        #expect(app.engine.state.phase == .askingScope)
    }

    /// Not proven: only reachable by calling the keeper directly. The open round is replaced.
    @Test func reviewNP_studyAgainKeepsAnOpenWholeSetRound() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: set.id))
        app.tap(false)
        app.engine.exit()
        var missed = try #require(app.keeper.newRound(of: set.id))
        missed.kind = .missedOnly
        missed.cards = [set.cards[0]]
        missed.missed = []
        app.engine.start(missed)
        app.finish()
        #expect(app.store.progress.places.map(\.kind) == [.wholeSet])
        app.engine.studyAgain()
        app.engine.exit()
        #expect(app.store.progress.places.map(\.position) == [1])  // the open round is still there
    }

    // MARK: Rules

    @Test func rules2_exitCardAfterTheLastAnswerOfARoundStartedInTheMiddle() {
        let cards = [Bench.card(.trueFalse, 1), Bench.card(.trueFalse, 2)]
        let place = Place(set: UUID(), kind: .wholeSet, queue: cards.map(FakePicker.entry), position: 1, answers: [],
                          activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: place))
        bench.engine.tapAnswer(0)
        #expect(bench.keeper.events.last == "finished")
        bench.engine.back()
        #expect(bench.state.page?.text.last == "Your answers are saved.")
    }

    @Test func rules3_aRepairedPlaceStillSpacesHardCards() {
        let cards = (1...5).map { Bench.card(.trueFalse, $0) }
        let hard = Set([0, 1, 3].map { cards[$0].id })
        let bench = Bench(picker: CardPicker(random: RepeatingRandom(state: 1)))
        let answers = cards.prefix(2).map { AnswerRecord(card: $0.id, result: .wrong, seconds: 1, peeled: false, mode: .manual) }
        let place = Place(set: UUID(), kind: .wholeSet, queue: cards.map(FakePicker.entry), position: 2, answers: answers,
                          activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
        var request = Bench.request(cards.filter { $0.id != cards[2].id }, place: place)
        request.inSetOrder = false
        request.difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, hard.contains($0.id) ? 0.9 : 0.2) })
        bench.engine.start(request)
        #expect(!hard.contains(bench.state.card!.id), "a third hard card in a row plays")
    }

    @Test func rules4_practiceAtMostTwiceAlsoAfterFlippingBack() {
        let cards = (1...16).map { Bench.card(.trueFalse, $0) }
        var picker: any CardPicking = CardPicker(random: RepeatingRandom(state: 3))
        var round = SessionRound(set: nil, kind: .wholeSet, cards: cards, difficulty: [:],
                                 queue: picker.queue(for: cards, inSetOrder: true, difficulty: [:], optionCount: 3))
        var practised = 0
        func play() {
            let t = round.turn
            if t.card == cards[0].id, t.isPractice { practised += 1 }
            _ = round.answer(t.card == cards[0].id ? .wrong : .right, seconds: 1, mode: .manual, picker: &picker)
        }
        while practised < 2 { play() }
        round = SessionRound(set: nil, kind: .wholeSet, cards: cards, difficulty: [:], queue: round.queue, position: 0, answers: round.answers)
        while !round.isOver { play() }
        #expect(practised <= 2, "practised \(practised) times")
    }

    // MARK: Tables

    /// Question for Vince: "No" to a check made while the left answer was read.
    @Test func tablesQ1_aCancelledCheckStillReadsTheSecondSide() {
        let bench = Bench()
        bench.stand(.thisOrThat, in: .option)
        bench.head(.leanLeft, confidence: 0.1)
        bench.voice.finish()
        #expect(bench.after { bench.head(.shake) } == "say R (right) > option")
    }

    // MARK: Saving

    @Test func saving2_aFailedWriteGivesItsSpaceBack() throws {
        let file = JSONFile<[String]>(url: folder.file("sessions.json"))
        try file.save(["short"])
        signal(SIGXFSZ, SIG_IGN)
        #if canImport(Glibc)
        let kind = __rlimit_resource_t(1)
        #else
        let kind = RLIMIT_FSIZE
        #endif
        var old = rlimit()
        getrlimit(kind, &old)
        var small = rlimit(rlim_cur: 2000, rlim_max: old.rlim_max)
        setrlimit(kind, &small)
        #expect(throws: (any Error).self) { try file.save([String(repeating: "long", count: 1000)]) }
        setrlimit(kind, &old)
        #expect(try folder.text("sessions.json").contains("short"))
        #expect(try folder.names() == ["sessions.json"])
    }

    @Test func saving3_closedRightAfterTheLastAnswerIsStillAFinishedRound() throws {
        do {
            let app = App(folder.url, [set], clock) { DiesBeforeFinished($0) }
            try app.start(app.keeper.newRound(of: set.id))
            app.finish()
        }
        let app = open()
        #expect(app.store.sessions.flatMap(\.answers).count == 4)
        #expect(app.store.sessions.last?.finished == true || app.keeper.continueRound(of: set.id) != nil)
        #expect(StudyDays(sessions: app.store.sessions).bestStreak == 1)
    }

    @Test func saving4_aResetThatWasCutOffDoesNotLookDone() throws {
        do {
            let app = open()
            try app.start(app.keeper.newRound(of: set.id))
            app.tap(false)
            app.engine.exit()
            let old = try folder.text("progress.json")
            app.store.resetStats()
            try folder.write(old, to: "progress.json")
        }
        let app = open()
        #expect(!(app.store.sessions.isEmpty && app.store.progress.cards.values.contains(where: \.missed)))
    }

    @Test func saving5_aPickedAnswerInTheHistoryIsAlsoOnTheMissedList() throws {
        do {
            let app = open()
            try app.start(app.keeper.pickedRound(of: [set.cards[0].id, set.cards[1].id]))
            let old = try folder.text("progress.json")
            app.tap(false)
            try folder.write(old, to: "progress.json")
        }
        let app = open(), answer = try #require(app.store.sessions.last?.answers.last)
        #expect(app.keeper.continueRound(of: set.id) == nil)
        #expect(answer.result == .wrong && app.store.progress.cards[answer.card]?.missed == true)
    }

    @Test func saving6_setsThatCannotBeOpenedOnceDoNotChangeAPlace() throws {
        let own = Card(id: UUID(), kind: .trueFalse, prompt: "My own", answer: "true", wrong: [])
        var app = open()
        app.store.sets[0].cards.insert(own, at: 0)
        try app.start(app.keeper.newRound(of: set.id))
        app.tap(false)
        app.tap(true)
        app.engine.exit()
        let sets = try folder.text("sets.json")
        try folder.unblock("sets.json")
        try folder.block("sets.json")
        app = open()
        #expect(app.store.problems.map(\.kind) == [.notOpened])
        try app.start(app.keeper.continueRound(of: set.id))
        app.engine.exit()
        try folder.unblock("sets.json")
        try folder.write(sets, to: "sets.json")
        app = open()
        #expect(app.store.progress.places[0].answers.map(\.card) == [own.id, set.cards[0].id])
        #expect(app.store.progress.places[0].queue.contains { $0.card == own.id })
    }

    @Test func saving7_aRoundThatEndedOnAFullDiskIsSavedWhenThereIsSpaceAgain() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: set.id))
        try folder.block("sessions.json.new")
        app.finish()
        #expect(app.store.problems.map(\.kind) == [.notSaved])
        try folder.unblock("sessions.json.new")
        app.engine.pause(.leftApp)
        app.engine.exit()
        try app.start(app.keeper.newRound(of: set.id))
        app.engine.exit()
        #expect(open().store.sessions.filter(\.finished).count == 1)
    }

    // MARK: Words

    @Test func words1_singularCard() {
        let card = Bench.card(.trueFalse, 1), bench = Bench()
        #expect(Bench.request([card]).startWords == "Start, 1 card")
        bench.engine.start(Bench.request([card], missed: [card.id]))
        #expect(bench.state.page?.text == ["Biology, 1 card"])
    }

    @Test func words2_resetWhilePaused() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: set.id))
        app.tap(false); app.tap(false)
        app.engine.pause(.button)
        app.store.resetStats()
        app.engine.resume()
        app.tap(true)
        #expect(app.store.sessions.flatMap(\.answers).count <= 1)
        #expect(app.store.progress.places.flatMap(\.answers).count <= 1)
    }

    @Test func words2_resetWhilePausedPicked() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: set.id))
        app.tap(false); app.tap(false)
        app.engine.exit()
        try app.start(app.keeper.pickedRound(of: Set(app.store.progress.cards.filter(\.value.missed).keys)))
        app.engine.pause(.button)
        app.store.resetStats()
        app.engine.resume()
        app.tap(true)
        #expect(app.store.progress.cards.values.filter(\.missed).isEmpty)
    }

    // MARK: The changed rules
}
```
