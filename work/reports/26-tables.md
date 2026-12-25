# Task 26, part "tables": engineering-spec 4.4 and the tables of 3.2

**Totals: 177 checks. 160 pass, 7 pass only by probe, 0 fail, 10 not built (not counted as fail).**

- Existing suite: `swift test`, 366 tests passed (17 s, Linux, Swift 6.1.3).
- Probes: `LogicTests/Tests/LogicTests/ProbeTablesTests.swift`. 13 probe tests passed, then one test that is written to fail (Question 1) failed as expected.
- Random run: 1,500 seeds, 407,306 events with the real card picker (movements by head and finger, stale ids, taps, Skip, stem 1/2/3, pauses of 7 causes, resume, exit, start, mode change, inputIsLive, pocket mode, permission box, scope and confirm buttons, voice cut off). In every state the voice and the timer fit the table: no crash, nothing that waits for ever, nothing spoken while idle, paused or in the box. No break found.
- Matrix: 13 rare events in each of 9 states. All fit the spec.
- Not testable here: screens, VoiceOver, real voice and sounds, real touches, stem presses, camera, AirPods.

**Result: no wrong behaviour found in the tables.** What is missing is not built (below), and there are two points for Vince.

Code paths are in `My App.swiftpm/`. "Answer:80" means `Logic/SessionEngineAnswer.swift` line 80; also Engine = SessionEngine.swift, Question, Pause, StartAndEnd the same way, State = SessionState.swift, Round = SessionEngineRound.swift, Ports = SessionPorts.swift, Picker = CardPicker.swift, Detector = GestureDetector.swift. Tests: St = SessionEngineStateTests, Ev = SessionEngineEventTests, Pa = SessionEnginePauseTests, Ro = SessionEngineRoundTests, Wo = SessionWordsTests, Fi = SessionEngineFinaleTests, Ge = GestureDetectorTests, Ma = ManualSourceTests.

## Not built (by reading)

1. **The hint "Go left and right to shake"** (3.2 [P], ui-spec line 695: shows for 1.6 s). Steps: a true or false card, drag a little to one side, let go. Expected: the hint. Actual: nothing at all. The text is nowhere in `My App.swiftpm/`. `work/reports/module2-review.md` left it for "modules 5 and 8"; module 5 did not build it and the brains report does not list it. Small. Smallest fix: the detector or source reports "one side only", the screen shows the words. No failing test can be written: there is no API for it yet.
2. **Arrow keys, Space and S** (3.2 manual table, and "Touch is always on purpose" [P]). No key handling exists in the app. Also left out in module 2 (`module2-report.md`). Small. The lead should name the module that builds them.

## Questions for Vince

**1. This or that: "No" to a check while the left answer is still being read.** Built now: the window opens at once, so the right answer is never read. Steps: this or that card, the left answer is being read, an unclear lean left, "L?", shake. Spec 4.5: "Shake cancels it and opens the window again." 4.4: "After the second: Answer now, window". "Again" expects that a window was open. Choices: keep it, or read the rest first. Only camera and AirPods have checks, so nobody can meet this today (`Logic/SessionEngineAnswer.swift:82`). If he wants the rest read, smallest fix: on "no", when the check began in `.option` on this or that, call `readSides()` instead of `openWindow()`. This test fails today:

```swift
@Test func aCancelledCheckStillReadsTheSecondSide() {
    let bench = Bench()
    bench.stand(.thisOrThat, in: .option)               // "L" is being read in the left ear
    bench.head(.leanLeft, confidence: 0.1)               // unclear: "L?"
    bench.voice.finish()
    #expect(bench.after { bench.head(.shake) } == "say R (right) > option")
}
```
```
Expectation failed: (bench.after { bench.head(.shake) } -> "answerNow > window") == "say R (right) > option"
```

**2. Picked cards (from Stats, module 9) finished in pocket mode.** Built now: a nod starts all the picked cards again and never asks, also when some were missed. 4.4 says "It asks whole set or missed first if some were missed". A picked round has no "whole set". By reading: `Store/SessionKeeper+Rounds.swift` gives `missed: []` and `Logic/SessionEngineStartAndEnd.swift:18` asks only for `.wholeSet`. The probe `pocketPickedRound` shows the engine goes straight to question 1 (with a fake keeper). Not reachable today.

## Checks with no test that are worth a lasting test

All are in the probe file and pass today.

1. `falseStatementHeadAndFinger`: nod and shake on a false statement. All engine tests of head nod and shake use a true one. Most worth keeping.
2. `turnLeftIgnoredRestartsNothing`: a turn left that leads nowhere does not give 8 new seconds.
3. `eightSecondsNotLive`: camera off at "whole set or missed" and in a check.
4. `trueFalseRepeatWaitsAgain`: after Repeat, the 1 s and Answer now come again.
5. `randomEvents`: the state always fits the voice and the timer. 4 s; fewer seeds are enough.

## Small notes (no finding)

