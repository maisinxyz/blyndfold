# Task 26, part "words": Vince's answers and the words

December 24, 2026. Worktree `words`. Nothing in the app was changed. Linux, Swift 6.1.3.

## Totals
- **Nine answers:** all nine are built and pass for the app as it is today. The tenth (`isCorrecting`) passes.
- **Words:** 35 texts compared with a spec line: 35 same, 0 different with the sample numbers. One singular mistake (F1). The other texts are listed apart.
- **Findings: 2, both small.** Serious 0, medium 0. Neither can happen in today's app.
- **Questions for Vince:** 4.
- **Tests:** the 366 existing tests pass, no warning (`swift test --skip ProbeWordsTests`, 40 s). Probes: 17 tests, 4 of them fail, for F1, F2 (two) and question 1.
- **Not run:** Xcode, app build, Simulator, screens. **Not testable here:** real voice, sounds, headphones, calls, pocket sensor, AirPods, the phone's own calendar setting.

## Findings

### F1. "Biology, 1 cards" and "Start, 1 cards" (small)
- **Steps:** a set with one card that can be asked. Look at its start button. Miss the card, start again.
- **Expected:** "1 card" (task 26 part, singular and plural; ui-spec 3.12 pattern U412 "1 set is singular").
- **Actual:** "Start, 1 cards", and on "whole set or missed" the line "Biology, 1 cards".
- **Where:** `My App.swiftpm/Logic/SessionWords.swift:117` and `:39`.
- **Today:** not reachable, every starter set has 15 cards. It comes with own sets (module 10).
- **Smallest fix:** `\(n == 1 ? "card" : "cards")` in both places.
- **Test:** `singularCard`, fails: `"Start, 1 cards" == "Start, 1 card"` and `["Biology, 1 cards"] == ["Biology, 1 card"]`.

### F2. Reset stats while a session is paused in memory brings the old answers back (small, not reachable today)
- **Steps:** start Biology, answer two cards wrong, pause. Call `store.resetStats()`. Keep going, answer one card.
- **Expected:** E328 [S]: sessions, missed lists and every open round are cleared, "so no old misses come back".
- **Actual:** `sessions.json` holds `["wrong", "wrong", "right"]` again and so does the saved place. In a picked round it is worse: the missed marks from before the reset return to `progress.json` (1 of 2 after one new right answer).
- **Where:** `Store/Store.swift:63-66` clears the files only. The engine keeps `round`, and the keeper keeps `sitting.cardsBefore` (`Store/SessionKeeper.swift:12`, `Store/SessionKeeper+Progress.swift:12-17`).
- **Why not reachable:** the Numbers page, the only way to Reset stats, opens from the start page, which shows only while no session runs (`Screens/ContentView.swift`). It would matter only if a later screen offered Reset stats during a pause.
- **Smallest fix:** in `SessionModel.resetStats()` call `engine.exit()` before `store.resetStats()` (does nothing when idle).
- **Tests:** `q2ResetWhilePaused`, `q2ResetWhilePausedPicked`. Output: `PROBE q2 whole: sessions=[["wrong", "wrong", "right"]] places=[["wrong", "wrong", "right"]]`, `PROBE q2 picked: missed after reset=1`.

## Part A. Vince's answers, one by one
E = engineering-spec.md, U = ui-spec.md. Paths are inside `My App.swiftpm/`.

