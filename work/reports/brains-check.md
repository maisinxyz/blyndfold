# Task 16 full check (checker)

## Round 3

Code at commit 06e1533. Linux, Swift 6.1.3.

**Result: FAIL, on one narrow case (N3), which the N1 fix brought in.** N1 and N2 are fixed.
Clean build with tests: 0 warnings. **317 tests passed** (90 before task 16). Probe file written, run and deleted. Nothing committed.

### Fails

**N3. A card's first try is replaced although Previous question was never used on it.**
- Spec, 3.4: "The first try counts. A new answer after Previous question replaces it." brains-plan [P]: a card met again after flipping back keeps its first try.
- Way A: 4 true or false cards. Card 1 right, card 2 wrong, Exit. On Study flip back one card. Continue (card 2). Previous question, Exit. Flip forward one card. Continue, answer card 2 right.
- Way B: the same up to Previous question, Exit. Delete card 1. Continue, answer card 2 right.
- Expected: card 2 stays wrong.
- Actual, both ways: card 2 is now `right`, `corrected true`, in the score and in Stats.
- Cause: the card Previous question came from keeps its mark. `isCorrecting` is now "marked and has an answer", which is also true for that card if it was answered before (flipped back).
- Also found by the random test (seeds 343, 1126 by flipping; 1608, 2168 by delete or edit). Needs flipping (module 9, not connected yet), Previous question from an already answered card, and leaving in the middle. Low risk today.

### N1 and N2

| Item | Status | Own steps |
| --- | --- | --- |
| N1 correction dropped | **FIXED** | Card after deleted, made unaskable, turned into a flashcard, or untouched: card 1 is right, `corrected true`, not missed, in all four |
| N2 streak day without a question | **FIXED** | Remaining cards without wrong answers, flashcards or deleted, with 0 or 1 cards answered before: no Continue, phase idle, no finished round, no new record. An old request held from before the edit also starts nothing (0 answered) |

### Random-call test again
Real Store files, keeper, engine, picker. New this time: it also checks every Previous question (the next answer must replace, and nothing else may).

| Mix | Runs | First tries / records / finished | Previous / corrections | Result |
| --- | --- | --- | --- | --- |
| Edits, deletes, closings | 1500 | 13089 / 5169 / 3102 | 410 / 334 | PASS |
| Small sets, much Previous and flipping, edits | 2500 | 6392 / 4622 / 2849 | 733 / 513 | **N3 in 4 runs**, all else PASS |
| No edits | 1500 | 18753 / 6222 / 3858 | 428 / 345 | PASS |

Checked and passing in all three: missed list = newest first try, difficulty once per round, no answer twice or lost, record time = measured time, every played sitting saved, no finished round without an answer, no crash, no dropped correction.

### Previous question, flipping, Continue, 4.4
Full suite passes, so every test named in the 4.4 tables below still holds. `SessionEngineEventTests`, State and Pause tests are unchanged in this commit. In `SessionEngineRoundTests` two expectations changed on purpose: a place with nothing to ask and no answers now stays `idle` (N2). The known [P] cases (Previous question once more after flipping back, old answers staying in a place that cannot be asked) are not counted.

---

## Round 2

Code at commit 35de154 (diff from defb8e7). Linux, Swift 6.1.3.

**Result: FAIL, on two narrow cases (N1, N2).** F1 to F3 are fixed, and so are R1, R2, R4 to R6.
Clean build with tests: 0 warnings. **313 tests passed.** Probe file written, run and deleted. No other file changed except this report. Nothing committed.

### Fails, ranked

**N1 (FIXED in round 3). A correction is silently dropped when the card after it goes before Continue.** New in this round.
- Spec, 3.2 (D-70, [S]) "It works once per question. The new answer replaces the old one, also in the stats"; 3.4 "A new answer after Previous question replaces it."
- Steps: 4 true or false cards, new round. Answer card 1 wrong. On card 2 use Previous question. Exit. Delete card 2 (the same happens if it becomes a card that cannot be asked). Continue. Answer card 1 right.
- Expected: card 1 is right, marked corrected, in the score and in Stats.
- Actual: history still says `wrong`, `corrected false`. The Right sound plays, the score keeps the wrong answer.
- Cause: `SessionRound.isCorrecting` needs the mark on `queue[position + 1]`, and that entry is gone.