- `SessionState.finger` holds `.turnLeft` for this or that (`State:69`), though the table says a drag or key cannot go back there. The drag source never sends it. Whoever builds the arrow keys must send left arrow as lean left, not turn left.
- "First silence" counts per question, also after the user has moved in between: repeat at 8 s, turn right, 8 s of nothing, paused (probe `secondSilenceAfterMoving`). 4.5 says "of that question", so it is as written.
- Stem presses, inputIsLive, pocket mode and the permission box are engine only; the app connects them in modules 14 and 15 (brains report). In module 14: the app sends `.leftApp` also for `didEnterBackground` (`Output/AudioSession.swift`), and the engine drops it while a permission box is open.

## The table

### A. 4.4 "What counts in each state"

| # | Rule | Code | Test | Result |
| --- | --- | --- | --- | --- |
| 1 | askingScope, head: nod = only the missed | Answer:10, State:51 | St.askingScopeHeadMovement | pass |
| 2 | askingScope, head: shake = whole set | Answer:10 | St.askingScopeHeadMovement | pass |
| 3 | askingScope: no other movement does anything | State:51 | St.askingScopeHeadMovement | pass |
| 4 | askingScope: the two buttons answer | StartAndEnd:37 | St.askingScopeOnlyTheTwoButtons | pass |
| 5 | askingScope: drags, tap, Skip, stem do nothing | State:57, Engine:92 | St.askingScopeOnlyTheTwoButtons | pass |
| 6 | question: head ignored, also in the 1 s before Answer now | State:53 | St.questionHeadMovementIsIgnored | pass |
| 7 | question: finger movements count | State:59 | St.questionTouchCountsAndTheVoiceStops | pass |
| 8 | question: tap counts | Answer:65 | Ev.tapOnAnAnswer | pass |
| 9 | question: Skip and stem 1/2/3 count | Engine:89-99 | St.questionOptionAndWindowButtonsAndStem | pass |
| 10 | question: the voice stops | Engine:122, Answer:87 | St.questionTouchCounts..., St.questionOptionAndWindowButtonsAndStem | pass |
| 11 | option, window: head counts | State:50 | Ev.movement | pass |
| 12 | option, window: finger counts | State:59 | St.optionAndWindowTouchCounts | pass |
| 13 | option, window: Skip, stem, Back, Pause count | Engine:89-99 | St.questionOptionAndWindowButtonsAndStem, Pa.pauseStopsEverything... | pass |
| 14 | confirming: head only nod and shake | State:51 | St.confirmingHeadMovement | pass |
| 15 | confirming: finger and tap do nothing, the two buttons answer | State:57, Answer:65,80 | St.confirmingButtonsAndStem | pass |
| 16 | confirming: stem 1 pauses | Engine:95 | St.confirmingButtonsAndStem | pass |
| 17 | confirming: stem 2 skips | Answer:109 | St.confirmingButtonsAndStem | pass |
| 18 | confirming: stem 3 does nothing | Answer:48 | St.confirmingButtonsAndStem | pass |
| 19 | listening (whole row) | - | - | not built |
| 20 | feedback: head and finger ignored | State:53 | St.feedbackIgnoresMovementsAndAnswers | pass |
| 21 | feedback: tap on an answer ignored | Answer:65 | St.feedbackIgnoresMovementsAndAnswers | pass |
| 22 | feedback: Pause, stem 1, Back pause | Pause:6 | St.feedbackPauseBackAndSkip | pass |
| 23 | feedback: Skip and stem 2 go to the next card at once, answer stands | Answer:114 | St.feedbackPauseBackAndSkip, Fi.skippingTheFinale... | pass |
| 24 | paused: head (and finger, tap, Skip) ignored | State:53 | St.paused | pass |
| 25 | paused: Keep going resumes | Pause:30 | St.paused | pass |
| 26 | paused: Exit | StartAndEnd:115 | St.paused | pass |
| 27 | paused: one stem press resumes; 2 and 3 do nothing | Engine:93 | St.paused | pass |
| 28 | finished: head counts only in pocket mode (nod) | State:52, StartAndEnd:91 | Ro.aNodInPocketModeGoesAgain, St.finishedIgnoresMovementsAndStem | pass |
| 29 | finished: the nod lasts 8 s | Question:94 | Ro.pocketModeSaysTheScoreAndTheOfferEndsByItself | pass |
| 30 | finished: nod asks "whole set or missed" first if some missed (not for picked cards, see Q2) | StartAndEnd:18,107 | Ro.aNodInPocketModeAsksWhichCardsWhenSomeWereMissed | pass |
| 31 | finished: buttons work | StartAndEnd:107 | Ro.studyMissedAndStudyAgain, Wo.setFinished | pass |
| 32 | finished: finger, Skip, stem do nothing | Engine:94, Answer:119 | St.finishedIgnoresMovementsAndStem (stem in pocket mode: probe) | pass |

### B. 4.4 "Events for each card type"

