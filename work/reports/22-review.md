# Review of modules 5 and 7 together (tasks 20, 21, 22, 24)

2026-12-24, branch `brains-5-and-7` at ab46bdd. By reading only: no build, no Simulator, no test run, no sound. The voice test page (task 23) is left out.
All paths are inside `My App.swiftpm/`. "Certain" means the code says so. "Suspected" needs an iPhone.

**Verdict.** The session and the saving fit together. I found no way to lose an answer, no hang after a late voice report, and no path where `isCorrecting` lands on the wrong card. Fix 1 to 5 before Vince tests. Number 1 is a choice for the lead or Vince: module 7 cannot be passed without it.

## Certain, by weight

### 1. Module 7 has no screen for its numbers
- **Where:** `Screens/StartView.swift`. `StudyDays`, `Stats` and `Store.resetStats()` are called by tests only.
- **For the user:** Vince cannot see streak, minutes, the calendar or top sets, and cannot press Reset stats. So he cannot check two of his four answers on the phone: Reset stats, and the first day of the week.
- **Spec:** section 6, module 7: "Plain screens show the numbers", done when "the numbers are right". Task 22 put this under "Not now", and no later task has it.
- **Smallest fix:** one plain page from the start screen: minutes today, streak, best streak, days studied this month, top sets for each period, and Reset stats that asks first. All the calculations exist. Or Vince agrees that module 7 is passed together with Stats in module 9.

### 2. Skip during the finale: the vibration goes on into the next question
- **Where:** `Logic/SessionEngineAnswer.swift:114-116`. It stops the sound but not the vibration.
- **For the user:** five right in a row, Skip at once. The next question is read while the phone still gives its strongest hit at 0.72 s and hums until 1.19 s.
- **Smallest fix:** add `vibration.stop()` next to `sounds.stop()`. Extend `skippingTheFinaleStopsItsSound`, which checks the sound only.

### 3. The exit card says something untrue after the last answer
- **Where:** `Logic/SessionWords.swift:52`.
- **For the user:** they answer the last card and tap Back within 1.1 s (2.5 s after a finale). The card says "Your place is saved, so you can continue later." The round is already saved as finished and has no place. After Exit the set says "Start, 15 cards", and the score was never shown.
- **Smallest fix:** when `bar` has no empty piece left, use the other line that exists: "Your answers are saved." Add a test for Back in the last feedback.

### 4. "Nod for only those" when there is no head to nod with
- **Where:** `Logic/SessionEngineStartAndEnd.swift:32`, `Logic/SessionState.swift:57-61`, `Screens/ContentView.swift:33`.
- **For the user:** in manual mode, the only mode today, the voice says "Nod for only those. Shake for the whole set." The page covers the head, and a finger counts for nothing there. Only the two buttons work.
- **Spec:** the code follows it. 4.4 gives a finger only the buttons, and the words are in 3.4 [P] and ui-spec 4.26 (Proposed). The two do not fit together in manual mode. Module 5 also says a whole set can be done "by dragging the head only".
- **Smallest fix:** in manual mode say only "You missed 3 last time." The buttons say the rest. Both parts are [P], so the lead can decide, log it and correct the spec.

### 5. The app shows "Yes" for a nod that did nothing
- **Where:** `App/SessionModel.swift:66`, `Logic/SessionState.swift:57-61`.
- **For the user:** in multiple choice they drag down and let go while the question is still being read. "Yes" shows above the head, but nothing was picked and the voice reads on. It looks like a lost answer. The comment on line 66 says this cannot happen. The hint already leaves out "pick" at that moment.
- The same with "Previous": on the first question, or when it is used up, the label shows and nothing happens.
- **Smallest fix:** leave `.nod` out of `finger` while it is multiple choice and `litOption` is nil. For "Previous", a `canGoBack` value in the state could do the same for label and hint. That one can wait for module 8.

### 6. The sound engine keeps running after a session (the known point)
- **Where:** `Output/SoundPlayer.swift:39`.
- **Smallest right fix, one line:** `func stop() { dropEngine() }`. The next sound already makes a new engine.
- **Why it is enough:** `leave()` calls `stop()`, so Exit and Done let go of it. So does the end of the 8 seconds in pocket mode, as task 24 asks. On the pause page and on Set finished without pocket mode it runs until the user goes on, leaves or the phone locks. Leaving and locking already drop it, and the phone may lock on both pages.
- **Why D-90 holds:** other apps stay paused because of `AVAudioSession`, not because of this engine. Never call `setActive(false)`.
- **Cost:** a pause and a Skip during the feedback also make a new engine. Listen on the iPhone, with AirPods too, that the Pause sound is not late or cut at the start.
- **Other way:** `engine.isAutoShutdownEnabled = true` in `startEngine()`. It would cover the pause page too. But Apple's header warns that sounds can then start late, also in the middle of a session, and does not say after how long it rests, or if a player that waits counts as idle. So not my first choice.

