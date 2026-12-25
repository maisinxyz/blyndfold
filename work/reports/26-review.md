# Task 26, review: what falls between the parts

2026-12-24, branch `cloud-check-5-7` at ae4ca62. Linux, Swift 6.1.3. Nothing in the app was changed.
All paths are inside `My App.swiftpm/`.

**Verdict.** I found no lost answer, no crash and no hang. There are 4 findings: 1 medium and 3 small. **None of them can happen in the app as it is today** (manual mode, no Edit set, no Stats page). Each waits for a later module, named below.

| # | Finding | Weight | Can happen from |
| --- | --- | --- | --- |
| 1 | A head movement that began while the question was read still counts | medium | module 14 (camera, AirPods) |
| 2 | Switching to camera or AirPods at "whole set or missed" says nothing about nodding | small | module 14 |
| 3 | The exit card says "Your answers are saved." while the place is saved too | small | Edit set, or flipping back |
| 4 | "Nod to go again" after picked cards does not ask which cards | small | Stats rounds and pocket mode together |

The tests for all four are at the end, in one file that compiles. The four finding tests fail today.

## Findings

### 1. A head movement that began while the question was read still counts (medium)
- **Steps:** AirPods mode, true or false. The statement was read. The user starts a nod 0.3 s before the Answer now sound and ends it 0.1 s after.
- **Expected:** nothing. 3.2 [S]: "head movement is ignored while the question itself is read". 3.4 [P]: "Ignored until the sound".
- **Actual:** the card is answered True. The same happens in multiple choice: a nod that ends 0.05 s into option 1 picks it.
- **Where:** `Logic/SessionState.swift:64-66` looks only at the question id and the state at the end of the movement. The question id does not change between question and option, and nothing uses `event.start`.
- **Also open by the same cause (by reading):** a movement that began in the window and ends in the check "True?" counts as the yes.
- **Prove myself wrong:** the head detector of module 14 may drop such a movement itself. It is not built, and no spec sentence or comment gives it that job. A finger is not touched by this: it may count at any moment.
- **Smallest fix:** the engine remembers when the head began to count (at the first option, at the window, at the check) and drops a head movement that started earlier. Clear that time in `readQuestion()`. `countsSince` cannot be used for it, because it stays the same after a repeat. Or write into the module 14 task that the detector starts empty each time `state.head` changes.
- **Test:** `aNodThatBeganBeforeAnswerNowIsIgnored`. Output: `Expectation failed: (bench.state.phase -> .feedback) == .window`

### 2. A mode switch at "whole set or missed" says nothing about nodding (small)
- **Steps:** manual mode, the voice says "You missed 1 last time." and stops after two times 8 s. The user switches to camera.
- **Expected:** 4.4 [P], Mode switch: a new 8 s. 3.4 [S]: the voice says "Nod for only those. Shake for the whole set." Only manual mode leaves that out.
- **Actual:** silence for ever. The head counts, but nobody said so. If the switch comes before the first 8 s are over, the full words come only with the repeat, on the old timer.
- **Where:** `Logic/SessionEngineAnswer.swift:53-57`. Only the window and the check are opened again.
- **Smallest fix:** in `modeChanged()`, for `.askingScope`: set `silences` to 0 and call `askScope()`.
- **Test:** `aModeSwitchAtTheScopeQuestionTellsHowToAnswer`. Output: nothing was said, ` > askingScope`

### 3. The exit card is untrue when every question has an answer but the round is open (small)
- **Steps:** a set of 4. Answer 3, use Previous question, exit. Delete card 4. Continue, then the back arrow.
- **Expected:** "Your place is saved, so you can continue later." (ui-spec, exit card). The place is there and Continue works.
- **Actual:** "Your answers are saved." Flipping back over cards that all have an answer leads to the same state (by reading).
- **Where:** `Logic/SessionWords.swift:61`. It guesses from the bar that the round is over. Task 25 made this rule for the last answer, and there it is right.
- **Smallest fix:** the engine puts `round.isOver` into the state, and `hasPlace` reads that instead of the bar.
- **Test:** `theExitCardOfAnOpenRoundWithEveryAnswerSaysThePlaceIsSaved`. Output: `"Your answers are saved." == "Your place is saved, so you can continue later."`