| # | Rule | Code | Test | Result |
| --- | --- | --- | --- | --- |
| 33 | Card starts / MC: reads the question | Question:33-38 | Ev.cardStarts | pass |
| 34 | Card starts / TF: reads the statement | Question:33-38 | Ev.cardStarts | pass |
| 35 | Card starts / TOT: reads the question | Question:33-38 | Ev.cardStarts | pass |
| 36 | Question read / MC: option 1 | Question:41-43 | Ev.questionRead | pass |
| 37 | Question read / TF: 1 s wait | Question:41-43 | Ev.trueOrFalseWaitsOneSecondForAnswerNow | pass |
| 38 | Question read / TOT: both answers | Question:41-43 | Ev.questionRead | pass |
| 39 | Question read / TF: then Answer now | Question:74 | Ev.trueOrFalseWaits... | pass |
| 40 | Question read / TF: then window | Question:69 | Ev.trueOrFalseWaits... | pass |
| 41 | Question read / TOT: left first, then right | Question:57-66 | Ev.questionRead, optionRead | pass |
| 42 | Option read / MC: Answer now | Question:74 | Ev.optionRead | pass |
| 43 | Option read / MC: window for that option | Question:53, State:litOption | Ev.optionRead, Wo.marksOnTheAnswers | pass |
| 44 | Option read / TF: does not happen | Question:42 | Ev.trueOrFalseWaits... | pass |
| 45 | Option read / TOT: after the second Answer now and window, not after the first | Question:64-66 | Ev.optionRead, answerNowComesAfterTheSecondSide | pass |
| 46 | Nod / MC: picks the option being read | Answer:20-23 | Ev.movement | pass |
| 47 | Nod / TF: answers true | Answer:20-23 | Ev.movement | pass |
| 48 | Nod / TOT: ignored | Answer:20-23 | Ev.movement | pass |
| 49 | Nod / MC: or the last one read | Answer:22 | Ev.turningThroughTheOptions | pass |
| 50 | Nod, shake / TF on a FALSE statement: nod is wrong, shake is right (head and finger) | Answer:87 | none at engine level for head; probe falseStatementHeadAndFinger | pass, only by probe |
| 51 | Shake / MC: ignored | State:67, Answer:24 | Ev.movement | pass |
| 52 | Shake / TF: answers false | State:67, Answer:24 | Ev.movement | pass |
| 53 | Shake / TOT: ignored | State:67, Answer:24 | Ev.movement | pass |
| 54 | Lean left or right / MC: ignored | Answer:23-24 | Ev.movement | pass |
| 55 | Lean left or right / TF: ignored | Answer:23-24 | Ev.movement | pass |
| 56 | Lean left or right / TOT: picks that side | Answer:23-24 | Ev.movement | pass |
| 57 | Turn right / MC: Got it, next option | Answer:26-28 | Ev.movement | pass |
| 58 | Turn right / TF: ignored | Answer:26-28 | Ev.movement | pass |
| 59 | Turn right / TOT: ignored | Answer:26-28 | Ev.movement | pass |
| 60 | Turn right / MC at the last option: reads it again | Answer:28 | Ev.turningThroughTheOptions | pass |
| 61 | Turn left / MC: Got it, option before | Answer:29-44 | Ev.turningThroughTheOptions | pass |
| 62 | Turn left / TF: Got it, previous question | Answer:29-44 | Ev.movement | pass |
| 63 | Turn left / TOT: Got it, previous question | Answer:29-44 | Ev.movement | pass |
| 64 | Turn left / MC at option 1: previous question | Answer:35 | Ev.movement | pass |
| 65 | Turn left, Previous already used / MC: ignored at option 1 | Answer:40, Round:canGoBack | Ev.turnLeftWithNoWayBack | pass |
| 66 | Turn left, Previous already used / TF: ignored | Answer:40, Round:canGoBack | Ev.turnLeftWithNoWayBack | pass |
| 67 | Turn left, Previous already used / TOT: ignored | Answer:40, Round:canGoBack | Ev.turnLeftWithNoWayBack | pass |
| 68 | Turn left, first card / MC: ignored at option 1 | Answer:40, Round:canGoBack | Ev.turnLeftWithNoWayBack | pass |
| 69 | Turn left, first card / TF: ignored | Answer:40, Round:canGoBack | Ev.turnLeftWithNoWayBack | pass |
| 70 | Turn left, first card / TOT: ignored | Answer:40, Round:canGoBack | Ev.turnLeftWithNoWayBack | pass |
| 71 | Turn left ignored: does not restart the 8 s either (all three) | Answer:40 | probe turnLeftIgnoredRestartsNothing | pass, only by probe |
| 72 | Turn left / MC at option 2 with Previous used: still option before | Answer:30 | probe turnLeftAtOption2WithPreviousUsed | pass, only by probe |
| 73 | Head down or 3 presses / MC: Got it, question | Answer:47-51 | Ev.movement | pass |
| 74 | Head down or 3 presses / TF: Got it, question | Answer:47-51 | Ev.movement | pass |
| 75 | Head down or 3 presses / TOT: Got it, question | Answer:47-51 | Ev.movement | pass |
| 76 | Head down / MC: then the same option | Question:41 | Ev.repeatGoesBackToTheSameOption | pass |
| 77 | Head down / TF: then 1 s, Answer now, window again | Question:42 | probe trueFalseRepeatWaitsAgain | pass, only by probe |
| 78 | Head down / TOT: then both answers | Question:43 | Ev.repeatReadsBothSidesAgain | pass |
| 79 | Unclear answer / MC: confirming ("A?") | Answer:71-77 | Ev.movement | pass |
| 80 | Unclear answer / TF: confirming ("True?" / "False?") | Answer:71-77 | Ev.movement | pass |
| 81 | Unclear answer / TOT: confirming ("L?" / "R?") | Answer:71-77 | Ev.movement | pass |
| 82 | Tap on an answer / MC: picks it | Answer:64-67 | Ev.tapOnAnAnswer | pass |
| 83 | Tap on an answer / TF: picks it | Answer:64-67 | Ev.tapOnAnAnswer | pass |
| 84 | Tap on an answer / TOT: picks it | Answer:64-67 | Ev.tapOnAnAnswer | pass |
| 85 | Speech ends / MC, TF, TOT: does not happen (no listening exists) | Question:44 | -  (by reading) | pass |
| 86 | Skip / MC: skipped, next card | Answer:107-113 | Ev.skipOrTwoPresses | pass |
| 87 | Skip / TF: skipped, next card | Answer:107-113 | Ev.skipOrTwoPresses | pass |
| 88 | Skip / TOT: skipped, next card | Answer:107-113 | Ev.skipOrTwoPresses | pass |
| 89 | 2 presses / MC: skipped, next card | Engine:96 | Ev.skipOrTwoPresses | pass |
| 90 | 2 presses / TF: skipped, next card | Engine:96 | Ev.skipOrTwoPresses | pass |
| 91 | 2 presses / TOT: skipped, next card | Engine:96 | Ev.skipOrTwoPresses | pass |
| 92 | 8 s, first time / MC: same as Repeat, no Got it | Question:95 | Ev.eightSecondsOfNothing | pass |
| 93 | 8 s, first time / TF: same | Question:95 | Ev.eightSecondsOfNothing | pass |
| 94 | 8 s, first time / TOT: same | Question:95 | Ev.eightSecondsOfNothing | pass |
| 95 | 8 s, second time / MC: paused, never marked wrong | Question:95 | Ev.eightSecondsOfNothing | pass |
| 96 | 8 s, second time / TF: paused, never marked wrong | Question:95 | Ev.eightSecondsOfNothing | pass |
| 97 | 8 s, second time / TOT: paused, never marked wrong | Question:95 | Ev.eightSecondsOfNothing | pass |
| 98 | Flashcard column (all 16 rows) | Question:44, Round:canBeAsked | flashcards are left out: Ro.flashcardsAreLeftOut | not built |

