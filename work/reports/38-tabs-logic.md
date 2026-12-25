# Task 38: the logic behind the five tabs (module 9)

December 24, 2026. Branch `tabs-logic`, from `brains-5-and-7`. Nothing went to `main`.

## In short
- **Built:** what Study, Stats, One session, See answers, the break timer and Settings must know and say. No screens, so there is nothing to try on the iPhone yet.
- **Tests:** all 533 tests pass on Linux, no warnings (Swift 6.1.3). Before this task there were 409.
- **Checked:** one full check, one review, then fixes and a retest, by agents who did not write the code. The first retest found one mistake in a fix. It was fixed too, and the second retest passed.
- **Not run:** Xcode, the app build, Simulator, iPhone, notifications, sound. `LoudnessTests` ran with a stand-in for Apple's Accelerate, so they do not count as run.

## What is built
| Part | Files | What it does |
| --- | --- | --- |
| Study | `Logic/StudyTab`, `SetProgress`, `CardWords`, `CardStack`, `RoundOfRequest`, `Store/SessionKeeper+Study`, `Store+CurrentSet` | Which set shows, arrows, tiles, look, "Card 7 of 15", "5 of 24 done", the words on a card, and swiping that saves |
| Stats | `Logic/StatsPage`, `StatsWords`, `SetLookup` | Everything on Stats, all sessions, "Study the 26 I missed" |
| One session, See answers | `Logic/SessionFacts`, `Store/SessionKeeper+Peeling` | Filters, tags, buttons, peeling. See answers shows the whole round, also when it took two days |
| Break | `Logic/BreakTimer`, `BreakWords`, `Store/Store+Break` | The timer, its words, what is saved, and when the notification must come |
| Settings | `Logic/SettingsWords`, `SettingsRow`, `AnswerModes` | The words, and which answer mode is used |

**Existing files, small edits:** `AppSettings` (one new field, `breakTotal`; old files open), `VoiceChoice`, `Stats`, `SessionState`, `SessionWords`, `SessionPorts` (a comment), `SessionEngineQuestion`, `SessionEngineStartAndEnd`, `SessionKeeper` and its two parts.

**The points of the cloud check**
- *Done:* the sort in `Stats`, an open whole-set round is not replaced, hard cards are spread with only the missed, the exit card.
- *Solved another way:* flipping back after the last new card. Going back was built, then taken out: it asked answered questions again, and one round could count for the streak on two days. After the last card a new round begins, and the next swipe is saved.

**In plain words**
- *Swiping and answering are one round.* Swipe three cards, press Continue, and the questions go on at card 4.
- *The break saves when it ends*, not a countdown. A second clock that nobody can set notices when the phone's clock is changed.

## Open mistakes
1. After merging `sets-logic`: editing a set so that its last open card goes shows "0 of 3 done" again. The review has the tried fix (point 2, `ProgressCleaning`). It belongs there, not here.
2. Saving gets slower after months of study (known from task 26). Each swipe now also saves. Measure it on the iPhone 13.

## Questions for Vince
1. **Top sets and skipped cards.** Built: "9 questions, 6 right, 1 wrong", and the 2 skipped ones show nowhere. Should skipped count as wrong there?
2. **Study again after only the missed**, while the whole set is still half done. Built: it goes on where you were. The ui-spec says it starts the whole set again. No button leads there today.
3. **Two numbers.** With an open round of only the missed, Study says "Card 1 of 2" and the card stack "Card 3 of 5". One swipe makes them agree. Good enough?
4. **New cards in a finished set.** Built: the row says all are done, also the new ones. Should it say "4 of 7 done"?
5. **Swiping one card** opens the round, so Start no longer asks "only the missed?". Turning a card over does not. Good?
6. **No way back in the card stack.** Right?
7. **Peeling.** Picture 78 still says "Right" and "Looked at 1" after peeling. Built: it becomes "Right, looked at" and 2 when the page is made again. At once, or only at the next visit?
8. **Break ends during a question.** No spec says what happens. Built: nothing, the timer only says it is over.
9. **Answer with** has no way back to "best available" once one is chosen. Add "Automatic"?
10. **Credits.** The engineering spec puts them in About, the ui-spec and picture 84 do not. Built: the ui-spec.
11. May `breakTotal` go into engineering-spec 4.3?

## [P], the small choices
- **Study:** the order of the sets stays as it was when Study opened, or the arrows would go back and forth between two sets. The tiles are the next three after the current one. "New" means no open round and nothing studied. Cards that cannot be asked are in no number, so sets of only flashcards say "New, 0 cards" until module 6. Only "A", "An" and "The" get a small letter in "a bacterium or a virus". Only turning cards saves the time and no round.
- **Stats:** three last sessions. Newest means played last. Minutes are rounded down, so there is "0 min". Older sessions say "Tue, Dec 22, 8:12 AM". A session without answers says "Flipped" or "Practice". Deleted sets are not in Top sets.
- **One session:** a deleted card says "This card was deleted" and is in no button. One card: "Study this one again", on Stats "Study the one I missed". This or that is in alphabetical order, so the question never gives the answer away.
- **Break:** + 2:30 also works while paused. End break goes back to 10 minutes. If it ended while you were away: no sound, straight to Study. The clocks may differ by 1 second. Without a set: "Back to Study".
- **Settings:** best available is AirPods, else manual, never the camera by itself. A chosen mode that is not there keeps its check mark.

## What the Mac must do
1. **Merge `sets-logic` too**: the order of sets (`SetList`) and folders come from there. Tried in a copy with the final code: only `work/ai-log.md` conflicts, and all 757 tests pass on Linux. Then do the first open mistake, and let `FolderStats` use `SetLookup`.
2. **Study:** `StudyTab(sets: SetList(...).sets, current: store.appState.currentSet, ...)` each time it opens. After an arrow, a tile or a row on Sets: `store.choose(id)`. Words: `keeper.progress(of:)`. The button stays `continueRound ?? newRound`.
3. **Card stack:** `CardStack(keeper.flipRound(of:), ...)`. Call `left()` **before** the questions start, a reset, an edit, or when Study or the app is left. Then make a new one.
4. **Stats and One session:** make `StatsPage` and `SessionFacts` again when data or the day changes. Buttons: `keeper.pickedRound(of: button.cards)`. Peeling: `keeper.peel(row)`.
5. **See answers:** read `engine.finishedRound` before `exit()`, and add the button to Set finished.
6. **Break:** `store.openBreak` at the start, `tick` every second and when the app comes back, `store.keep(timer)` after each call. Use ContinuousClock, not systemUptime. Plan the notification from `notificationTime(at:)`. Play Set finished at `.over`, go to Study at `.finished`, then `end()`.
7. **Settings:** give the rows and modes that are built. Pass no Apple voices until `Speaker` follows the choice. A change must also reach the engine (`SessionModel` reads it once).
8. Remove the plain page Numbers and `Logic/Numbers`. Build without warnings, run the tests, then the pictures.

**For `work/ai-log.md`:** 2026-12-24, task 38, cloud (coders and reviewer on Opus, checker on Sonnet, one at a time): the logic of module 9 without screens. Not built on the Mac.