### 4. "Nod to go again" after picked cards does not ask which cards (small)
- **Steps:** a round of picked cards in pocket mode, one wrong. Set finished, then nod.
- **Expected:** 4.4 [P], finished: "It asks 'whole set or missed' first if some were missed." Vince, 2026-12-24, cloud question 3: "Ask which cards".
- **Actual:** all picked cards start again at once.
- **Where:** `Store/SessionKeeper+Rounds.swift:47` gives no missed cards, and `Logic/SessionEngineStartAndEnd.swift:18` asks only for a whole set.
- **Known part:** "after a picked round, Study again stays picked" is a listed [P]. That the question is skipped is not listed.
- **Smallest fix:** first ask Vince (question 2). If yes: give the missed cards along in `nextRound`, let `begin` ask for picked rounds that come from there, and keep the kind `picked` after the choice.
- **Test:** `aNodAfterAPickedRoundAsksWhichCards`. Output: `(engine.state.phase -> .question) == .askingScope`

## Questions for Vince
1. **"Whole set or missed" in your pocket.** You nod to go again, the app asks, and you do nothing for 16 seconds. Built now: the voice stops, but the screen stays on and the head still counts. A shake 10 minutes later starts the whole set aloud. Set finished stops listening after 8 seconds. Should this question stop listening too? (Built as 4.4 says. Shown by the test `theScopeQuestionStillListensAfterItsVoiceStopped`, which passes.)
2. **Picked cards from Stats, some wrong, then "Nod to go again".** Built now: all of them start again. Should it ask "all of them, or only the missed"? The words "the whole set" would not fit there.

## Not proven
- **A permission box and the sound.** If the microphone box of iOS also sends an audio interruption, the session pauses under the box and does not go on by itself afterwards. The engine does pause for `.interruption` then (`aCallDuringThePermissionBoxPauses`). Whether iOS sends one: not testable here. Look at it in module 6.
- **Study again can throw away an open whole-set round.** If a whole-set round and a missed round of one set are both open, Study again after the missed one replaces the open whole-set round. I made it happen only by calling the keeper directly. `SessionModel` always continues an open round first, so I found no way there in the app. Think of it when module 9 adds other ways to start.
- **Only the missed, before the set was ever finished.** The first sitting has the set's order and no difficulties. After Continue the same round has them, so waiting cards may change places (`SessionKeeper+Rounds.swift:13` and `:33`). It needs a first round whose remaining cards were all deleted. No sentence of the spec is clearly broken.

## Checked and fine
**In runs.** 700 random games on two real sets, 120 steps each, with the real engine, picker, keeper and files. Steps: voice ends or is cut, time passes, taps, head and finger movements, unclear ones, skip, all pauses, permission box, mode, live input, pocket mode, stem, scope, Study missed and again, exit, deleted cards, the app closed and opened. 3,011 answers and corrections. No failure in any of these:
- Every state has something that moves it on: voice, timer or a page. Nothing runs or listens while paused or under the permission box. An old check or pause cause never stays behind.
- The saved place is the same as the round in the engine. The records of all sittings together are the same as the answers of the round, also after corrections in a later sitting.
- The missed list always follows the newest answer, with whole, missed and picked rounds mixed.
- Study time is never more than the real time. No card is twice in one record. No round ends early.
- The 366 existing tests pass.

**By reading**
- **Left over from before:** `silences` and `countsSince` start new with each card and after a pause. `secondsToConfirm` is only read in the check that set it. `goesOnWithScope` is set at each stop and kept when a call comes under the permission box. `waitsForAnswer` ends with every text.
- **Late reports:** a text that ended just before a tap, pause or exit does nothing, also with the short delay in `NowReading`. The same for a cancelled timer in `LiveClock`.
- **Two clocks:** touches, frames and the engine all use the time since the phone started. Dates are used only for the day, the start and the end of a record.
- **A finger over a change of question** counts for nothing until it lifts. The same after resume, because the card gets a new id. The question screen stays under the pause page, but nothing counts there.
- **`SessionModel`:** the source gets the new question before the next movement can come. The label asks the state before the engine changes it. When headphones are lost, the voice can report first or the cause can: both end with the right cause.
- **Previous question:** over practice, after a pause, after Continue, and with the next card deleted.
- **The last card and a set with one card:** the end is saved once, no practice, and Previous question cannot open a finished round.

