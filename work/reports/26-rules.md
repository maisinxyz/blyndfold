# Task 26, part "rules": every rule of 3.2, 3.4, 3.5, 3.6, 3.9, 4.2, 4.3 and section 7

2026-12-24, commit ae4ca62, Linux, Swift 6.1.3. Logic tests and probes only. No Xcode, no Simulator, no app run.

## Totals

- Checks: **169**
- pass: 133
- pass, only by probe: 4
- FAIL: 6 (arrow keys and space are one finding, F5)
- no test (by reading ok): 5
- not built yet: 20
- not testable here: 1
- Existing suite before the probes: `swift test`, 366 tests passed (15.3 s).
- Findings: 5, all small (0 serious, 0 medium). F1 to F4 cannot be reached on a screen that exists today. F5 can, with a keyboard.

## Findings

### F1. After a correction, Stats and the missed list disagree (small)
- **Steps:** whole set, card 1 wrong, leave. Then a picked round with card 1: right. Continue the whole set, Previous question to card 1, answer wrong.
- **Expected:** 3.4 [P]: missed means wrong or skipped everywhere. The newest answer is wrong, so Stats lists card 1.
- **Actual:** `progress` says missed, `Stats.missedCards` says not. The corrected answer is stored in the older session, and `missedCards` sorts by the start of the session.
- **Where:** `Logic/Stats.swift:55-60` with `Store/SessionKeeper.swift:79-90`.
- **Reach:** no screen calls `missedCards` yet, and the sequence needs picked rounds (module 9).
- **Smallest fix:** save when each corrected answer was given and sort by that, or let Stats use the missed marks in `progress` for which of the period's cards are still missed. The first changes 4.3, so it needs Vince.
- **Probe:** `statsAndTheMissedListAgreeAfterACorrection`. Output: `Expectation failed: (stats.missedCards(...) → []) == ([first] → [BF3B1F14-...])`.

### F2. The exit card can still say the place is saved when it is not (small)
- **Steps:** continue a place whose position is past card 1 and whose earlier cards have no answer (the 4.3 example: five Biology cards, then card 6). Answer the last card, tap Back within 1.1 s.
- **Expected:** ui-spec 4.9 and task 25: "Your answers are saved."
- **Actual:** "Your place is saved, so you can continue later." The round is already saved as finished.
- **Where:** `Logic/SessionWords.swift:61`: `hasPlace` looks for an empty piece in the bar, and passed cards stay empty.
- **Reach:** places like this come from module 11 (first five cards) and module 9 (flipping forward).
- **Smallest fix:** give the state a flag from `isSavedAsFinished` and use that in place of the bar.
- **Probe:** `exitCardAfterTheLastAnswerOfARoundStartedInTheMiddle`. Output: `(bench.state.page?.text.last → "Your place is saved, so you can continue later.") == "Your answers are saved."`

### F3. A third hard card can play after the card on top was deleted (small)
- **Steps:** saved place H H e | H e, position on the easy card (after two hard ones). Delete that card. Continue.
- **Expected:** 3.4 Card order [S]: never more than two hard cards in a row if an easier one is left.
- **Actual:** the third hard card is asked while an easy one waits. Later cards are spaced again after the next answer.
- **Where:** `Logic/CardPicker.swift:148-166` (`repaired` keeps the order and gets no difficulty).
- **Reach:** needs editing a set (module 10).
- **Smallest fix:** run `spaced` on the waiting cards after `repaired`, with the played ones before it. `repaired` then needs the difficulty.
- **Probe:** `aRepairedPlaceStillSpacesHardCards`. Output: `a third hard card in a row plays`.

### F4. Flipping back lets a card be practised more than twice (small)
- **Steps:** card 1 wrong, both practices wrong. Flip back to card 1 and continue, answering it wrong again.
- **Expected:** 3.4 Score [P]: a missed card comes back at most twice in the session.
- **Actual:** 4 practice turns in the round.
- **Where:** `Logic/CardPicker.swift:105` counts only practice before the position, and `:100-102` removes the used ones behind it.
- **Reach:** flipping is module 9. May also be read as "flipping back starts those cards again". Then no change.
- **Smallest fix:** count a card's practice turns that were played, also those behind the position (needs a mark or a count in the saved queue).
- **Probe:** `practiceAtMostTwiceAlsoAfterFlippingBack`. Output: `(practised → 4) <= 2, practised 4 times`.

### F5. No keys: space does not pause, arrows do nothing (small, by reading)
- **Expected:** 3.5 table [S]: "Tap, or the space key". 3.2 table and ui-spec "Keys" (D-03).
- **Actual:** there is no key handling anywhere in `My App.swiftpm` (no `onKeyPress`, `keyboardShortcut` or key command). Module 2's report left the keys "for modules 5 and 8"; no task for module 5 or 7 has them, and they are not in the report to Vince.
- **Smallest fix:** `.keyboardShortcut(.space, modifiers: [])` on Pause now, the rest in module 8. Or the lead notes that all keys wait for module 8.
- **Test:** none possible in LogicTests (screen code). Not testable here.

## Questions for Vince
- **Q1. A pause over midnight.** You pause in the evening, the app stays open, you press Keep going next day and study. Built (as 3.9 says, "a session belongs to the day it started"): all of it counts for yesterday. Probe `aSittingResumedTheNextDay`: days `["2026-12-23"]`, 0 seconds on the 24th, streak on the 25th is 0. Should Keep going on a new day start a new session?
- **Q2. Screen while paused.** 3.6 [S] says the screen stays on during a session. Built (task 22): it may turn off on the pause page and the exit card. Is that right?
- **Q3. Keys (F5).** Build space and arrows now, or with module 8?