| # | His answer | In the spec | Code | Test that proves it | Probe at the edges | Result |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | "Round finished" is one field on the saved session | E461 | `Logic/SessionTypes.swift:31`, `Store/SessionKeeper.swift:98`, `Store/Store.swift:56,69`, `Logic/StudyDays.swift:73` | `sessionsOfAnEarlierBuildStay`, `oneRecordPerSitting` | Old version 1 file with answers in it (true/false fields, numbers, an unknown id in the old list): all kept, streak counts. Empty old file: no problem | pass |
| 2 | Reset stats also ends every open round | E328, U924 | `Store/Store.swift:63` | `aResetEndsEveryOpenRound`, `resetClearsOnlyTheStats` | Open whole-set round and open missed round together, then reopen: no place, no miss, nothing to Continue. Paused session in memory: see F2 | pass (F2) |
| 3 | "Nod to go again" asks which cards when some were missed | E528, E192 | `Logic/SessionEngineStartAndEnd.swift:107`, `Store/SessionKeeper+Rounds.swift:43-49` | `aNodInPocketModeAsksWhichCardsWhenSomeWereMissed`, `aNodInPocketModeGoesAgain` | All right: starts at once. Picked round with a miss: starts at once, no question (question 1) | pass |
| 4 | After 8 s Set finished stays; sound and head stop | E192, U757 | `Logic/SessionEngineStartAndEnd.swift:101`, `Logic/SessionEngineQuestion.swift:94`, `Logic/SessionEnginePause.swift:9` | `pocketModeSaysTheScoreAndTheOfferEndsByItself`, `leavingPocketModeOrTheAppStopsTheOffer` | Ended by 8 s, phone out, app left, headphones, call, stem, out and in again; a nod right after each does nothing, page and both buttons stay. Nod while the words are said and at 7.999 s still works | pass |
| 5 | No Pause sound for lost headphones or a call | E229 [S] | `Logic/SessionEnginePause.swift:27` | `everyCause` (in the answer window only) | Question, option, window, check, feedback and "whole set or missed", both causes: silent, late voice report does nothing | pass |
| 6 | A card missed with only 3 cards left does not come back | E200 | `Logic/CardPicker.swift:132-133` | `nearTheEndACardOnlyComesBackIfItCanStillBePlayed` | 300 orders: 4 left comes back after 3; 3, 2 and 0 left do not. 3 new cards plus 1 waiting practice: comes back (question 2) | pass |
| 7 | Practice comes back even as a third hard card | E208 | `Logic/CardPicker.swift:121-124` | `practiceMayBeAThirdHardCardAndHardCardsMayEndTheRound` | 2,000 random rounds of hard and easy cards: always exactly one practice, 3 to 5 cards later, before the last new card | pass |
| 8 | A round may end with several hard cards | E208 | `Logic/CardPicker.swift:59` | same test as 7 (`queue.suffix(3)` all hard) | Covered by the 2,000 rounds of 7 | pass |
| 10 | The week starts on the phone's first day | E327, U768 | `Logic/Stats.swift:9`, `Logic/StudyDays.swift:36,105`, `Logic/Numbers.swift:29`, `App/SessionModel.swift:59` (`.current`) | `theWeekStartsOnTheFirstDayOfTheCalendar` (1, 2), `theFirstColumnIsTheFirstDayOfTheWeek` (1, 2, 7), `theGridStartsOnThePhonesFirstDay` (1, 2) | All seven first days, Saturday too: week of 7 days that starts right, day letters and empty squares right. No existing test has a Saturday for the week or the letters | pass |
| 9 | One saved field marks the card being corrected | E463, E478 | `Logic/SessionTypes.swift:41`, `Logic/SessionEngineRound.swift:60,77,84,90` | `aCorrectionAfterContinue`, `flippingOnFromACorrectionKeepsTheNextFirstTry`, `deletingTheCorrectedCardKeepsTheNextFirstTry` | Previous question, app killed, Continue, Skip: the old answer is replaced by "skipped" and marked corrected; no mark is left | pass |

Notes.
- Answer 4: pocket mode is not switched on by the app yet (sensor is module 14), so answers 3 and 4 are true for the logic only.
- Answer 4: when the phone comes out before the 8 s, the sound engine is not dropped (only the 8 s path does that). Same as point 6 of `22-review.md` for Set finished without pocket mode. Known.

## Part B. The words
How: a probe (`dumpWords`) writes every text the engine, `SessionWords`, `Numbers` and `StoreProblem` really make; a script compares them with the words on the named spec line, exactly. No text has a curly quote or other non-ASCII sign. The Reset stats words are in `Screens/NumbersView.swift` and were read there.