**N2 (FIXED in round 3). Continue can finish a round with nothing asked and give a streak day.** Review finding 7 is only fixed for new rounds.
- Spec, 3.9 "a day counts after one finished round or five active minutes".
- Steps: 3 this or that cards, start, Exit. Remove the second answer of all three. Continue.
- Expected: nothing to play, no finished round.
- Actual: `continueRound` returns a request, the engine goes straight to finished, `history.finished` has 1 and the streak is 1.
- Cause: `continueRound` checks that the cards exist, not `canBeAsked`. Only happens if an editor lets a card lose its wrong answers.

### Old items

| Item | Status | How checked |
| --- | --- | --- |
| F1 hard cards and practice | **PASS** | Old case now gives `Q4H Q8 Q2H Q5H Q6 Q1H Q4pH Q7 Q3`. 5000 random rounds: every break had only 1 new card left (103 rounds), practice gap always 3 to 5 |
| F2 practice-only sitting | **PASS** | Both sittings saved (36.6 s, 13.1 s) |
| F3 damaged sessions.json | **PASS** | 1440 minutes, no crash. 3000 damaged variants of the five files, then read and played: no crash |
| R1 replaced round | **PASS** | New round asks "You missed 3", 3 cards on the missed list |
| R2 picked round, app closed | **PASS** | Counted at once |
| R3 reset with open place | unchanged, [P] | Still 1 missed after reset, as the lead now states. Fine against 3.9 as a choice for Vince |
| R4 pause sound | **PASS** | Silent for lost headphones and a call |
| R5 Play again cut off | **PASS** | Only Set finished |
| R6 round kind | **PASS** | `state.roundKind` |
| Review 1 picked round | **PASS** | R2, `aPickedRoundClosedWithoutAGoodbye` |
| Review 2 pause sound | **PASS** | `everyCause`, probe |
| Review 3 flip back | **PASS** | First try kept, time saved (`flippingBackThenContinue`, fuzz). See N1 |
| Review 4 old answer | **PASS** | Fuzz: missed list = newest first try |
| Review 5 new round over open one | **PASS** | R1, fuzz: difficulty once per round |
| Review 6 weak tests | **PASS** | `RoundAndSavingTests` uses the real parts; `FakeSounds` records stops |
| Review 7 broken cards | **FAIL (N2)** | New rounds fine |
| Review 8 comment | **PASS** | Read |
| Review 13, 14 | **PASS** | `goesOnWithScope`; `repeatQuestion` gone, `stemPress(3)` and the head-down movement cover repeat |

### 4.4 and the other tables again
- All cell tests named below still exist and pass. `SessionEngineEventTests` is unchanged. State and Pause tests lost only the `repeatQuestion` lines (covered by 3 presses), and `everyCause` now expects silence for lost headphones and a call.
- One change in a cell: "Answer is right or wrong, save the answer" does not save for a card met again after flipping back ([P]). `flippingBackKeepsTheFirstTry` proves it.
- Pause cause rows: PASS, with the new silence ([P] under 3.5 "The Pause sound plays on a pause").
- 3.4 "Never more than two hard in a row": now **PASS** with the [P] limit. 3.9 study time: now **PASS**. 4.3 never crash: now **PASS**. All other rows as in round 1. 3.2/3.4 Previous question: PASS except N1 (600 seeds of `afterACorrectionTheSameQuestionComesBack` pass).

### Random-call test with edits and closings
Real Store files, keeper, engine and picker. 2500 runs of 220 calls, twice: without and with editing cards, deleting and adding cards, deleting sets. Also pauses, permission boxes, flipping on Study, app closed at random.

| Check | Without edits | With edits |
| --- | --- | --- |
| First tries given / records / finished rounds | 32606 / 9961 / 5654 | 22255 / 8246 / 4499 |
| Missed list = newest first try per card | PASS | PASS |
| Difficulty counted once per round | PASS | PASS |
| No answer counted twice, none lost (count per card) | PASS | PASS |
| Record time = active time measured by the test | PASS | PASS |
| Every played sitting has a record; no crash | PASS | PASS |

Reset and saving a flipping round were left out of the random test. Flipping to the end was probed once: place removed, difficulty counted once, PASS.