## No test today, worth a lasting one
- Answer time for true or false and this or that (probe `answerTimeStartsWhenAMovementCouldCount`).
- Practice gaps, at most twice and the hard rule through the real round with Previous question (probe `practiceGapsAndHardCardsWithPreviousQuestion`; cut to about 300 seeds to stay fast).
- A round that starts at card 6: "6 of 15", score of 10 (probe `startsAtQuestionSixAndScoresTen`).
- A turn with no way back does not restart the 8 seconds (probe `anIgnoredTurnDoesNotRestartTheEightSeconds`).
- Replace `ScoreTests.practiceNeverChangesTheScore`: it compares the score of one list with itself, so it cannot fail.
- Not by a logic test: the movement label (app code), route change never resumes, keys.

## Not run, not testable here
- The app, any screen, the Simulator, Xcode build and warnings: not run.
- Real voice, sounds, vibration, headphones, stem presses, AirPods, camera, calls, lock, proximity sensor, other apps' audio: not testable here.
- Long random runs, broken and killed files, the cell-by-cell list of 4.4 and the words against ui-spec are other agents' parts.


## The checks

Files: `E`/`SE`/`Q`/`A`/`PA`/`RO` = SessionEngine, ...StartAndEnd, ...Question, ...Answer, ...Pause, ...Round; `CP` CardPicker, `SS` SessionState, `SW` SessionWords, `SD` StudyDays, `STA` Stats, `FL` Flipping, `TY` SessionTypes (all in `Logic/`); `SK`/`KP`/`KR` SessionKeeper, +Progress, +Rounds, `ST` Store, `JF` JSONFile (in `Store/`). "Tests" after a name means the file in LogicTests; KeeperTests = SessionKeeperTests, RoundTests = SessionEngineRoundTests, and so on.


### 3.2 the text around the tables

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 1 | Movements per card type (the settled fit) | CardKind.swift:6-13, SS:48-73 | StateTests.theSourceIsToldWhatCounts; EventTests.movement | pass |
| 2 | Lean is ear to shoulder; held is about half a second | GestureDetector.swift (module 2) | GestureDetectorTests.holdTime (module 2, passed by Vince) | pass |
| 3 | Head movement ignored while the question is read; counts while an option is read and after | SS:49-55 | StateTests.questionHeadMovementIsIgnored; EventTests.movement (.option cells) | pass |
| 4 | Taps work while the voice speaks, the voice stops | A:64-67, A:85-88 | StateTests.questionTouchCountsAndTheVoiceStops | pass |
| 5 | Arrow keys work at any moment | none | none. No key handling in the app (finding F5) | FAIL |
| 6 | Unclear movements are confirmed; touch never | A:69-78 | PauseTests.theCutOff; StateTests.optionAndWindowTouchCounts | pass |
| 7 | Previous question works once per question | RO:73-90 | RoundTests.previousQuestionReplacesTheAnswerOnce | pass |
| 8 | New answer replaces the old one, also in the stats | RO:59-63, SK:79-90 | RoundTests.previousQuestionReplacesTheAnswerOnce; KeeperTests.aCorrectionChangesTheRecordItsAnswerIsIn | pass |
| 9 | After it the session goes on where it was | CP:96-101 | RoundTests.afterACorrectionTheSameQuestionComesBack | pass |
| 10 | On the first question it does nothing | RO:77 | EventTests.turnLeftWithNoWayBack | pass |
| 11 | After the last answer the round is over (no way back) | A:133-135 | StateTests.finishedIgnoresMovementsAndStem | pass |
| 12 | Repeat reads the question again, then the option the user was on | Q:35-47, A:47-51 | EventTests.repeatGoesBackToTheSameOption | pass |
| 13 | Movement label Yes, No, Lean left, Lean right, Next, Previous, Repeat | MovementLabel.swift:2-13 | CardKindTests (label arguments, line 17) | pass |
| 14 | Label never says right or wrong; shown in manual mode above the head | App/SessionModel.swift:66-72, Screens/HeadPanel.swift:21 | none (app code) | no test (by reading ok) |
| 15 | Release sends one clean return to the middle; detector gets the asked angle | Inputs/ManualSource.swift | ManualSourceTests.sixQuickSwipesAreSixAnswers (module 2) | pass |
| 16 | Sideways drag counts on let go or after half a second held | GestureDetector.swift | GestureDetectorTests.multipleChoiceSideways | pass |
| 17 | True or false: short one-side drag says "Go left and right to shake" | none | none. Planned for modules 5 and 8 (module2-review.md) | not built yet |
| 18 | True or false: a drag left held is Previous question | GestureDetector.swift | GestureDetectorTests.trueFalseOneSideCountsOnlyWhenHeldLeft | pass |
| 19 | This or that: sideways is always a lean, a finger cannot go back | CardKind.swift:16 | ManualSourceTests.sidewaysLeansOnlyInThisOrThat | pass |
| 20 | Flashcard: no head; arrows do Repeat and Previous | - | module 6 | not built yet |