| App text | Spec line | Spec words | Verdict | A test pins it |
| --- | --- | --- | --- | --- |
| You missed 3 last time | U1184 | You missed 3 last time | same | yes (with 2) |
| Biology, 15 cards | U1185 | Biology, 15 cards | same. With 1 card: "1 cards" (F1) | yes (with 3), not with 1 |
| Only the 3 I missed | U1186 | Only the 3 I missed | same | yes (with 2) |
| Only the 1 I missed | U1189 | Only the 1 I missed | same | **no** |
| The whole set | U1187 | The whole set | same | yes |
| You missed 3 last time. Nod for only those. Shake for the whole set. (voice, AirPods and camera) | E174, U1189 (Proposed) | the same sentence | same | yes (`theVoiceOnlyOffersANodWhenAHeadIsRead`, with 2; corrected by the lead) |
| You missed 3 last time. (voice, manual) | U1189 (Proposed) | only the first sentence | same | yes (with 1) |
| True? (voice) | U614 | "True?" | same | yes |
| Did you mean true? | U618 | Did you mean true? | same | yes |
| That one was hard to read. Nod for yes, shake for no. | U619 | the same | same | **no** |
| Yes, true | U620 | Yes, true | same | yes |
| No, try again | U621 | No, try again | same | yes |
| Are you sure you want to exit? | U709 | the same | same | yes |
| Your place is saved, so you can continue later. | U710 | the same | same | yes |
| Your answers are saved. | U710 (Proposed) | the same | same | yes |
| Keep studying | U711 | Keep studying | same | yes |
| Exit (exit card) | U712 | Exit | same | yes |
| Paused | U721 | Paused | same | yes |
| Biology, question 7 of 15 | U722 | the same | same | yes (with 2 of 3) |
| Keep going | U724 | Keep going | same | yes |
| Exit (pause) | U725 | Exit | same | yes |
| Set finished | U736 | Set finished | same | yes |
| 80% | U740 | 80% | same | yes (with 33%) |
| 12 of 15 right | U740 | 12 of 15 right | same | yes (with 1 of 3) |
| Study 3 missed | U743 | Study 3 missed | same | yes (with 2) |
| Done | U743 | Done | same | yes |
| 100% | U747 | 100% | same | no literal for 100 |
| 15 of 15 right | U747 | 15 of 15 right | same | yes (template) |
| Study again | U747, E192 | Study again | same | yes |
| 12 of 15 right. Nod to go again. (voice) | U757, E192 (Proposed) | the same | same | yes (with 1 of 2) |
| Missed cards | E480 (Proposed) | Missed cards | same | yes |
| S M T W T F S (week from Sunday) | U768 | S M T W T F S | same | yes |
| Start over? | U921 | Start over? | same | **no** (in Screens/NumbersView) |
| This clears your streak, study time, past sessions and your place in each set. Your sets stay. You cannot undo it. | U921 | the same | same | **no** (screen) |
| Reset stats (button) | U921, U887 | Reset stats | same | **no** (screen) |

Singular and numbers, all run: "Only the 1 I missed", "Nod for only that one.", "Study 1 missed", "0 of 1 right", "1 wrong, 0 skipped", "1 minute", "1 day", "1 question", "1 min" are right. "1 cards" is wrong (F1).

### Listed apart (not mistakes)

**Proposed or plain-screen words that replace spec words**

| App text | Note or spec line | A test pins it |
| --- | --- | --- |
| Start, 3 cards | U337 says Start. Task 22 | yes. "Start, 1 cards" possible (F1) |
| Continue, question 2 of 3 | U337 says Continue. Task 22 asks for these words | yes |
| Continue (a place with nothing left; no screen reaches it) | U337 | yes |
| Biology (name over the score) | U738 | yes |
| 2 wrong, 1 skipped | stands for the tiles Wrong, Skipped (U741) | yes (1 wrong, 1 skipped) |
| Back (on "whole set or missed") | U1189 closes by a swipe | yes |
| Did you mean A? / Yes, A / A? (multiple choice, this or that: answer as written) | U618 shows only true | yes |
| Left: L / Right: R (titles and voice without headphones) | E146 says "left" and "right" first [P] | yes |
| True / False (answer panels) | U368 has True, False on the flashcard back | yes |