### Judged [P] choices
All five are acceptable. Practice over the two-hard rule only bit with 1 new card left. `brains-plan.md` is out of date (it still says missed changes when a round ends), and the new [P]s are not in it. `brains-report.md` is still not written (R8).

### Not testable here
Same list as at the end of round 1.

---

# Round 1

Status of the old fails: **F1 fixed, F2 fixed, F3 fixed** (round 2).

Code at commit be193c5 (diff from 9ebd8a8). Linux, Swift 6.1.3. No Xcode, no Simulator.

**Result: FAIL.** Three things break a spec line. All 4.4 cells for the three card types pass.

- Clean build with tests: 0 warnings. `swift test --scratch-path .build/checker`: **285 tests passed**.
- Probes were written in `CheckerProbeTests.swift`, run, and the file deleted. No other file changed except this report.
- Nothing committed, nothing fixed.

## Fails, ranked

### F1. Practice cards put three hard cards in a row while an easier one is left
- Spec, 3.4 Card order: "Never play more than two hard cards (over 0.6) in a row if an easier one is left." (starting rule [P] under [S] D-12, D-61: "Easy cards are spaced between hard ones")
- Steps: `CardPicker(random: RepeatingRandom(state: 7))`. 8 cards, Q1, Q2, Q4, Q5 hard (difficulty 0.9), the rest 0.2. `queue(inSetOrder: false)` gives `Q4H Q8 Q2H Q5H Q6 Q1H Q7 Q3`. Answer the first card wrong: `afterAnswer(.wrong, at: 0)`.
- Expected: no run of three hard cards while an easy one still waits.
- Actual: `Q4H Q8 Q2H Q5H Q4pH Q6 Q1H Q7 Q3` (p = practice). Q2, Q5, Q4 practice are three hard in a row, with Q6, Q7, Q3 easy and left.
- How often: 308 of 500 random rounds (15 cards, 6 hard, hard ones wrong half the time).
- Cause: `spaced()` runs only on a new queue. `practiceGap()` never looks at difficulty.
- No [P] choice in brains-plan.md covers it. `neverThreeHardCardsInARowWhileAnEasierOneIsLeft` only tests a new queue without practice.

### F2. A sitting with only practice (or only a correction of an older answer) loses its study time
- Spec, 3.9: "Study time counts only active time: from the first question, without pauses." and "a day counts after one finished round or five active minutes (D-150)".
- Steps: whole set of 8. Answer card 1 wrong, the next ones right, until the practice card shows. Exit. Continue. Wait 7 s on the practice card, answer it, wait 5 s, Exit.
- Expected: `sessions.json` also holds about 12 s of active time for the second sitting.
- Actual: still 1 record (6.6 s, the first sitting). The second sitting is not saved at all.
- Cause: `SessionKeeper.saveRecord`, the guard `!answers.isEmpty || isFinished || (.flipping ...)`.
- The code comment explains "opening and leaving at once is no session". This sitting was played. Not a [P] in the plan. The same guard drops a sitting where the user only listened and left.

### F3. A broken sessions.json crashes the app
- Spec, 4.3: "If a file cannot be read, keep a copy, start fresh and tell the user. Never crash on bad data."
- Steps: write `sessions.json` as version 1 with one session, `"day":"2026-12-24"`, `"activeSeconds":1e300`. Open `Store`. Call `StudyDays(...).minutes(on:)` for that day (the Stats screen will).
- Expected: no crash.
- Actual: the file loads with no problem reported, then `Fatal error: Double value cannot be converted to Int` in `StudyDays.minutes(on:)`. Signal 4.
- Only a damaged or hand-edited file does this (the app never writes such a number). Low chance, hard crash.

## Not counted as fails, but Vince or the lead should decide