### 3.4 numbered steps

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 21 | 1. Asks whole set or only missed when some were missed | SE:14-23 | RoundTests.scopeIsOnlyAskedWhenItMakesSense | pass |
| 22 | 1. Words "You missed 3 last time. Nod... Shake..."; manual mode only first sentence | SE:26-34 | RoundTests.theVoiceOnlyOffersANodWhenAHeadIsRead | pass |
| 23 | 1. Only when a new round starts; Continue never asks | SE:17 | RoundTests.scopeIsOnlyAskedWhenItMakesSense (place case) | pass |
| 24 | 1. With nothing missed it starts at once | SE:17 | same test | pass |
| 25 | 2. Other audio is paused and stays paused | Output/AudioSession.swift:13-22 | none | not testable here |
| 26 | 3. Question: read; head ignored until the sound | Q:35-47, SS:49-55 | StateTests.questionHeadMovementIsIgnored | pass |
| 27 | 3. True or false: Answer now 1 s after (flashcard: module 6) | Q:43 | EventTests.trueOrFalseWaitsOneSecondForAnswerNow | pass |
| 28 | 3. Option: multiple choice reads option 1; head counts | Q:42, Q:50-56 | EventTests.questionRead | pass |
| 29 | 3. This or that reads both answers; head counts | Q:58-68 | EventTests.questionRead, optionRead | pass |
| 30 | 3. Window: Answer now after the option or both answers, app waits | Q:70-77 | EventTests.optionRead, answerNowComesAfterTheSecondSide | pass |
| 31 | 3. Turn right: next option and its own window | A:26-28 | EventTests.turningThroughTheOptions | pass |
| 32 | 3. 8 s of nothing: repeats once, the same as Repeat | Q:81-98 | EventTests.eightSecondsOfNothing | pass |
| 33 | 3. 8 more seconds: pauses, never marked wrong | Q:96 | EventTests.eightSecondsOfNothing | pass |
| 34 | 4. Right: Right sound and confetti vibration | A:94-99 | EventTests.tapOnAnAnswer; RoundTests.rightInARowStartsOverAfterASkip | pass |
| 35 | 4. Wrong: Wrong sound and soft buzz | A:100-103 | RoundTests.theScreenSeesWhatWasPicked; EventTests.movement | pass |
| 36 | 4. The voice never says the answer after a miss | A:100-103, SW:84-89 | EventTests.movement ("wrong > feedback" only); SessionWordsTests.marksOnTheAnswers | pass |
| 37 | 4. Next question after 1.1 s | A:93, A:104 | StateTests.feedbackIgnoresMovementsAndAnswers | pass |
| 38 | 4. At five in a row, only when the finale has ended | A:97-98 | FinaleTests.theNextQuestionWaitsForTheFinale, setFinishedWaitsForTheFinaleToo | pass |
| 39 | 5. Got it for next, previous, repeat, unclear; clear answer straight to Right or Wrong | A:27,31,41,49,76 | EventTests.movement | pass |
| 40 | 6. Right in a row builds up by sound and vibration only, no spoken cheering | A:94-99, RO:67-72 | RoundTests.aCorrectionCountsTheRowAgain | pass |
| 41 | 7. Skip on every question type | A:107-120 | EventTests.skipOrTwoPresses | pass |
| 42 | 7. Skip in every mode | A:107-120 (does not look at mode) | none for camera or AirPods mode | no test (by reading ok) |
| 43 | 7. Two stem presses skip (logic only) | E:89-101 | EventTests.skipOrTwoPresses | pass |
| 44 | 7. The card stays in the set and counts as skipped | A:112, RO:54-64 | RoundTests.theLastAnswerFinishesTheRound | pass |
| 45 | 8. Set ends when every card is answered or skipped, or the user stops | RO:40-41, SE:105-118 | RoundTests.theLastAnswerFinishesTheRound, skippingTheLastCard | pass |
| 46 | 8. ...or flipped past | FL:48-49 | FlippingTests.onlyNewCardsKeepASetGoing (flipping UI: module 9) | pass |
| 47 | 8. No timer for a round | (no timer besides 8 s) | none | no test (by reading ok) |
| 48 | 9. Set finished with Study missed | SW:67-74, KR:43-52 | SessionWordsTests.setFinished; KeeperTests.studyMissedAndStudyAgain | pass |
| 49 | 9. See answers button | - | module 8 | not built yet |
| 50 | 9. Nothing missed: the button says Study again | SW:73 | SessionWordsTests.setFinished | pass |
| 51 | 9. Pocket mode: "12 of 15 right. Nod to go again." | SE:92-97 | RoundTests.pocketModeSaysTheScoreAndTheOfferEndsByItself | pass |
| 52 | 9. After 8 s voice and head stop, Set finished stays | Q:95, SE:101-106 | same test | pass |
| 53 | Missed answers under tape, peel and put back | - | module 8/9 | not built yet |
| 54 | App never reveals an answer by itself | SW:84-89 | SessionWordsTests.marksOnTheAnswers | pass |