### C. 4.4 "Events that are the same for every card type"

| # | Rule | Code | Test | Result |
| --- | --- | --- | --- | --- |
| 99 | Right or wrong: goes to feedback | Answer:88-90 | Ev.movement | pass |
| 100 | Right or wrong: the answer is saved (at once) | Answer:92,123 | Ro.anAnswerIsSavedWithItsTimeAndMode, theLastAnswerFinishesTheRound | pass |
| 101 | ...then the next card | Answer:104,133 | Pa.theEightSecondsWaitForALiveInput, Ro.practice... | pass |
| 102 | ...or finished after the last new card | Answer:130-134 | Ro.theLastAnswerFinishesTheRound, practiceStillWaitingIsDropped | pass |
| 103 | Mode switch: the same card goes on | Answer:53 | Pa.modeSwitch | pass |
| 104 | Mode switch: a half-done movement is dropped (new id) | Answer:55 | Pa.modeSwitch | pass |
| 105 | Mode switch: a check is dropped | Answer:56 | Pa.modeSwitch | pass |
| 106 | Mode switch in window/confirming: window opens again with new 8 s | Answer:56 | Pa.modeSwitch | pass |
| 107 | Mode switch while an option is read: goes on reading, no window yet | Answer:56 | probe everyRareEventInEveryState | pass, only by probe |
| 108 | Input not live: 8 s do not run (window) | Question:88 | Pa.theEightSecondsWaitForALiveInput | pass |
| 109 | Input not live: 8 s do not run (askingScope, confirming) | Question:88 | probe eightSecondsNotLive | pass, only by probe |
| 110 | Input not live: Taps work | Answer:65 | Pa.theEightSecondsWaitForALiveInput | pass |
| 111 | Input not live: Skip works | Answer:109 | Pa.theEightSecondsWaitForALiveInput | pass |
| 112 | Pause cause from 3.5: paused (every cause) | Pause:6-24 | Pa.everyCause | pass |
| 113 | Pause cause: the place is saved | Pause:26 | Pa.pauseStopsEverythingAndResumeReadsTheCardAgain | pass |
| 114 | Back arrow: paused with the exit card | Pause:25 | Pa.theExitCard | pass |
| 115 | Resume: question, same card from the start | Pause:62-64 | Pa.pauseStopsEverything... | pass |
| 116 | Resume after feedback: the next card | Pause:64 | Pa.afterFeedbackResumeGoesToTheNextCard, aPauseInTheLastFeedback | pass |
| 117 | Exit: saves the place | StartAndEnd:121 | Ro.leavingHandsOverThePlace | pass |
| 118 | Exit: closes the session | StartAndEnd:122-124 | Ro.leavingHandsOverThePlace | pass |
| 119 | Exit: goes to Study (idle = start page) | StartAndEnd:124, ContentView:33 | Pa.theExitCard (screen: not testable here) | pass |
| 120 | askingScope 8 s twice: the voice stops | Question:93 | Ro.silenceAtTheScopeQuestion | pass |
| 121 | askingScope 8 s twice: the sheet stays | Question:93 | Ro.silenceAtTheScopeQuestion | pass |