| # | What | Steps and actual | Explained by |
| --- | --- | --- | --- |
| R1 | **Misses of a round that is left and then replaced are lost for good.** | 6 cards, answer 3 wrong, Exit, then start a new round (not Continue). No "You missed 3" question, `progress.cards` is empty, the old place is overwritten at once. History still holds the 3 wrong answers. Spec 3.4 step 1: "If the user missed some last time, the app asks". | [P] in brains-plan: "difficulty and missed lists change when a round ends". The consequence is not written there. |
| R2 | A picked round never "ends" if the app is left and then killed. | Picked round, one wrong, `pause(.leftApp)`, reopen: `progress.cards` 0, history has the wrong answer, no place. | Follows from the same [P]. |
| R3 | Reset stats, then finishing an old place puts pre-reset misses back into the missed list. | 1 wrong, Exit, reset, Continue, rest right: missed list has 1. Spec 3.9: reset "clears ... the missed lists". | Comment in `Store.resetStats` and test `anOpenPlaceGoesOnAfterAReset`. Not in the [P] list. Add it. |
| R4 | `pause(.headphonesLost)` plays the Pause sound, which would come from the speaker. | `headphonesLost: pause > paused`. 3.5 says only "the voice never jumps to the speaker", and "The Pause sound plays on a pause", so the spec is met as written. Note `voiceCut` is silent for exactly this reason. | Ask Vince. |
| R5 | After a pause in the last feedback, resume plays Play again and at once Set finished. | `playAgain, setFinished > finished`. A new sound takes the place of the old one, so Play again is not heard. | Small. |
| R6 | `SessionState` has no round kind. | ui-spec 4.9 needs it for "Your answers are saved." The screen must remember what it started. | Connection note for the Mac. |
| R7 | A deleted set stays in `Stats.topSets`. | Study, delete the set: 1 row with an id that has no set. The screen must filter or name it. | Spec silent. |
| R8 | `brains-report.md` is not written yet (task "Done when": every [P], what is left out of the shared types, Mac connection steps). | Lead's job. | Pending. |

## 4.4 table 1: What counts in each state

S = SessionEngineStateTests, E = EventTests, P = PauseTests, R = RoundTests. "Strong" = asserts sounds and the state after (`Bench.after`), for "ignored" also voice, timers and saves.

| State | Column | Code does | Test | Verdict |
| --- | --- | --- | --- | --- |
| askingScope | Head | nod: only missed. shake: whole set. Others dropped by `head` | S.askingScopeHeadMovement, strong | PASS |
| askingScope | Taps etc. | Only `chooseScope`. Drags, stem 1-3, skip, tap, repeat ignored | S.askingScopeOnlyTheTwoButtons, strong. Back arrow not tested here: probe shows paused with exit card | PASS |
| question | Head | `head` empty, also in the 1 s before Answer now | S.questionHeadMovementIsIgnored (3 types), strong | PASS |
| question | Taps etc. | Drags count, voice stops. Taps, skip, stem, back count | S.questionTouchCountsAndTheVoiceStops, E.tapOnAnAnswer, E.skipOrTwoPresses, S.questionOptionAndWindowButtonsAndStem | PASS |
| option, window | Head | The card's movements | E.movement, strong. S.theSourceIsToldWhatCounts | PASS |
| option, window | Taps etc. | All count, touch never checked | S.optionAndWindowTouchCounts (drags MC only), E.tapOnAnAnswer, S.questionOptionAndWindowButtonsAndStem | PASS |
| confirming | Head | Only nod and shake, never re-checked | S.confirmingHeadMovement (3 types), strong | PASS |
| confirming | Taps etc. | Two buttons, stem 1 pause, 2 skip. Stem 3, tap, drags ignored | S.confirmingButtonsAndStem (TF only), strong | PASS |
| listening | both | Not built (module 6) | none | not in scope |
| feedback | Head | Ignored | S.feedbackIgnoresMovementsAndAnswers, strong | PASS |
| feedback | Taps etc. | Pause, back, stem 1 pause. Skip and stem 2 go to the next card, the answer stands. Flashcard flip: module 6 | S.feedbackPauseBackAndSkip (MC only), strong | PASS |
| paused | Head | Ignored | S.paused, strong | PASS |
| paused | Taps etc. | Keep going, Exit, stem 1. Everything else ignored | S.paused, strong | PASS |
| finished | Head | Only pocket mode: nod starts again, for 8 s from the end of the words | R.aNodInPocketModeGoesAgain, R.pocketModeSaysTheScoreAndClosesByItself, S.finishedIgnoresMovementsAndStem | PASS |
| finished | Taps etc. | studyMissed, studyAgain, exit. Stem, skip, drags ignored | R.studyMissedAndStudyAgain, R.theLastAnswerFinishesTheRound | PASS |

## 4.4 table 2: Events for each card type (flashcard column: module 6, not built)