### 3.4 Score

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 55 | The first try counts | RO:59-63 | RoundTests.flippingBackKeepsTheFirstTry | pass |
| 56 | A new answer after Previous question replaces it | RO:61-63 | RoundTests.previousQuestionReplacesTheAnswerOnce | pass |
| 57 | Missed means wrong or skipped: Set finished, question at start, Study missed | Score.swift:15-23, TY:80, KR:45 | ScoreTests.countsAndPercent; SessionTypesTests.wrongAndSkippedAreMissedAndRightTakesItAway; KeeperTests.studyMissedAndStudyAgain | pass |
| 58 | ...and in Stats (same list everywhere) | STA:55-60 | probe statsAndTheMissedListAgreeAfterACorrection (finding F1) | FAIL |
| 59 | Percent right = right of all cards, 12 of 15 = 80% | Score.swift:11 | ScoreTests.countsAndPercent | pass |
| 60 | A missed card comes back after 3 to 5 other cards | CP:91-125 | CardPickerTests.aMissedCardComesBackAfterThreeToFiveOthers | pass |
| 61 | ...also with Previous question in the round | CP:96-125, RO:87-92 | probe practiceGapsAndHardCardsWithPreviousQuestion (70688 practice turns, 35984 corrections) | pass, only by probe |
| 62 | At most twice | CP:104-106 | CardPickerTests.practiceComesBackOnceMoreWhenWrong | pass |
| 63 | At most twice, also after flipping back | CP:105 | probe practiceAtMostTwiceAlsoAfterFlippingBack (finding F4) | FAIL |
| 64 | Fewer than 3 cards left: it does not come back | CP:130-132 | CardPickerTests.nearTheEndACardOnlyComesBackIfItCanStillBePlayed | pass |
| 65 | Round ends after the last new card, waiting practice dropped | RO:40-41 | RoundTests.practiceStillWaitingIsDropped | pass |
| 66 | A skipped practice card does not come back | CP:104 | CardPickerTests.practiceComesBackOnceMoreWhenWrong (.skipped line) | pass |
| 67 | Practice adds no piece and does not change "Question 7 of 15" | RO:45-48 | RoundTests.practiceIsHeardOnOneSideAndNeverScored | pass |
| 68 | Practice does not change the score | RO:61 | same test (note: ScoreTests.practiceNeverChangesTheScore asserts nothing about this) | pass |
| 69 | Missed card leaves the list when its first try is right in a later round | TY:81, KP:16 | SessionTypesTests.wrongAndSkippedAreMissedAndRightTakesItAway; KeeperTests.anOldAnswerDoesNotBringACardBack | pass |
| 70 | A right practice answer does not remove it | RO:61 | RoundAndSavingTests.aSittingWithOnlyPractice | pass |
| 71 | One piece per question up to 30, above that one plain bar | Screens/QuestionView.swift (continuous bar) | none, module 8 | not built yet |

### 3.4 Card order

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 72 | Hard cards spaced, every card comes up | CP:46-64 | CardPickerTests.neverThreeHardCardsInARowWhileAnEasierOneIsLeft | pass |
| 73 | Practice plays from one side | Q:33, SessionEngineSettings.swift:9 | RoundTests.practiceIsHeardOnOneSideAndNeverScored | pass |
| 74 | First time through: order of the set | KR:17,21-23, CP:37 | RoundAndSavingTests.theFirstTimeThroughStaysInSetOrder | pass |
| 75 | After that: shuffled | CP:32 | CardPickerTests.laterRoundsAreShuffledAndHoldEveryCardOnce | pass |
| 76 | Difficulty starts 0.5; right -0.15, wrong +0.25, skipped +0.1; stays 0 to 1 | TY:57-86 | SessionTypesTests.eachResultMovesTheDifficulty, difficultyStaysBetween0And1 | pass |
| 77 | Never more than two hard (over 0.6) in a row if an easier one is left | CP:42-64 | CardPickerTests.neverThreeHardCardsInARowWhileAnEasierOneIsLeft; wholeRoundsKeepTheHardRuleToo | pass |
| 78 | ...also in a continued round whose card was deleted | CP:148-166 | probe aRepairedPlaceStillSpacesHardCards (finding F3) | FAIL |
| 79 | ...also with Previous question | CP:96-101 | probe practiceGapsAndHardCardsWithPreviousQuestion | pass, only by probe |
| 80 | A practice card may be a third one; a round may end with several hard ones | CP:120-124 | CardPickerTests.practiceMayBeAThirdHardCardAndHardCardsMayEndTheRound | pass |
| 81 | Two hard cards, then practice: no third where a place fits | CP:117-124 | CardPickerTests.practiceMakesNoThirdHardCardInARow | pass |