### D. State diagram and the sentences under it

| # | Rule | Code | Test | Result |
| --- | --- | --- | --- | --- |
| 122 | idle -> askingScope | StartAndEnd:18-21 | Ro.scopeIsOnlyAskedWhenItMakesSense | pass |
| 123 | idle -> question when nothing was missed (3.4) | StartAndEnd:23 | Ro.scopeIsOnlyAskedWhenItMakesSense | pass |
| 124 | askingScope -> question | StartAndEnd:37 | St.askingScopeHeadMovement | pass |
| 125 | question -> option | Question:49 | Ev.questionRead | pass |
| 126 | option -> window | Question:69 | Ev.optionRead | pass |
| 127 | window -> feedback | Answer:88 | Ev.movement | pass |
| 128 | feedback -> next card | Answer:104 | Pa.theEightSecondsWaitForALiveInput | pass |
| 129 | ... -> finished | StartAndEnd:80 | Ro.theLastAnswerFinishesTheRound | pass |
| 130 | window -> option (next, option before) | Answer:26-33 | Ev.turningThroughTheOptions | pass |
| 131 | option/window -> question (repeat) | Answer:47 | Ev.movement | pass |
| 132 | window -> confirming -> feedback | Answer:69-83 | St.confirmingButtonsAndStem | pass |
| 133 | confirming -> window (shake) | Answer:82 | St.confirmingHeadMovement | pass |
| 134 | flashcard: question -> listening -> feedback | - | - | not built |
| 135 | any state except idle and finished -> paused | Pause:6-24 | Pa.pauseStops..., aPauseAtTheScopeQuestionAsksAgain, aCallDuringThePermissionBoxPauses; feedback: St.feedbackPauseBackAndSkip | pass |
| 136 | idle and finished never pause | Pause:8-11 | St.idleIgnoresEverything; finished: probe everyRareEventInEveryState | pass |
| 137 | paused -> question, same card (askingScope goes back to askingScope) | Pause:61-64 | Pa.pauseStops..., aPauseAtTheScopeQuestionAsksAgain | pass |
| 138 | The 8 s start at the Answer now sound | Question:74-75 | Ev.trueOrFalseWaits..., eightSecondsOfNothing | pass |
| 139 | They start again after every movement that counts | Question:80-89 | Ev.onlyAMovementThatCountsStartsTheEightSecondsAgain | pass |
| 140 | After a cancelled check: new full 8 s | Question:69 | probe confirmFalseStartsNew8s | pass, only by probe |
| 141 | The engine takes time from a clock tests control | Ports:SessionClock | all engine tests use FakeClock | pass |
| 142 | No test waits for real seconds | - | by reading: only theLiveClockRunsLater... uses real time, with 0 s | pass |

### E. 3.2 movement table and its rules (beyond B)

| # | Rule | Code | Test | Result |
| --- | --- | --- | --- | --- |
| 143 | Stem 1 pauses on every card type | Engine:95 | St.questionOptionAndWindowButtonsAndStem (MC), St.confirmingButtonsAndStem (TF); same path for all | pass |
| 144 | Stem 2 skips on every card type | Engine:96 | Ev.skipOrTwoPresses | pass |
| 145 | Stem 3 repeats on every card type | Engine:97 | Ev.movement (press 3) | pass |
| 146 | Head ignored while the question is read, counts from the option on | State:48-55 | St.questionHeadMovementIsIgnored | pass |
| 147 | Tapping an answer always works (D-48) | Answer:64 | Ev.tapOnAnAnswer | pass |
| 148 | Previous works once per question | Round:canGoBack | Ro.previousQuestionReplacesTheAnswerOnce | pass |
| 149 | The new answer replaces the old one in the record | Round:answer | Ro.previousQuestionReplacesTheAnswerOnce | pass |
| 150 | After it the session goes on where it was | Picker:afterAnswer | Ro.afterACorrectionTheSameQuestionComesBack | pass |
| 151 | First question of a round: nothing. After the last answer: over | Round:canGoBack, State:53 | Ro.aRoundThatBeginsInTheMiddleHasNoPreviousQuestion, St.finishedIgnores... | pass |
| 152 | Repeat reads the question again, MC then the option the user was on | Question:41 | Ev.repeatGoesBackToTheSameOption | pass |
| 153 | Movement label words | MovementLabel | CardKindTests.labels | pass |
| 154 | No label for a movement that does not count | SessionModel.moved, State:64 | Wo.aNodBeforeTheFirstOptionIsNoMovement, onlyMovementsOfThisQuestionCount (screen: not testable here) | pass |