## Not run, not testable here
- Not run: `App/`, `Screens/`, `Inputs/HeadTouch` and `Output/`, read only. They need iOS. `ManualSource` was read, and only its own tests were run.
- The random games leave out flipping, damaged files and changed cards (only deleted ones). Other agents have those.
- Not testable here: real voice, calls, headphones, permission boxes, pocket sensor, touches.

## The tests
Put this in `LogicTests/Tests/LogicTests/ProbeReviewFindingsTests.swift` and run `swift test --filter ProbeReviewFindingsTests`. 4 fail, 1 passes. The file is also in this worktree, not committed. The random games are in `ProbeReviewTests.swift` (`swift test --filter ProbeReviewTests/seams`, 18 s).

```swift
import Foundation
import Testing
@testable import Logic

@MainActor
struct ProbeReviewFindingsTests {
    private let folder: TestFolder, clock = FakeClock(), set = testSet("Biology", cards: 4)
    private let store: Store, keeper: SessionKeeper, engine: SessionEngine

    init() throws {
        folder = try TestFolder()
        let clock = clock, log = OutputLog()
        store = Store(folder: folder.url, starterSets: [set])
        keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) },
                               calendar: { Calendar(identifier: .gregorian) })
        engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                               picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: keeper)
    }
    private func tap(_ isRight: Bool) {
        engine.tapAnswer(isRight ? 0 : 1)
        clock.advance(1.1)
    }
    private func move(_ gesture: Gesture, touch: Bool) {
        engine.movement(GestureEvent(gesture: gesture, confidence: 1, start: clock.now, end: clock.now, fromTouch: touch,
                                     question: engine.state.question))
    }

    // Finding 1
    @Test func aNodThatBeganBeforeAnswerNowIsIgnored() {
        let bench = Bench()
        bench.engine.mode = .airPods
        bench.start(.trueFalse, .trueFalse)
        bench.voice.finish()
        bench.clock.advance(0.7)
        let began = bench.clock.now  // 0.3 s before the Answer now sound
        bench.clock.advance(0.4)     // the nod ends 0.1 s after it
        #expect(bench.state.phase == .window)
        bench.engine.movement(GestureEvent(gesture: .nod, confidence: 1, start: began, end: bench.clock.now, fromTouch: false,
                                           question: bench.state.question))
        #expect(bench.state.phase == .window)
    }

    // Finding 2
    @Test func aModeSwitchAtTheScopeQuestionTellsHowToAnswer() {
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

    // Finding 3
    @Test func theExitCardOfAnOpenRoundWithEveryAnswerSaysThePlaceIsSaved() throws {
        engine.start(try #require(keeper.newRound(of: set.id)))
        for _ in 0..<3 { tap(true) }
        move(.turnLeft, touch: true)  // back to question 3, to correct it
        engine.exit()
        store.sets[0].cards.removeLast()  // question 4 is deleted in Edit set
        engine.start(try #require(keeper.continueRound(of: set.id)))
        engine.back()
        #expect(store.progress.places.count == 1)  // the place is saved, and Continue works
        #expect(engine.state.page?.text.last == "Your place is saved, so you can continue later.")
    }

    // Finding 4
    @Test func aNodAfterAPickedRoundAsksWhichCards() throws {
        engine.mode = .airPods
        engine.pocketMode = true
        engine.start(try #require(keeper.pickedRound(of: Set(set.cards.map(\.id)))))
        tap(false)
        for _ in 0..<3 { tap(true) }
        clock.advance(1.5)
        #expect(engine.state.phase == .finished && engine.state.score?.wrong == 1)
        move(.nod, touch: false)
        #expect(engine.state.phase == .askingScope)
    }

    // Question 1: as built. Passes today
    @Test func theScopeQuestionStillListensAfterItsVoiceStopped() {
        let cards = Bench.cards(.trueFalse), bench = Bench()
        bench.engine.mode = .airPods
        bench.engine.pocketMode = true
        bench.engine.start(Bench.request(cards, missed: [cards[0].id]))
        for _ in 0..<2 {
            bench.voice.finish()
            bench.clock.advance(8)
        }
        bench.clock.advance(600)
        #expect(bench.state.keepsScreenOn)
        #expect(bench.after { bench.head(.shake) } == "say Q1 > question")
    }
}
```
