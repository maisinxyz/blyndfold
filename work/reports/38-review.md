# Review of task 38 (tabs-logic)

**Verdict: not ready. Fix 1 and 2 before the screens, and decide 3 and 4.** "Proven" means a probe test in a scratch copy, on Linux.
**Merge with `origin/sets-logic`:** no conflict in code, only in `work/ai-log.md`. The merged copy passes all 748 tests. Two things break in meaning: 2 and 8.

## Must fix
**1. A late `left()` loses a real answer. Proven.** `Store/SessionKeeper.swift:31`, `CardStack.left`.
- Steps: swipe a card on Study, press Continue, and only then does `stack.left()` run. That can happen in SwiftUI, where `onDisappear` may come after the start. Answer wrong, then right.
- Expected: the session record has both answers. Actual: only the second. If the first answer also ends the round, the record is finished with **no** answers: Stats never sees the miss, and peeling in See answers does nothing.
- Cause: the late event makes the keeper forget the running sitting. The next save starts it again and takes the new answer for an old one.
- Fix, tried, all tests pass: when the id differs, only `.started` may begin a sitting: `guard case .started = event else { return }`. At most 30 s of flipping time is lost. Add this test.

**2. Mistake 1 of the check: the fix needs two places, or the merge brings it back. Proven.**
- On this branch, one condition in `Store/SessionKeeper+Study.swift:12`: `wasFinished` is also true when a whole-set place with `position > 0` exists. It is only used when nothing can go on, so such a place is through. Gives "3 of 3 done".
- After the merge, saving an edit removes that place (`Logic/ProgressCleaning.swift`, `remove`), and the row is "0 of 3 done" again.
- Fix there: still call `end(place.answers)`, but keep a whole-set place with `position > 0`, with empty answers. Tried: "3 of 3 done" both ways. Two tests in `SavingSetsTests` (lines 220 and 277) expect the place to be gone and must change with it.

## Against a settled sentence
**3. `CardStack.back()` breaks two [S] rules, and no screen needs it. Proven.** `Logic/CardStack.swift:81`, `finished` at line 32.
- Engineering-spec 3.2: "No way back to a question". Answer two cards, `back()` twice, Continue: question 1 is asked again.
- D-150: finish the set by swiping, next day `back()` and one swipe. The same round is finished again and the streak goes from 1 to 2.
- Ui-spec 4.1 only has "swipe: next card".
- Fix: remove `back()`, `finished` and their tests. This also closes question 9 of report 26, and makes the hardest file much easier to explain.

**4. "Study again" can go on in the middle. By reading, and their own test `afterTheMissedAnOpenWholeSetGoesOn` shows it.** `Store/SessionKeeper+Rounds.swift:49`.
- Ui-spec 4.11, no mark, so settled: Study again "starts the whole set again". Here it opens question 3. The other side is D-108: the place is always saved.
- I found no way to reach it by the buttons, because Study always continues the newest place. Fix: ask Vince in one line, or take the special case out.

## Traps for the screens (by reading, unless marked)
**5. The stack's own first touch changes `store.sets`. Proven.** It sets `lastStudied`. The comment at `CardStack.swift:15` says to make a new stack when "the sets changed", so a screen that does that throws the stack away at the first tap. Fix: say "a card or the set was edited or deleted".

**6. Nothing saves which set the user chose.** Arrows, tiles and a row on Sets change `StudyTab.currentID` only. `appState.currentSet` changes when studying starts. Choose Chemistry, go to Break: it says "Back to Biology", and Study opens Biology. Ui-spec 4.1: a tile tap "makes that set the current one". Fix: one function that also saves it, with a test.

**7. Apple's voices are offered but cannot work yet.** `SettingsWords.voices`, `VoiceChoice.name`.
- `Output/Speaker.swift:92` gives no name. The default `""` hides that from the compiler, so the rows would be blank.
- `AppSettings.phononVoice` turns every Apple id into Zoey: the check mark says Samantha, Zoey speaks.
- Fix: remove the default when `Speaker` may be changed, and pass no Apple voices until the voice follows the choice.

**8. `left()` after Reset stats or after saving an edit brings old data back. Proven.** After a reset: one session and a place with the two old answers. After an edit: the deleted card is in the place again. Safe if Study calls `left()` first. Fix: say "before the change" in the comment, and test the order once with the real tabs.

## Smaller
**9. Code nobody needs, or twice.**
- `StackCard.wasMissed`, with the two lines for it in `flipRound`: no spec shows it.
- `SetProgress.missed`: the engine already gives picture 67 its number (`state.missedCount`).
- The card-to-set dictionary now exists three times: `SetLookup`, `FolderStats` (sets-logic), `Numbers`. After the merge let `FolderStats` use `SetLookup`. `Numbers` and `startWords` go with the plain pages.

**10. A card added to a finished set is "done" at once. Proven:** 4 finished, 3 added, "7 of 7 done". With Edit set from sets-logic every user can do this. No spec sentence: ask Vince or log it as [P].

**11. Spec behind code:** `AppState.breakTotal` is not in engineering-spec 4.3 ([P]). Add it after Vince's yes.

**12. Missing tests:** 1, 2 after an edit, 6, 8, and `StudyTab` fed by the real `SetList` (only possible after the merge).

## Hard to explain in one minute
- `BreakTimer.tick`: two clocks. One example in the comment would do: "the wall clock jumped 60 minutes, the steady one 1 second, so the end moves 59:59".
- `SessionFacts(round:)`: finds the sitting of each answer by "the newest one wins". Right, but add the example of two sittings.
- `CardStack`: fine once `back()` is gone.

## Fine
Mistake 2 of the check stands and needs Vince's or the lead's decision; not repeated here. No loose tunable numbers. Linux gives no warnings, and I found no name in `App/`, `Screens/` or `Output/` that clashes with the new types. Not tested: Xcode, Simulator, iPhone.