**Words no spec has: marks and hints**

| App text | Note or spec line | A test pins it |
| --- | --- | --- |
| Reading, Current, Right, Wrong | marks on an answer | enum cases only, the four words are not pinned |
| Right: next answer. Left: the one before. Down and hold: repeat. (Down and let go: pick.) | hint | yes |
| Down and let go: true. Left and right: false. Left and hold: previous question. Down and hold: repeat. | hint | only "Left and right: false" |
| Left or right: pick that side. Down and hold: repeat. | hint | yes |

**Words no spec has: file problems (StoreProblem.text)**

| App text | Note or spec line | A test pins it |
| --- | --- | --- |
| ... could not be read, so the app starts over with them. The old file is kept. |  | yes |
| ... could not be opened. Changes to them are not saved now. Close the app and open it again. |  | **no** |
| ... could not be saved. The app tries again at the next change. |  | yes |
| Your sets / Your places and missed cards / Your past sessions / Your settings / The app's own notes |  | only Your sets and Your settings |

**Words of the plain page "Numbers" (Numbers.swift; the drawn Stats screen is module 9)**

| App text | Note or spec line | A test pins it |
| --- | --- | --- |
| Today: 14 minutes (1 minute) | U766 has "min today" | yes |
| Daily streak: 6 days (1 day) | U767 has "day streak" | yes |
| Best streak: 7 days (1 day) | U767 "Best streak", "7 days": same | yes |
| Studied in December: 19 days (1 day) | U768 has "19 days studied" | yes |
| December | U768 month name | yes |
| 14 min | U769 "14 min": same | yes |
| Today, Thursday, December 24, 14 minutes / ..., 1 minute (VoiceOver) |  | yes |
| Monday, December 21, no studying (VoiceOver) | U777 has "No studying" | yes |
| This week, This month, This year, All time | E327 names the periods | yes |
| 3 questions, 24 min. 2 right, 1 wrong, 0 skipped (1 question) | U771 "46 questions, 24 min", "39 right", "7 wrong" | yes, but not "1 question" |

Not on the plain screens at all, known from task 22 and left for modules 8 and 9: See answers (U743, E192), the three tiles, Best run, Streak on Set finished, and most Stats words of 4.12.

Unpinned spec words, worth a test each: "Only the 1 I missed", "That one was hard to read. ...", the three Reset stats texts (they sit in a screen file, so a test needs them in `Logic/`).

## Questions for Vince
1. After a round of cards picked in Stats, a nod starts the same cards again and never asks "whole set or missed", also with misses. E528 says it asks if some were missed. Built: picked stays picked ([P] in `brains-report.md`). OK? Not reachable until module 9. Probe `q3PickedRoundWithAMiss` fails on the other reading (`question == askingScope`).
2. "Only 3 cards left": built counts waiting practice too. With 3 new cards and 1 practice card left, a missed card does come back. OK?
3. E200 says "If fewer than 3 cards are left, it does not come back". Your answer and the app: with exactly 3 left it does not either. Change the sentence to "3 cards or fewer"?
4. Percent is rounded to the nearest: 199 of 200 right shows "100%" next to "Study 1 missed". Fine, or show 99%? (Only for sets of 200 cards or more.)

## Probe code that proves F1, F2 and question 1
The whole probe file is `LogicTests/Tests/LogicTests/ProbeWordsTests.swift` in this worktree. It has failing tests on purpose: do not commit it. Below: the part that compiles by itself with the test helpers.