### F. 3.2 "Manual mode and keys"

| # | Rule | Code | Test | Result |
| --- | --- | --- | --- | --- |
| 155 | Drag down, let go / MC: pick | Detector:89-96 | Ge.downAndLetGo | pass |
| 156 | Drag down, let go / TF: true | Detector:89-96 | Ge.downAndLetGo | pass |
| 157 | Drag down, let go / TOT: nothing | Detector:131 | Ge.downAndLetGo | pass |
| 158 | Drag down and hold / MC, TF, TOT: repeat | Detector:107-115 | Ge.downAndHeldIsHeadDownOnceAndNoNod | pass |
| 159 | Up arrow: repeat | none | - | not built |
| 160 | Drag right / MC: next option | Detector:121 | Ge.multipleChoiceSideways, St.optionAndWindowTouchCounts | pass |
| 161 | Drag right / TF: nothing alone | Detector:92 | Ge.trueFalseOneSideCountsOnlyWhenHeldLeft | pass |
| 162 | Drag right / TOT: lean right | DragAngle:lean | Ge.thisOrThatSideways, Ma.sidewaysLeansOnlyInThisOrThat | pass |
| 163 | Drag left / MC: option before, then previous question | Detector:121, Answer:29 | Ge.multipleChoiceSideways, St.questionTouchCounts... | pass |
| 164 | Drag left / TF: short drag is nothing | Detector:92 | Ge.trueFalseOneSideCountsOnlyWhenHeldLeft | pass |
| 165 | Drag left / TOT: lean left | Detector:121 | Ge.thisOrThatSideways | pass |
| 166 | Right and left arrow | none | - | not built |
| 167 | Drag left and right / TF: false | Detector:90,117 | Ge.leftAndRightIsOneShake, shakeLimitOnTheSmallerSide | pass |
| 168 | Either side arrow / TF: false | none | - | not built |
| 169 | Down arrow: pick / true | none | - | not built |
| 170 | Space: pause, S: skip | none | - | not built |
| 171 | A sideways drag counts at let go past the limit or after 0.5 s held | Detector:77,89 | Ge.multipleChoiceSideways, holdTime | pass |
| 172 | TF: a short drag to one side says "Go left and right to shake" | none (text is nowhere in the app) | - | not built |
| 173 | TF: drag left held 0.5 s = previous question | Detector:77 | Ge.trueFalseOneSideCountsOnlyWhenHeldLeft | pass |
| 174 | TOT: a drag cannot go to the previous question | CardKind:counting | CardKindTests.whatCounts | pass |
| 175 | Flashcard: no head, no drags | - | module 6 | not built |
| 176 | Drag to angle formula and limits | DragAngle | DragAngleTests.matchesFormula, neverPastLimit | pass |
| 177 | Detector gets the finger angle, not the springing head; one clean return | ManualSource:31-50 | Ma.aFlickBetweenTwoFramesIsNotLost, Ge.theReturnToTheMiddleNeverAnswers | pass |

## Probe code (the ones behind "only by probe" and the random run)