### 3.5 text and table

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 82 | A pause stops voice, sounds, head reading, all timers | PA:53-58, PA:6-28 | PauseTests.pauseStopsEverythingAndResumeReadsTheCardAgain | pass |
| 83 | ...camera and microphone | - | modules 6 and 14 | not built yet |
| 84 | Pause button by tap | Screens/QuestionView.swift:39 | PauseTests.everyCause(.button) (logic) | pass |
| 85 | Pause by the space key | none | none (finding F5) | FAIL |
| 86 | Back arrow: exit card over the paused session | PA:24-25, SW:50-53 | SessionWordsTests.pausedAndTheExitCard | pass |
| 87 | Keep studying resumes; Exit saves the place and goes to Study | SE:116-126, KP:22-38 | PauseTests.theExitCard; KeeperTests.aSittingWithoutAnAnswerLeavesNoRecordButKeepsThePlace | pass |
| 88 | Exit card words are true about the place | SW:61 | SessionWordsTests.theExitCardAfterTheLastAnswer; probe fails for a round started mid-set (finding F2) | FAIL |
| 89 | One stem press pauses (logic) | E:92-96 | StateTests.questionOptionAndWindowButtonsAndStem | pass |
| 90 | One AirPod out | cause exists, nothing sends it | PauseTests.everyCause(.airPodOut) | not built yet |
| 91 | Headphones lost pauses | Output/AudioSession.swift:54-56 | PauseTests.everyCause(.headphonesLost) (logic) | pass |
| 92 | The voice never jumps to the speaker by itself | PA:27 | PauseTests.aVoiceThatIOSCutsOffPauses (logic); real route change not testable here | pass |
| 93 | Leaving the app, Control Center, a lock | Screens/ContentView.swift:40-42 | PauseTests.everyCause(.leftApp) (logic); scene change has no test | pass |
| 94 | Call, Siri, alarm | Output/AudioSession.swift:50-52 | PauseTests.everyCause(.interruption) (logic) | pass |
| 95 | No answer twice | Q:96 | EventTests.eightSecondsOfNothing | pass |
| 96 | Input lost | cause exists, nothing sends it | PauseTests.everyCause(.inputLost) | not built yet |
| 97 | Someone talking | - | [later] | not built yet |
| 98 | Only the user resumes: play, stem press, Keep going | PA:30-36, E:93 | StateTests.paused (a minute passes, nothing) | pass |
| 99 | Putting an AirPod back does not resume; no countdown | App/SessionModel.swift:39 (only sets hasHeadphones) | none for a route change | no test (by reading ok) |
| 100 | Resume reads the current question from the start | PA:61-64 | PauseTests.pauseStopsEverythingAndResumeReadsTheCardAgain | pass |
| 101 | Pause after the answer: resume goes to the next question | PA:61-64 | PauseTests.afterFeedbackResumeGoesToTheNextCard, aPauseInTheLastFeedback | pass |
| 102 | iOS permission box is not leaving; question starts again | PA:39-49 | PauseTests.aPermissionBoxStartsTheQuestionAgain (nothing calls it until module 6) | pass |
| 103 | Pause sound on pause, Play again on resume | PA:27, PA:34 | StateTests.paused; PauseTests.everyCause | pass |
| 104 | No sound when the app is left | PA:27 | PauseTests.everyCause | pass |
| 105 | Headphones lost or call: no Pause sound | PA:27 | PauseTests.everyCause | pass |

### 3.6 pocket mode, the logic part (bus mode and dozing are [later])

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 106 | Screen stays on during a session | SW:104-110 | SessionWordsTests.theScreenStaysOnOnlyWhileSomethingIsAsked (off while paused: question Q2) | pass |
| 107 | Pocket mode = session in AirPods mode and sensor covered; ends when clear or session ends | E:19 (a flag only) | none, module 15 | not built yet |
| 108 | While on, touches are ignored | - | module 15 | not built yet |
| 109 | Devices without sensor: no pocket mode, session works | E:19 (default false) | all engine tests run with it off | pass |
| 110 | Offer ends when pocket mode ends | E:19, SE:101-106 | RoundTests.leavingPocketModeOrTheAppStopsTheOffer | pass |
| 111 | Plan B (background audio) | - | not built, needs Vince | not built yet |
| 112 | Bus mode, dozing | - | [later] | not built yet |

### 3.9 what modules 5 and 7 build

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 113 | Five starter sets, Premade sets folder, folders | - | module 3 (done) and 12 | not built yet |
| 114 | Order of sets: last studied first, then never studied newest first | Screens/StartView.swift:16 shows stored order | none, module 9 | not built yet |
| 115 | Study tab looks, iPad cover | - | module 9 | not built yet |
| 116 | Every session saved: each card, result, answer time, tape peeled | SK:92-104, TY:12-19 | StoreTests.everyFileIsSavedAtOnce; SessionTypesTests.answersAndSessionsSurviveSaving (peeled is set in module 9) | pass |
| 117 | Filter by wrong, skipped, looked at; study just those | STA:68-81, KR:38-41 | StatsTests.filtersOfOneSession; KeeperTests.pickedCardsOfOneSet (screen: module 9) | pass |
| 118 | Study time: from the first question | Q:13, SE:72-80 | RoundTests.activeTimeLeavesOutPausesBoxesAndTheEnd | pass |
| 119 | Study time: without pauses | PA:57, RO:100-113 | same test | pass |
| 120 | Streak: one finished round counts | SD:73 | StudyDaysTests.fiveMinutesInTotalOrOneFinishedRoundCount | pass |
| 121 | Streak: five active minutes count | SD:55,75 | same test | pass |
| 122 | Days follow the local calendar | SD:9-13, SK:61 | StudyDaysTests.midnightStartsANewDay, theTimeZoneDecidesTheDay | pass |
| 123 | A session belongs to the day it started | SK:59-63 | KeeperTests.midnightDoesNotSplitASitting (see question Q1) | pass |
| 124 | Streak ends today or yesterday | SD:83-85 | StudyDaysTests.theStreakEndsTodayOrYesterday | pass |
| 125 | Flipping: no speaking, no right or wrong; progress and streak | FL:33-46, SK:94 | FlippingTests.flippingGivesNoAnswers; KeeperTests.flippingMovesTheCardNumberOfTheWholeSet (UI: module 9) | pass |
| 126 | Flipping time stops after 30 s without a touch | FL:5-31 | FlippingTests.timeRunsBetweenTouchesAndStopsAfterThirtySeconds | pass |
| 127 | Flipping through the whole set counts as finishing | FL:49, KP:32 | FlippingTests.onlyNewCardsKeepASetGoing; KeeperTests.flippingMovesTheCardNumberOfTheWholeSet (nothing sends it until module 9) | pass |
| 128 | Stats: daily streak, month calendar, minutes today | Numbers.swift:33-57 | NumbersTests.theFacts, theGridStartsOnThePhonesFirstDay | pass |
| 129 | Top sets by study time, week, month, year, all time | STA:32-53 | StatsTests.setsAreRankedByTime, periodsHoldToday | pass |
| 130 | Week starts on the first day set on the phone | STA:10, SD:36 | StatsTests.theWeekStartsOnTheFirstDayOfTheCalendar | pass |
| 131 | Reset stats clears sessions, streak, time, difficulty, missed, open rounds | ST:63-66 | StoreTests.resetClearsOnlyTheStats; KeeperTests.aResetEndsEveryOpenRound | pass |
| 132 | Reset stats keeps sets and settings (head data: module 14) | ST:63-66 | StoreTests.resetClearsOnlyTheStats | pass |
| 133 | Recap card, daily reminder | - | [later] | not built yet |