| Event | Type | Code does | Test | Verdict |
| --- | --- | --- | --- | --- |
| Card starts | MC, TF, TOT | Reads the prompt, state question | E.cardStarts, asserts words and state | PASS |
| Question read | MC | Reads option 1 | E.questionRead | PASS |
| Question read | TF | 1 s, Answer now, window | E.questionRead, E.trueOrFalseWaitsOneSecondForAnswerNow, strong | PASS |
| Question read | TOT | Left then right, each in its ear. No headphones: "Left: ", "Right: " | E.questionRead, R.withoutHeadphonesTheVoiceSaysTheSides | PASS |
| Option read | MC | Answer now, window | E.optionRead | PASS |
| Option read | TF | Does not happen | none needed | PASS |
| Option read | TOT | Answer now after the second only | E.optionRead, E.answerNowComesAfterTheSecondSide | PASS |
| Nod | MC | Picks the lit option. Before option 1: nothing | E.movement, E.turningThroughTheOptions, E.aFingerCanMoveOnBeforeTheFirstOption | PASS |
| Nod | TF | True | E.movement | PASS |
| Nod | TOT | Ignored, silent | E.movement | PASS |
| Shake | MC / TF / TOT | Ignored / False / Ignored | E.movement | PASS |
| Lean | MC / TF / TOT | Ignored / Ignored / picks that side | E.movement. TF and TOT option state: TOT both sides tested | PASS |
| Turn right | MC | Got it, next option. At the last: again | E.movement, E.turningThroughTheOptions | PASS |
| Turn right | TF, TOT | Ignored | E.movement | PASS |
| Turn left | MC | Got it, option before. At option 1: previous question | E.movement, E.turningThroughTheOptions | PASS |
| Turn left | TF, TOT | Got it, previous question | E.movement | PASS |
| Turn left, used or first card | MC, TF, TOT | Silent, nothing | E.turnLeftWithNoWayBack. R.previousQuestionReplacesTheAnswerOnce | PASS |
| Head down, 3 presses | MC | Got it, question, then the same option | E.movement, E.repeatGoesBackToTheSameOption | PASS |
| Head down, 3 presses | TF | Got it, question | E.movement | PASS |
| Head down, 3 presses | TOT | Got it, question and both answers | E.movement, E.repeatReadsBothSidesAgain | PASS |
| Unclear answer | MC, TF, TOT | Got it, says the answer with "?", confirming | E.movement (`.unclear` cells), P.theCutOff (3 strictness levels) | PASS |
| Tap on an answer | MC, TF, TOT | Picks it. A number with no answer: nothing | E.tapOnAnAnswer, strong | PASS |
| Speech ends | MC, TF, TOT | Does not happen | none needed | PASS |
| Skip, 2 presses | MC, TF, TOT | Records skipped, next card, no sound | E.skipOrTwoPresses (words and state only). The "skipped" record: R.theLastAnswerFinishesTheRound, R.goingBackCanStillTurnTheOldAnswerIntoASkip | PASS |
| 8 s, first time | MC, TF, TOT | Repeat without Got it | E.eightSecondsOfNothing, E.repeatGoesBackToTheSameOption, strong | PASS |
| 8 s, second time | MC, TF, TOT | Pauses, cause noAnswer, never wrong | E.eightSecondsOfNothing, asserts saves | PASS |

A movement between the first and the second silence does not reset the count (probe: pause). 4.5 says "if the question already had one", so this is right.

## 4.4 table 3: Events that are the same for every card type

| Event | Code does | Test | Verdict |
| --- | --- | --- | --- |
| Right or wrong | feedback, sound and vibration, saved at once, next after 1.1 s, or finished | R.theLastAnswerFinishesTheRound, S.feedbackIgnoresMovementsAndAnswers, R.theScreenSeesWhatWasPicked | PASS |
| Mode switch | Same card, new id, check dropped, window opens again with new 8 s | P.modeSwitch (TF only), strong | PASS |
| Input not live | 8 s do not run. Taps and Skip work | P.theEightSecondsWaitForALiveInput, strong | PASS |
| Pause cause | paused, place saved | P.everyCause, P.pauseStopsEverythingAndResumeReadsTheCardAgain (12 cases); disk: SessionKeeperTests.oneRecordPerSitting | PASS |
| Back arrow | paused with exit card | P.theExitCard, P.everyCause | PASS |
| Resume | Same card from the start; after feedback the next | P.pauseStopsEverything..., P.afterFeedbackResumeGoesToTheNextCard, P.aPauseInTheLastFeedback | PASS |
| Exit | Place saved, idle | P.theExitCard, R.leavingHandsOverThePlace (engine); SessionKeeperTests.aSetHasOnePlace... (disk) | PASS |
| 8 s twice in askingScope | Asked twice, then silent, sheet stays, nod still works | R.silenceAtTheScopeQuestion, strong. Probe: mode switch afterwards stays silent | PASS |