```swift
import Foundation
import Testing
@testable import Logic

/// Temporary probes of task 26, part "words". Not for delivery.
@MainActor
struct ProbeWordsTests {
    private let folder: TestFolder
    private let clock = FakeClock()
    private let sets = [testSet("Biology", cards: 8), testSet("History", cards: 3)]
    init() throws { folder = try TestFolder() }

    private func utc(_ first: Int = 1) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = first
        return calendar
    }
    private func app() -> (Store, SessionKeeper, SessionEngine, OutputLog) {
        let log = OutputLog(), clock = clock, calendar = utc()
        let store = Store(folder: folder.url, starterSets: sets)
        let keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: { calendar })
        let engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: keeper)
        return (store, keeper, engine, log)
    }
    private func tap(_ engine: SessionEngine, _ right: Bool) {
        clock.advance(5); engine.tapAnswer(right ? 0 : 1); clock.advance(1.1)
    }

    @Test func singularCard() throws {
        let card = Bench.card(.trueFalse, 1), bench = Bench()
        #expect(Bench.request([card]).startWords == "Start, 1 card")
        bench.engine.start(Bench.request([card], missed: [card.id]))
        #expect(bench.state.page?.text == ["Biology, 1 card"])
    }

    @Test func q2ResetWhilePaused() throws {
        let (store, keeper, engine, _) = app()
        engine.start(try #require(keeper.newRound(of: sets[0].id)))
        tap(engine, false); tap(engine, false)
        engine.pause(.button)
        store.resetStats()
        engine.resume()
        tap(engine, true)
        print("PROBE q2 whole: sessions=\(store.sessions.map { $0.answers.map(\.result.rawValue) }) places=\(store.progress.places.map { $0.answers.map(\.result.rawValue) }) missed=\(store.progress.cards.values.filter(\.missed).count)")
        #expect(store.sessions.flatMap(\.answers).count <= 1, "answers from before the reset are back in sessions")
        #expect(store.progress.places.flatMap(\.answers).count <= 1, "answers from before the reset are back in the place")
    }

    @Test func q2ResetWhilePausedPicked() throws {
        let (store, keeper, engine, _) = app()
        engine.start(try #require(keeper.newRound(of: sets[0].id)))
        for _ in 0..<2 { tap(engine, false) }
        engine.exit()
        let missed = Set(store.progress.cards.filter(\.value.missed).keys)
        engine.start(try #require(keeper.pickedRound(of: missed)))
        engine.pause(.button)
        store.resetStats()
        engine.resume()
        tap(engine, true)
        print("PROBE q2 picked: missed after reset=\(store.progress.cards.values.filter(\.missed).count)")
        #expect(store.progress.cards.values.filter(\.missed).isEmpty, "old misses are back")
    }

    /// A nod after a picked round with a miss: no question which cards.
    @Test func q3PickedRoundWithAMiss() throws {
        let (store, keeper, engine, log) = app()
        engine.mode = .airPods
        engine.pocketMode = true
        engine.start(try #require(keeper.pickedRound(of: Set(sets[0].cards.prefix(2).map(\.id)))))
        tap(engine, false); tap(engine, true)
        while engine.state.phase != .finished { tap(engine, true) }
        clock.advance(1.5)
        log.lines = []
        engine.movement(GestureEvent(gesture: .nod, confidence: 1, start: clock.now, end: clock.now, fromTouch: false, question: engine.state.question))
        print("PROBE q3 picked: missed=\(store.progress.cards.values.filter(\.missed).count) phase=\(engine.state.phase) heard=\(log.lines)")
        #expect(engine.state.phase == .askingScope)
    }

}
```

Output today:
```text
Test q2ResetWhilePaused(): (store.sessions.flatMap(\.answers).count -> 3) <= 1
Test q2ResetWhilePaused(): (store.progress.places.flatMap(\.answers).count -> 3) <= 1
Test q2ResetWhilePausedPicked(): old misses are back
Test q3PickedRoundWithAMiss(): (engine.state.phase -> .question) == .askingScope
Test singularCard(): (startWords -> "Start, 1 cards") == "Start, 1 card"
Test singularCard(): (page?.text -> ["Biology, 1 cards"]) == ["Biology, 1 card"]
```