### 4.2 rules

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 134 | Logic has no screens or hardware (no SwiftUI, sensors); Store too | imports are Foundation and Observation only | the Linux build compiles them | pass |
| 135 | Outputs, clock, picker, keeper sit behind protocols | SessionPorts.swift, Outputs.swift | SessionFakes.swift stands in for each | pass |
| 136 | GestureDetector pure, no own clock, engine says what counts | GestureDetector.swift; SS:48-73 | GestureDetectorTests (module 2); StateTests.theSourceIsToldWhatCounts | pass |
| 137 | SessionEngine hands every change to Store | E:130-132 | RoundTests.theLastAnswerFinishesTheRound; PauseTests.theExitCard | pass |
| 138 | CardPicker saves nothing; Speaker, sounds, haptics do not decide when | CardPicker.swift, Outputs.swift | none (by reading) | no test (by reading ok) |
| 139 | Store saves after each answer and each edit, holds no screen state | ST:22-27 | StoreTests.everyFileIsSavedAtOnce; KeeperTests.oneRecordPerSitting | pass |
| 140 | SpeechMatcher, QuestionMaker | - | modules 6 and 12 | not built yet |
| 141 | AppName in one place | no such part yet | none | not built yet |
| 142 | ManualSource gets one hint: turn or lean | Inputs/ManualSource.swift:28-32 | ManualSourceTests.sidewaysLeansOnlyInThisOrThat | pass |
| 143 | Touch events carry fromTouch: interrupt voice, no unclear check | A:71 | StateTests.optionAndWindowTouchCounts | pass |
| 144 | Every event carries its question; an old one is dropped | SS:64-66 | PauseTests.aMovementForAnotherQuestionIsDropped | pass |

### 4.3 rules

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 145 | Saved words of the types never change | TY | SessionTypesTests.theSavedWordsNeverChange | pass |
| 146 | Signs and units | HeadSample.swift | module 2 | pass |
| 147 | seconds: from the first moment a movement could count to its end (multiple choice, tap before = 0, checked answer) | A:62, A:70, Q:54 | RoundTests.anAnswerIsSavedWithItsTimeAndMode, aCheckedAnswerEndsWithItsOwnMovement | pass |
| 148 | ...true or false from Answer now, this or that from the first side | Q:62, Q:74 | probe answerTimeStartsWhenAMovementCouldCount | pass, only by probe |
| 149 | day is the local date the session started, "2026-12-23" | SK:61, SD:29 | KeeperTests.theDayIsWrittenTheSameInEveryCalendar | pass |
| 150 | isCorrecting marks one card; only its answer replaces the first try | RO:61-63, RO:91 | RoundAndSavingTests.onlyACorrectedCardLosesItsFirstTry | pass |
| 151 | The mark goes as soon as any card is answered | RO:83-86 | RoundTests.flippingOnEndsACorrection | pass |
| 152 | usedPrevious only says Previous is used up there | RO:77, CP:98 | CardPickerTests.anOldMarkNeverLeavesTwoPracticeTurns | pass |
| 153 | One place for the whole set and one for the missed; Continue opens the newer | KP:22-38, KR:22-35 | KeeperTests.aSetHasOnePlaceForTheWholeAndOneForTheMissed | pass |
| 154 | Round started at card 6: no way back before it | RO:76-81 | RoundTests.aRoundThatBeginsInTheMiddleHasNoPreviousQuestion | pass |
| 155 | Biology example: question 6 of 15, score counts the 10 left | RO:43-48 | probe startsAtQuestionSixAndScoresTen (making that place: module 11) | pass, only by probe |
| 156 | picked: from Stats or a filter, set empty when several sets, "Missed cards" | KR:38-41, KR:62 | KeeperTests.pickedCardsOfSeveralSets | pass |
| 157 | Picked: each answer counts for the set of its card | STA:36-47 | StatsTests.pickedCardsCountForTheirOwnSet | pass |
| 158 | No place for a picked round: leaving ends it, keeps the answers | KP:10-15 | KeeperTests.pickedCardsOfSeveralSets | pass |
| 159 | answerWith and voice empty = best available, automatic | AppSettings.swift:26,29 | AppSettingsTests | pass |
| 160 | File names of the table (sets, progress, sessions, settings, app-state) | ST:54-58 | StoreTests.everyFileIsSavedAtOnce | pass |
| 161 | folders.json, draft.json, head-profile.json | - | later modules | not built yet |
| 162 | Each file has a version number | JF:56 | JSONFileTests.anOldVersionGoesThroughTheStepsItNeeds | pass |
| 163 | Write a temporary file, then swap | JF:44-55 | JSONFileTests.aFailedWriteLeavesTheOldFile, aHalfWrittenLeftoverChangesNothing | pass |
| 164 | Unreadable file: keep a copy, start fresh, tell the user, never crash | JF:28-42, ST:48-53 | JSONFileTests.unreadableIsKeptAndStartsFresh; StoreTests.aBrokenFileStartsFreshAndTheOthersStay | pass |
| 165 | True or false stores "true"/"false"; multiple choice has three wrong | Card.swift:8 | StarterSetsTests (module 3) | pass |

