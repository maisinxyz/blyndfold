# Check of task 38 (tabs-logic, against origin/brains-5-and-7)

Linux, Swift 6.1.3. **Verdict: FAIL, two small mistakes.** Nothing was fixed. No screens exist and there is no Simulator: screens and screenshots are not testable here.

| # | Check | Result |
| --- | --- | --- |
| 1 | Full suite on a clean copy | Pass. 524 tests, 0 warnings. Logic, Store and the tested parts only, not the app |
| 2 | Files of today's app | Pass. 60 folders written by the old code (571 finished sittings): no problem reported, same content after saving again. Streak, score, Continue, new round, top sets and missed cards read the same in old and new code |
| 3 | Study | **FAIL**, mistake 1. 1500 random runs of 150 steps: no lost answer, no answer counted twice, one place per kind, study time never too high, streak right. Flipping over midnight counts for the new day |
| 4 | Stats, One session | **FAIL**, mistake 2. Week, month, year, calendar grid and letters: all 7 first weekdays, 8 time zones, 120 days, no difference. Shades right at 1, 9, 13. Number on a button = questions, every time |
| 5 | See answers = Set finished | Pass, also over several sittings and after peeling |
| 6 | Break | Pass. 320000 random presses with clock jumps and closing against my own model: no difference. Summer time does not matter (absolute times) |
| 7 | Settings words | Pass, compared with 4.16 and 4.17 |
| 8 | Five points of 26-cloud-check | Pass (rows 28, 31, 32, 33, 34) |
| 9 | Scope | Pass. Only Logic, Store, LogicTests, work/. Nothing [later], no folders, no screens |

## Mistakes

### 1. Deleting the last open card sets the row back to 0 (small to medium)
Steps: set of 4 cards. Start, answer 3, Exit. Delete card 4. Read `SessionKeeper.progress(of:)`.
Expected: the three studied cards still count, the set is through: row "3 of 3 done".
Actual: before "3 of 4 done", after **"0 of 3 done"**, Study "Card 1 of 3", Start.
Where: `Logic/SetProgress.swift:34`. `continueRound` gives nil for such a place (`Store/SessionKeeper+Rounds.swift:25`, "is finished"), and no finished session exists, so `done` becomes 0.

### 2. Top sets: the numbers do not add up when cards were skipped (small, needs a decision)
Steps: one week with 9 first tries in one set: 6 right, 1 wrong, 2 skipped. `StatsPage.part(for: .week)`.
Expected: engineering-spec 3.4 line 199, "Missed means wrong or skipped, everywhere: Set finished, Stats, ...": "9 questions", "6 right", "3 wrong". The sample in ui-spec 4.12 also adds up (39 + 7 = 46).
Actual: **"9 questions", "6 right", "1 wrong"**, bar shares 6/7 and 1/7. A set with only skips shows "0 right", "0 wrong" and an empty bar.
Where: `Logic/StatsPage.swift:101-104` (the comment at line 36 says it is on purpose; it goes against the spec sentence).

## Source of the probes that show them
Test helpers: `StudyBench`, `testSet`, `TestFolder`.

```swift
// 1
let folder = try TestFolder(), set = testSet("Biology", cards: 4), app = StudyBench(folder, [set], FakeClock())
try app.press(set); app.tap(true, true, true); app.engine.exit()
app.store.sets[0].cards.removeLast()
print(app.keeper.progress(of: set.id)!.rowWords)   // "0 of 3 done"

// 2
let set = testSet("Biology", cards: 9), date = Date(timeIntervalSince1970: 1_798_000_000)
let results: [Logic.Result] = [.right, .right, .right, .right, .right, .right, .wrong, .skipped, .skipped]
let answers = results.enumerated().map { AnswerRecord(card: set.cards[$0.offset].id, result: $0.element, seconds: 1, peeled: false, mode: .manual) }
let session = SessionRecord(id: UUID(), set: set.id, kind: .wholeSet, start: date, end: date,
    day: LocalDay(date, calendar: StudyBench.utc).name, activeSeconds: 60, answers: answers, finished: true)
let row = StatsPage(sessions: [session], sets: [set], now: date, calendar: StudyBench.utc).part(for: .week).sets[0]
print(row.questions, row.right, row.wrong)   // 9 questions, 6 right, 1 wrong
```