## 4.4 table 4 (state line and strictness)

| Check | Test | Verdict |
| --- | --- | --- |
| idle to askingScope to question to option to window to feedback to next to finished | R and E tests above; idle ignores all: S.idleIgnoresEverything | PASS |
| window to confirming, shake back to window | S.confirmingHeadMovement | PASS |
| any state but idle and finished to paused to question | P tests; finished cannot pause (code `stopFor`) | PASS |
| listening | module 6, a place is marked, nothing built | PASS |
| Cut-off 0.1 / 0.2 / 0.3, at the cut-off is clear | P.theCutOff | PASS |

## 3.5 Pausing

| Cause or rule | Result | Test | Verdict |
| --- | --- | --- | --- |
| Pause button / space | pause sound, all stopped | P.everyCause | PASS (the key itself: not testable here) |
| Back arrow, Keep studying, Exit | exit card, resume rereads, Exit saves | P.theExitCard | PASS |
| One stem press | pause; again: resume | S.paused, S.confirmingButtonsAndStem | PASS in code; stem: not testable here |
| One AirPod out, both out, headphones lost | cause handled | P.everyCause | PASS in code (see R4); detection not testable here |
| Leaving or closing | no sound, saved | P.everyCause | PASS |
| Call, Siri, alarm; voice cut by iOS | paused; late real cause replaces voiceCut | P.aVoiceThatIOSCutsOffPauses | PASS |
| No answer twice | paused | E.eightSecondsOfNothing | PASS |
| Input lost | paused | P.everyCause | PASS |
| Stops voice, sounds, vibration, timers, head reading | yes; `head` is empty | P.pauseStopsEverything... | PASS |
| Only the user resumes, no countdown | yes | S.paused (60 s) | PASS |
| Permission box | not a pause, question again | P.aPermissionBoxStartsTheQuestionAgain, P.aCallDuringThePermissionBoxPauses | PASS |
| Pause and Play again sounds | yes | P tests | PASS (R5) |
| Late voice reports | ignored | P.lateReportsOfOldTextsDoNothing, every `FakeVoice.finish` | PASS |

## 3.4 A study session

| Rule | Test | Verdict |
| --- | --- | --- |
| Scope asked only for a new whole round with misses; never on Continue | R.scopeIsOnlyAskedWhenItMakesSense, R.onlyTheMissedIsARoundOfItsOwn | PASS (R1) |
| Timing table, 1.1 s, 8 s | E tests above | PASS |
| Right and wrong sound and vibration, no spoken answer | E, R.theScreenSeesWhatWasPicked | PASS |
| Got it only for next, previous, repeat, unclear | E.movement | PASS |
| In a row, resets on skip, correction recounts | R.rightInARowStartsOverAfterASkip, R.aCorrectionCountsTheRowAgain | PASS |
| Skip on every question | E.skipOrTwoPresses | PASS |
| Pocket: words, nod, 8 s closes | R pocket tests | PASS |
| First try counts, correction replaces; percent; missed = wrong or skipped | ScoreTests, R.previousQuestion..., WholeSetTests | PASS |
| Previous: once, not on first card | R.previousQuestion..., R.aRoundThatBeginsInTheMiddle... | PASS |
| Practice after 3 to 5, at most twice, not when too few left, dropped at the end, skipped practice gone | CardPickerTests.aMissedCardComesBack..., practiceComesBackOnceMore, nearTheEnd, wholeRoundsKeepEveryRule, R.practiceStillWaitingIsDropped | PASS |
| Practice: no bar piece, number or score; one side | R.practiceIsHeardOnOneSideAndNeverScored | PASS |
| Leaves missed list only on a later first try | SessionKeeperTests.aNewRoundKnowsWhatWasMissed | PASS |
| First time in set order, then shuffled; difficulty 0.5, -0.15, +0.25, +0.1, 0 to 1 | CardPickerTests, SessionTypesTests, SessionKeeperTests | PASS |
| Never more than two hard in a row | only new queues tested | **FAIL (F1)** |
| Multiple choice 3 or 4, random wrong ones, shuffled | CardPickerTests shown answers | PASS |