### Section 7 rows

| # | Rule | Code | Proof | Result |
| --- | --- | --- | --- | --- |
| 166 | Session engine: every cell of 4.4 with fake clock, voice, gestures (flashcard cells and fake speech: module 6) | - | StateTests, EventTests, PauseTests, RoundTests (cell-by-cell check of 4.4 is another part) | pass |
| 167 | Card order and score: every card, hard rule, practice never scores, correction does | - | CardPickerTests.wholeRoundsKeepEveryRule, wholeRoundsKeepTheHardRuleToo; ScoreTests.aCorrectedAnswerChangesTheScore | pass |
| 168 | Store: save and load, old version, broken file, leaving mid card | - | StoreTests.everyFileIsSavedAtOnce, sessionsOfAnEarlierBuildStay, aBrokenFileStartsFreshAndTheOthersStay; KeeperTests.closedInTheMiddleOfACardAndOpenedAgain | pass |
| 169 | Study time and streak: pauses, midnight, time zone, days missed | - | RoundTests.activeTimeLeavesOutPausesBoxesAndTheEnd; StudyDaysTests.midnightStartsANewDay, aChangedTimeZoneNeverMovesOldDays, aMissedDayEndsTheStreakButNotTheBestOne | pass |

## The probes, full code

`LogicTests/Tests/LogicTests/ProbeRulesTests.swift` (left in this worktree, not for committing: four of them fail on purpose).