## Not mistakes, but the lead should know
- **Flashcards:** a set of only flashcards opens with the card stack (4.1) but shows "New, 0 cards", cannot start and has an empty stack. This follows the task's [P] choice (`canBeAsked`, `Logic/SessionEngineRound.swift:17`), and it goes against the Flashcard row of the table in 4.1 until that function changes. No starter set has flashcards.
- **A card added to a finished set** shows as done at once: 4 finished, add 1, row "5 of 5 done". No spec sentence covers it.
- **Not in this change:** "if the starter sets were deleted, it brings them back first" (4.1, [P]) has no logic. Fixed labels are also not in Logic and are left for the screens: the Study and Stats empty-state texts and buttons, "All sessions", "Peel to see the answer", "Cover the answer", "Tap to listen", "Hear it".
- **A day with under a minute** counts in "days studied" and says "0 min", with no colour.
- **Question 9 of 26-cloud-check** (practice again after flipping back) is still open. No control calls `back()`.

## Not run or not testable here
Screens, screenshots, VoiceOver, Reduce Motion, large text, permissions, airplane mode, app build with Xcode, Simulator. AirPods motion, camera, vibration and stem presses: not testable here. Whether iOS lists two Apple voices with the same name (compact and enhanced), which Settings would show twice. The real ContinuousClock and notification delivery.

## Retest (of a008797, Linux, Swift 6.1.3): FAIL, one new mistake from the fix of mistake 1
| # | Point | Result |
| --- | --- | --- |
| 1 | Late `left()` | Pass. Two stacks, two late lefts each: before, between, paused, after the end, after exit; picked, missed, scope question. Random mix, 500 runs: 1337 stacks kept for a late goodbye, 1889 reopenings, 21414 answers: all in sessions.json, none extra. No event without `started` |
| 2 | Last open card deleted | **FAIL**, below. The case of mistake 1 itself is fixed ("3 of 3 done"). Missed round: right. Opened, never answered: "0 of 3 done", right |
| 3 | Stack without `back()` | Pass. Next swipe after the end is a new sitting with a new id. Streak 1 twice on one day, 2 the next day |
| 4 | `Store.choose` | Pass. Kept after reopening, a late `left()` does not undo it, a deleted set changes nothing, break time stays |
| 5 | Voice without a name | Pass. No row, the chosen one reads as Zoey |
| 6 | The first check again | Pass. Full suite 530 tests, fresh build, 0 warnings. 571 finished sittings of today's files: same. Break 320000 presses, calendar: no difference |
| 7 | Scope | Pass. Only Logic, Store, LogicTests, work/ |

**New mistake: cards never seen show as done (small to medium).** `Store/SessionKeeper+Study.swift:13` and `:15`.
Steps: set of 4 cards. Start, answer 1, Exit. Delete the 3 open cards, add 3 new ones. Read `progress(of:)`.
Expected: the 3 new cards are not done: "1 of 4 done" or "0 of 4 done". Actual: row **"4 of 4 done"**, Study "Card 1 of 4", Start. Before the fix: "0 of 4 done".
Also: delete the studied card too: "3 of 3 done" with no card of the set ever seen. The same after one swipe on Study and replacing all cards.
Cause: `position > 0` is taken as "what is left is through", without looking whether what is left was in that round.

Not counted: a screen that keeps a stack through a session without `left()` now saves nothing from it (by reading; against the comment at `CardStack.swift:17`). A late `left()` loses the flipping time since the last touch, as meant.
Not run: merge with `sets-logic` (review 2 says an edit there brings mistake 1 back), Xcode, Simulator, iPhone, screens, VoiceOver, Reduce Motion, large text, airplane mode. AirPods motion, camera, vibration, stem presses: not testable here. No screenshots: there are no screens.

## Retest 2 (of fec5bc1, Linux): PASS
- My mistake is fixed: 4 cards, 1 answered, 3 replaced gives "1 of 4 done"; that one deleted too, or one swipe then all replaced: "0 of 3 done". Finished before: "1 of 4", "0 of 3". Practice in the queue: "6 of 9". Never answered: "0 of 3". Missed round: unchanged, right.
- Check mistake 1 stays fixed ("3 of 3 done").
- Random mix against my own count, 600 runs of answers, swipes and edits: 96000 rows (3551 where the round cannot go on), no difference.
- Full suite 533 tests, fresh build, 0 warnings. Earlier probes on SetProgress and the late `left()`: no difference. Scope unchanged. Not run: as under Retest.