## 3.9 Days, streak, stats, flipping, reset

| Rule | Test | Verdict |
| --- | --- | --- |
| Day is the local date of the start; midnight; time zone; summer time | StudyDaysTests, SessionKeeperTests.midnight..., theDayFollowsTheTimeZone... | PASS |
| Day counts after a finished round or 5 minutes; streak ends today or yesterday; best; month | StudyDaysTests | PASS |
| Active time without pauses | R.activeTimeLeavesOutPausesBoxesAndTheEnd, WholeSetTests | PASS in the engine, **FAIL** in saving (F2) |
| Every session saved: card, result, time, peeled | SessionKeeperTests; `peeled` has a field and filter, nothing sets it yet (screen must write it) | PASS |
| Top sets, week/month/year/all, missed per period, filters | StatsTests | PASS (R7) |
| Flipping: place moves, 30 s idle, not scored, finishing | FlippingTests, SessionKeeperTests.flippingMoves... . The Mac must build the flipping snapshot and pass the place's answers in it, or saving would drop them | PASS (calculations) |
| Reset clears sessions, streak, time, difficulty, missed; keeps sets, place, settings | StoreTests.resetClearsOnlyTheStats | PASS (R3) |

## 4.3 files

| Rule | Test | Verdict |
| --- | --- | --- |
| Types as written (later ones left out) | read against 4.3 | PASS |
| sets, progress, sessions, settings, app-state; folder from outside | StoreTests | PASS |
| Version number; newer file kept; old version steps | JSONFileTests, StoreTests.aNewerFileIsKept | PASS |
| Temporary file then swap | JSONFileTests.aHalfWrittenLeftover..., aFailedWrite... | PASS (power loss itself not testable) |
| Unreadable: copy, fresh, tell; no copy then no write; cannot open then no write | JSONFileTests, StoreTests | PASS |
| Never crash on bad data | StoreTests, SessionKeeperTests.aPlaceWithBrokenNumbers... | **FAIL (F3)** |
| One place for whole, one for missed; Continue the newer; picked has none; "Missed cards" | SessionKeeperTests | PASS |
| `day` as "2026-12-23" in every calendar | SessionKeeperTests | PASS |

## Task lines and rules

| Line | Verdict |
| --- | --- |
| Shared types; `Result` hides Swift's (the app already writes `Swift.Result`) | PASS; report of left-out types pending (R8) |
| Engine uses Speaking, SoundPlaying, Vibrating; old reports ignored | PASS |
| Clock controlled by tests, no real waiting (one LiveClock test with 0 s) | PASS |
| Other question's movement dropped; card type and question told | PASS (P.aMovementForAnotherQuestionIsDropped, S.theSourceIsToldWhatCounts) |
| One state value, no SwiftUI, files or sensors; answers and places to a protocol | PASS |
| Headphones from outside; confirming; touch never checked | PASS |
| Card order with a controlled random source | PASS |
| Flashcards: place left, nothing built | PASS |
| Whole starter set, closed halfway, loaded, right score (WholeSetTests, 5 seeds) | PASS |
| Store tests; study time and streak tests | PASS |
| Only new files (39 added, 0 changed); Package.swift, ContentView, specs untouched | PASS |
| Logic/ and Store/ import Foundation only | PASS (28 imports, all Foundation) |
| No network, no packages, nothing [later] | PASS |
| Tunable numbers in settings structs | PASS |
| Fuzz: 1500 random runs of 150 calls (odd phases, double calls, kills, permission box, cut voice): no crash, no doubled answer | PASS (no set edits in the fuzz) |

## Not testable here
Compiling and running in the app (Xcode, iOS 26, the app's compiler), Simulator, screens and ui-spec pictures, Reduce Motion, large text, VoiceOver, airplane mode on a phone, real voice, sounds, audio routes, calls, Siri, permission boxes, `LiveClock` against real touch times, AirPods motion, camera, vibration, stem presses, a real crash or power loss during a write.