```swift
import Foundation
import Testing
@testable import Logic

@MainActor
struct ProbeRulesTests {
    private func calendar() -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    private func tf(_ n: Int) -> [Card] { (1...n).map { Bench.card(.trueFalse, $0) } }
    private func turn(_ c: Card) -> QueuedCard { FakePicker.entry(c) }

    // F1: exit card after the last answer of a round that did not start at card 1
    @Test func exitCardAfterTheLastAnswerOfARoundStartedInTheMiddle() {
        let cards = tf(2)
        let place = Place(set: UUID(), kind: .wholeSet, queue: cards.map(turn), position: 1, answers: [],
                          activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
        let bench = Bench()
        bench.engine.start(Bench.request(cards, place: place))
        bench.engine.tapAnswer(0)
        #expect(bench.keeper.events.last == "finished")  // no place is left
        bench.engine.back()
        #expect(bench.state.page?.text.last == "Your answers are saved.")
    }

    // F2: Stats and the missed list disagree after a correction
    @Test func statsAndTheMissedListAgreeAfterACorrection() throws {
        let folder = try TestFolder(), set = testSet("Biology", cards: 4), clock = FakeClock(), log = OutputLog()
        let store = Store(folder: folder.url, starterSets: [set]), utc = calendar()
        let keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: { utc })
        let engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: 1)), keeper: keeper)
        func tap(_ right: Bool) { clock.advance(2); engine.tapAnswer(right ? 0 : 1); clock.advance(1.1) }
        let first = set.cards[0].id
        engine.start(try #require(keeper.newRound(of: set.id))); tap(false); engine.exit()           // card 1 wrong
        engine.start(try #require(keeper.pickedRound(of: [first]))); tap(true); engine.exit()        // later: right
        engine.start(try #require(keeper.continueRound(of: set.id)))
        engine.movement(GestureEvent(gesture: .turnLeft, confidence: 1, start: clock.now, end: clock.now, fromTouch: true,
                                     question: engine.state.question))
        #expect(engine.state.card?.id == first)
        tap(false)                                                                                    // newest answer: wrong
        #expect(store.progress.cards[first]?.missed == true)
        let stats = Stats(sessions: store.sessions, setOfCard: Dictionary(uniqueKeysWithValues: set.cards.map { ($0.id, set.id) }), calendar: utc)
        #expect(stats.missedCards(in: .allTime, today: LocalDay(Date(timeIntervalSince1970: 1_798_000_000), calendar: utc)) == [first])
    }

    // F3: the card on top of a saved place was deleted
    @Test func aRepairedPlaceStillSpacesHardCards() {
        let cards = tf(5)  // H H e | H e
        let hard = Set([0, 1, 3].map { cards[$0].id })
        let bench = Bench(picker: CardPicker(random: RepeatingRandom(state: 1)))
        let answers = cards.prefix(2).map { AnswerRecord(card: $0.id, result: .wrong, seconds: 1, peeled: false, corrected: false, mode: .manual) }
        let place = Place(set: UUID(), kind: .wholeSet, queue: cards.map(turn), position: 2, answers: answers,
                          activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
        var request = Bench.request(cards.filter { $0.id != cards[2].id }, place: place)  // card 3 was deleted
        request.inSetOrder = false
        request.difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, hard.contains($0.id) ? 0.9 : 0.2) })
        bench.engine.start(request)
        // Cards 1 and 2 were hard, and card 5 (easy) is still left.
        #expect(!hard.contains(bench.state.card!.id), "a third hard card in a row plays")
    }

    // F4 (module 9): practice and flipping back
    @Test func practiceAtMostTwiceAlsoAfterFlippingBack() {
        let cards = tf(16)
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

    // Q1: a pause over midnight
    @Test func aSittingResumedTheNextDay() throws {
        let folder = try TestFolder(), set = testSet("Biology", cards: 4), clock = FakeClock(), log = OutputLog()
        let store = Store(folder: folder.url, starterSets: [set]), utc = calendar()
        var date = Date(timeIntervalSince1970: 1_798_056_000)  // 2026-12-23 20:00 UTC
        let keeper = SessionKeeper(store: store, date: { date }, calendar: { utc })
        let engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(), keeper: keeper)
        engine.start(try #require(keeper.newRound(of: set.id)))
        engine.tapAnswer(0); clock.advance(1.1); engine.pause(.leftApp)
        date = date.addingTimeInterval(86_400)
        engine.resume()
        for _ in 0..<3 { clock.advance(5); engine.tapAnswer(0); clock.advance(1.1) }
        let days = StudyDays(sessions: store.sessions)
        print("Q1 days:", store.sessions.map(\.day), "streak on 24th:", days.streak(today: LocalDay(name: "2026-12-24")!),
              "minutes 24th secs:", days.seconds(on: LocalDay(name: "2026-12-24")!), "on 25th streak:", days.streak(today: LocalDay(name: "2026-12-25")!))
    }

    // Rules with no test: answer time starts where a movement could first count
    @Test func answerTimeStartsWhenAMovementCouldCount() {
        let bench = Bench()
        bench.start(.trueFalse, .thisOrThat, .trueFalse)
        bench.clock.advance(3); bench.voice.finish(); bench.clock.advance(1)  // Answer now
        bench.clock.advance(2); bench.head(.nod); bench.clock.advance(1.1)
        bench.clock.advance(3); bench.voice.finish()                          // the sides start
        bench.clock.advance(1.5); bench.head(.leanRight)
        #expect(bench.last.answers.map(\.seconds) == [2, 1.5])
    }

    // Rule with no test: the Biology example of 4.3
    @Test func startsAtQuestionSixAndScoresTen() {
        let cards = tf(15)
        let place = Place(set: UUID(), kind: .wholeSet, queue: cards.map(turn), position: 5, answers: [],
                          activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
        let bench = Bench(picker: CardPicker())
        bench.engine.start(Bench.request(cards, place: place))
        #expect(bench.state.number == 6 && bench.state.total == 15)
        for _ in 0..<10 { bench.engine.tapAnswer(0); bench.clock.advance(3) }
        #expect(bench.state.phase == .finished && bench.state.score?.total == 10)
    }

    // Rule with no test: the movement that ends a turn (Previous used up) is "Ignored", and the 8 s go on
    @Test func anIgnoredTurnDoesNotRestartTheEightSeconds() {
        let bench = Bench()
        bench.start(.trueFalse, .trueFalse)
        bench.play(to: .window)
        bench.clock.advance(7)
        bench.head(.turnLeft)
        #expect(bench.after { bench.clock.advance(1) } == "say Q1 > question")
    }

    // Card order through the real round, with Previous question, hard cards and random answers
    @Test func practiceGapsAndHardCardsWithPreviousQuestion() {
        var practised = 0, corrections = 0, gapBad: [String] = [], hardBad: [String] = [], twiceBad: [UInt64] = []
        for seed in UInt64(1)...6000 {
            var random = RepeatingRandom(state: seed &* 104_729)
            let cards = tf(Int.random(in: 2...24, using: &random))
            let hardShare = Int.random(in: 0...4, using: &random)
            let difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, Int.random(in: 0...3, using: &random) < hardShare ? 0.9 : 0.2) })
            var picker: any CardPicking = CardPicker(random: RepeatingRandom(state: seed))
            var round = SessionRound(set: nil, kind: .wholeSet, cards: cards, difficulty: difficulty,
                                     queue: picker.queue(for: cards, inSetOrder: false, difficulty: difficulty, optionCount: 3))
            var steps = 0
            while !round.isOver, steps < 300 {
                steps += 1
                if Int.random(in: 0...3, using: &random) == 0, round.canGoBack { round.goBack(); corrections += 1; continue }
                _ = round.answer([Logic.Result.right, .wrong, .wrong, .skipped].randomElement(using: &random)!, seconds: 1, mode: .manual, picker: &picker)
            }
            // The turns as they stand in the end are the turns as they were played.
            let played = Array(round.queue[..<round.position])
            var last: [UUID: Int] = [:], turns: [UUID: Int] = [:]
            for (index, t) in played.enumerated() {
                if t.isPractice {
                    practised += 1
                    turns[t.card, default: 0] += 1
                    let gap = index - last[t.card]! - 1
                    if !(3...5).contains(gap) { gapBad.append("seed \(seed) gap \(gap)") }
                }
                last[t.card] = index
            }
            if turns.values.contains(where: { $0 > 2 }) { twiceBad.append(seed) }
            func isHard(_ t: QueuedCard) -> Bool { difficulty[t.card]! > 0.6 }
            for i in played.indices.dropFirst(2) where !played[i].isPractice && played[(i - 2)...i].allSatisfy(isHard) {
                if played[i...].contains(where: { !$0.isPractice && !isHard($0) }) { hardBad.append("seed \(seed)") }
            }
        }
        print("fuzz practice turns", practised, "corrections", corrections, "bad gaps", gapBad.count, gapBad.prefix(5),
              "over twice", twiceBad.count, "new hard third", hardBad.count, hardBad.prefix(5))
    }
}
```