### 7. Small
- **Old starter questions stay on a test phone.** `Store/Store.swift:53`. The first session writes `sets.json`, and from then on the app never reads its own starter file again. If the lead changes a question, Vince's iPhone keeps the old one. No code now: delete the app from the phone after such a change, and write that in `work/vince-checks.md`.
- **The scope question lets the screen turn off.** `Logic/SessionWords.swift:104-107`. 3.6 [S] says the screen stays on during a session. The reason in the comment is good (it can stay open for ever). List it for Vince, because it narrows an [S] rule.
- **`work/vince-checks.md` has nothing for modules 5 and 7 yet.**

## Suspected, only the iPhone can tell
1. **Play again under the question.** `Logic/SessionEnginePause.swift:34`. The sound is loud for about 0.45 s, and the voice starts at the same time. Known since the first review. If it bothers Vince, wait for it as the finale does.
2. **VoiceOver and the app's voice at once.** `Screens/SessionPageView.swift:19` moves VoiceOver to the title just when the voice says "You missed 3 last time". Keep going and Study again also lack `.startsMediaSession`, which the start buttons have.
3. **A voice that never reports its end.** Then a question waits for ever: the 8 s only start after the reading (`Logic/SessionEngineQuestion.swift:33-46`), and the screen stays on. Taps still work. Only fix it if it is seen.
4. **The 3D head keeps drawing behind the pause page.** `Screens/ContentView.swift:27-32`. It costs battery while paused. It is there so the head need not load again. Look at it in module 8.
5. **Saving before the Right sound.** `Logic/SessionEngineAnswer.swift:92`. At least two files are written before the sound and the vibration. Known. Measure with a long `sessions.json`.

## Missing tests
- Skip in the finale stops the vibration (2). Back in the last feedback (3). A nod before the first option is not a movement that counts (5).
- `App/SessionModel.swift` has none. It needs iOS, so its rule for the label is best tested in `SessionState.counts`, which is already in `Logic/`.

## Numbers outside a settings struct
- `Screens/PlainPage.swift:45`: `touch - 14`. The comment explains it. It goes in module 8.
- `Logic/AppSettings.swift:8-22`: the strictness numbers belong in `DetectorSettings` (4.5). Known, planned for module 14.
- The rest is in `SessionSettings`, `CardPickerSettings`, `DifficultySettings`, `StudyDaysSettings` or `PlainLook`.

## Code nobody uses yet
- `Logic/Flipping.swift`, `AnswerFilter`, `pickedRound`, `stemPress`, `pocketMode`, `inputIsLive`, `permissionBox`. Only tests call them. Task 16 asked for them and later modules need them, so leave them. Do not tell Vince that they work in the app.
- `SessionModel.history` and the identifier "Movement,Next,..." (`Screens/HeadPanel.swift:27`) are in the app only for the drag tests. Fine for now. Decide in module 8.

## Hard to explain in one minute
- **`CardPicker.afterAnswer` and `cameFromNext`** (`Logic/CardPicker.swift:93-125`), the hardest part. Say: "After an answer the missed card goes back into the row, 3 to 5 cards later. If you came back to fix an answer, the question you came from stays next."
- **The two marks** (`Logic/SessionTypes.swift:40-41`). Say: "One says: going back is used up here. The other says: this is the card you came back to fix."
- **`SessionKeeper+Progress`.** Say: "Missed follows your newest answer. Difficulty changes once, when the round ends." Explain first that one round can take several sittings.

## Checked and fine
- **`isCorrecting`:** only `goBack()` sets it, any answer clears it, practice never copies it. It is saved, and it goes away with a deleted card. The app had no saving before this field existed, so no old `progress.json` can lack it.
- **Finale:** 2.5 s, also before Set finished. A late timer does nothing after a pause, Skip or exit. A missing sound falls back to 1.1 s.
- **Finished field:** old `sessions.json` files are changed on opening, with their finished rounds. Tested.
- **Reset stats:** clears places, missed cards, difficulty and sessions. The next round starts in the set's order.
- **Set finished in pocket mode:** voice, sound and nod end, the page and its buttons stay.
- **First day of the week:** used in the week period and in the calendar.
- **Pauses:** a lost headphone or a call makes no Pause sound, also when the voice stops first. Leaving the app while already paused is safe.
- **D-41:** nothing on the plain screen shows the right answer after a miss.
- **A finger still down** when the question changes counts for nothing until it lifts.

## Not read or not done
- No tests were run. I did not check the count in the reports.
- Only named, not read line by line: the tests for the card picker, manual source, stats, study days and JSON files. Read in part: `brains-check.md`, the pause, state, event and round tests, the drag tests.
- Not opened: `WholeSetTests`, `brains-tests.md`, `brains-plan.md`, the pictures, all of task 23's files.
- Large text, VoiceOver, Reduce Motion, Swift Playground (T-07), real headphones and calls: not testable by reading.