```swift
import Foundation
import Testing
@testable import Logic

@MainActor
struct ProbeTablesTests {
    static let all: [Gesture] = [.nod, .shake, .leanLeft, .leanRight, .turnRight, .turnLeft, .headDown]
    static let asked: [CardKind] = [.multipleChoice, .trueFalse, .thisOrThat]

    private func standing(_ kind: CardKind, _ phase: SessionPhase) -> Bench {
        let bench = Bench(); bench.stand(kind, in: phase); return bench
    }
    private func line(_ tag: String, _ text: String) { print("PROBE \(tag): \(text)") }

    @Test func falseStatementHeadAndFinger() {
        for (gesture, touch) in [(Gesture.nod, false), (.shake, false), (.nod, true), (.shake, true)] {
            var card = Bench.card(.trueFalse, 1); card.answer = "false"
            let bench = Bench()
            bench.engine.start(Bench.request([card]))
            bench.play(to: .window)
            if touch { bench.finger(gesture) } else { bench.head(gesture) }
            #expect(bench.state.picked?.isRight == (gesture == .shake))
            #expect(bench.state.picked?.answer == (gesture == .nod ? 0 : 1))
        }
    }

    @Test func trueFalseRepeatWaitsAgain() {
        let bench = standing(.trueFalse, .window)
        bench.head(.headDown)
        #expect(bench.after { bench.voice.finish() } == " > question")
        #expect(bench.state.head == [])
        #expect(bench.after { bench.clock.advance(1) } == "answerNow > window")
    }

    @Test func turnLeftIgnoredRestartsNothing() {
        for kind in Self.asked {
            let bench = Bench()
            bench.start(kind, .trueFalse)
            bench.play(to: .window)
            bench.clock.advance(7)
            #expect(bench.after { bench.head(.turnLeft) } == " > window", "\(kind)")
            #expect(bench.after { bench.clock.advance(1) } == "say Q1 > question", "\(kind)")
        }
        // Option phase, first card
        let bench = Bench(); bench.start(.multipleChoice); bench.play(to: .option)
        #expect(bench.after { bench.head(.turnLeft) } == " > option")
        #expect(bench.voice.isReading)
    }

    @Test func turnLeftAtOption2WithPreviousUsed() {
        let bench = standing(.multipleChoice, .window)
        bench.head(.turnLeft)                // back to card 1
        bench.engine.tapAnswer(0); bench.clock.advance(1.1)  // card 2 again, previous used
        bench.play(to: .window)
        bench.head(.turnRight); bench.voice.finish()
        #expect(bench.after { bench.head(.turnLeft) } == "gotIt, say A > option")
        bench.voice.finish()
        #expect(bench.after { bench.head(.turnLeft) } == " > window")
    }

    @Test func practiceSideForOptionsAndCheck() {
        let bench = Bench(picker: FakePicker(practiceAfter: 1))
        bench.start(.multipleChoice, .trueFalse, .trueFalse)
        bench.engine.tapAnswer(0); bench.clock.advance(1.1)
        bench.engine.tapAnswer(0)
        #expect(bench.after { bench.clock.advance(1.1) } == "say Q1 (right) > question")
        #expect(bench.after { bench.voice.finish() } == "say A (right) > option")
        bench.voice.finish()
        #expect(bench.after { bench.head(.turnRight) } == "gotIt, say B (right) > option")
        #expect(bench.after { bench.head(.nod, confidence: 0) } == "gotIt, say B? (right) > confirming")
    }

    private func make(_ phase: String) -> Bench {
        switch phase {
        case "askingScope":
            let bench = Bench()
            let cards = Bench.cards(.trueFalse, .trueFalse)
            bench.engine.start(Bench.request(cards, missed: [cards[0].id])); return bench
        case "question": return standing(.multipleChoice, .question)
        case "option": return standing(.multipleChoice, .option)
        case "window": return standing(.multipleChoice, .window)
        case "confirming": return standing(.multipleChoice, .confirming)
        case "feedback": return standing(.multipleChoice, .feedback)
        case "paused": return standing(.multipleChoice, .paused)
        case "box": let b = standing(.multipleChoice, .window); b.engine.permissionBox(isOpen: true); return b
        default:
            let bench = Bench(); bench.start(.trueFalse); bench.engine.tapAnswer(0); bench.clock.advance(1.1); return bench
        }
    }

    @Test func eightSecondsNotLive() {
        for phase in ["askingScope", "confirming", "question"] {
            let bench = make(phase)
            bench.engine.inputIsLive = false
            bench.voice.finish()
            let heard = bench.after { bench.clock.advance(100) }
            line("notLive", "\(phase): \(heard)")
        }
    }

    @Test func secondSilenceAfterMoving() {
        let bench = standing(.multipleChoice, .window)
        bench.clock.advance(8); bench.play(to: .window)      // repeat once
        bench.head(.turnRight); bench.voice.finish()         // the user is active
        line("silence", bench.after { bench.clock.advance(8) })
    }

    @Test func confirmFalseStartsNew8s() {
        let bench = standing(.trueFalse, .window)
        bench.clock.advance(7)
        bench.head(.nod, confidence: 0); bench.voice.finish(); bench.clock.advance(5); bench.head(.shake, confidence: 0)
        #expect(bench.after { bench.clock.advance(7.9) } == " > window")
        #expect(bench.after { bench.clock.advance(0.1) } == "say Q2 > question")
    }

    @Test func thisOrThatCancelledCheckSkipsSecondSide() {
        let bench = standing(.thisOrThat, .option)  // the left side is being read
        line("tot", bench.after { bench.head(.leanLeft, confidence: 0.1) })
        line("tot", bench.after { bench.voice.finish() })
        line("tot", bench.after { bench.head(.shake) })
        line("tot", "after 8 s: " + bench.after { bench.clock.advance(8) })
    }

    @Test func pocketPickedRound() {
        let bench = Bench()
        bench.engine.mode = .airPods; bench.engine.pocketMode = true
        let cards = Bench.cards(.trueFalse, .trueFalse)
        bench.engine.start(Bench.request(cards, kind: .picked))
        bench.engine.skip(); bench.engine.skip()
        bench.clock.advance(1.5)
        bench.keeper.next = Bench.request(cards, kind: .picked)
        line("picked", bench.after { bench.head(.nod) })
    }

    @Test func stemInPocketFinishedAndBox() {
        for times in 1...3 {
            let bench = Bench(); bench.engine.pocketMode = true; bench.start(.trueFalse)
            bench.engine.skip(); bench.clock.advance(1.5)
            line("stemPocket", "\(times): " + bench.after { bench.engine.stemPress(times) } + " head \(bench.state.head)")
            let box = make("box")
            line("stemBox", "\(times): " + box.after { box.engine.stemPress(times) })
        }
    }

    /// Random events, all kinds of cards, the real card picker. The state must always fit the table of 4.4.
    @Test func randomEvents() {
        var broken: [String: String] = [:]
        var steps = 0
        for seed in UInt64(1)...1500 {
            var random = RepeatingRandom(state: seed &* 104729)
            func roll(_ n: Int) -> Int { Int.random(in: 0..<n, using: &random) }
            let bench = Bench(picker: CardPicker(random: RepeatingRandom(state: seed)))
            let cards = (1...(1 + roll(8))).map { Bench.card(Self.asked[roll(3)], $0) }
            let missed: Set<UUID> = roll(2) == 0 ? [cards[0].id] : []
            bench.keeper.next = Bench.request(cards, missed: missed)
            bench.engine.start(Bench.request(cards, missed: missed))
            var live = true, history: [String] = []
            var old = bench.state.question
            for _ in 0..<300 {
                let e = bench.engine
                let choice = roll(30)
                var name = ""
                switch choice {
                case 0...4: bench.voice.finish(); name = "voiceDone"
                case 5, 6: let s = [0.5, 1, 1.1, 1.5, 8, 9][roll(6)]; bench.clock.advance(s); name = "wait \(s)"
                case 7...10: let g = Self.all[roll(7)]; bench.head(g, confidence: [0, 0.1, 1][roll(3)]); name = "head \(g)"
                case 11, 12: let g = Self.all[roll(7)]; bench.finger(g); name = "finger \(g)"
                case 13: e.tapAnswer(roll(5) - 1); name = "tap"
                case 14: e.skip(); name = "skip"
                case 15: let t = 1 + roll(3); e.stemPress(t); name = "stem \(t)"
                case 16: if roll(3) == 0 { e.pause([.button, .back, .airPodOut, .headphonesLost, .leftApp, .interruption, .inputLost][roll(7)]); name = "pause" }
                case 17, 18: e.resume(); name = "resume"
                case 19: e.mode = [.manual, .camera, .airPods][roll(3)]; name = "mode \(e.mode)"
                case 20: live = roll(3) != 0; e.inputIsLive = live; name = "live \(live)"
                case 21: e.pocketMode = roll(2) == 0; name = "pocket"
                case 22: if roll(2) == 0 { e.permissionBox(isOpen: true); name = "boxOpen" }
                case 23: e.permissionBox(isOpen: false); name = "boxClose"
                case 24: e.confirm(roll(2) == 0); name = "confirm"
                case 25: e.chooseScope(onlyMissed: roll(2) == 0); name = "scope"
                case 26: if roll(2) == 0 { e.studyAgain() } else { e.studyMissed() }; name = "again"
                case 27: if roll(8) == 0 { e.exit(); name = "exit" }
                case 28: if bench.state.phase == .idle || bench.state.phase == .finished { e.start(Bench.request(cards, missed: missed)); name = "start" }
                default: if roll(3) == 0 { bench.voice.cutOff(); name = "cut" } else { bench.head(.nod, question: old); name = "stale" }
                }
                if name.isEmpty { continue }
                steps += 1
                history.append("\(name)>\(bench.state.phase)")
                if roll(10) == 0 { old = bench.state.question }
                let s = bench.state, reading = bench.voice.isReading, timers = bench.clock.running
                var wrong: String?
                switch s.phase {
                case .idle, .paused, .permissionBox: if reading || timers != 0 { wrong = "not quiet" }
                case .question: if !reading && timers != 1 { wrong = "nothing to wait for" }
                case .option: if !reading { wrong = "silent option" }
                case .window: if reading || timers != (live ? 1 : 0) { wrong = "timer \(timers) live \(live)" }
                case .confirming: if !reading && timers != (live ? 1 : 0) { wrong = "timer \(timers) live \(live)" }
                case .feedback: if reading || timers != 1 { wrong = "feedback" }
                case .askingScope: if timers > 1 { wrong = "timers" }
                case .finished: if timers > 1 { wrong = "timers" }
                }
                if [.question, .option, .window, .confirming, .feedback].contains(s.phase) && s.card == nil { wrong = "no card" }
                if s.phase == .confirming && s.toConfirm == nil { wrong = "nothing to confirm" }
                if s.phase != .confirming && s.toConfirm != nil { wrong = "toConfirm left" }
                if (s.phase == .paused) != (s.pauseCause != nil) { wrong = "cause" }
                if s.showsExitCard && s.phase != .paused { wrong = "exit card" }
                if let wrong, broken["\(s.phase) \(wrong)"] == nil {
                    broken["\(s.phase) \(wrong)"] = "seed \(seed): " + history.suffix(8).joined(separator: ", ")
                }
            }
        }
        line("random", "steps \(steps), broken \(broken)")
    }
}
```

The rest of the file (the matrix that prints every state and event, and the probes for the notes) stays in the worktree.
