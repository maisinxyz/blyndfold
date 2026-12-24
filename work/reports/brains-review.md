# Review of task 16: session logic and saving

Reviewed: `git diff 9ebd8a8`, on Linux with Swift 6.1.3. The full test run passed before my probe tests went in.
"Shown" means I ran it in a throwaway test, now deleted. "Read" means I saw it in the code only.
Not tested: the iOS app build, real voice, real sounds, speed of saving on a phone.

The tables of 4.4 are built right, as far as I can see. I found no silent hang, no retain cycle and no late voice report that gets through. The problems are where a round meets the saving.

## Must fix

### 1. A picked round loses its missed cards when iOS closes the app (shown)
`Store/SessionKeeper.swift:100`
- **Case:** the user studies picked cards from Stats, gets 2 wrong, and leaves the app. The round is only paused. iOS closes the app later. The 2 answers are in the past sessions, but not in the missed list or the difficulty. The next new round does not ask about them. A picked round has no place, so nothing can repair this. A card that was right also stays "missed".
- **Spec:** 4.3 "leaving ends it and keeps the answers". Section 6, module 7: "Closing the app loses nothing, and the numbers are right".
- **Plan:** it chose "count when the round ends". That works for rounds with a place, not for picked ones.
- **Fix:** for picked rounds, remember `progress.cards` as it was when the sitting started. At every save, count all answers of the round onto that copy and store the result. A corrected answer then needs no undo.

### 2. The Pause sound plays out loud when the headphones are lost (shown)
`Logic/SessionEnginePause.swift:27`
- **Case:** the app waits for an answer and the headphones go away. The engine plays the Pause sound, and the phone speaker is all that is left. If the voice was being read, it can stay silent, because the cut voice pauses first. So the same event acts in two ways. The comment on line 26 says nothing may jump to the speaker.
- A call has the same line: `SoundPlayer.play` may ask iOS for the audio back while the call comes in (read, needs a phone to confirm).
- **Spec:** 3.5, headphones lost: "The voice never jumps to the speaker by itself" [S]. "The Pause sound plays on a pause" is only [P]. Strictly, [S] names the voice and not sounds, so log this as a [P] choice.
- **Fix:** also stay silent for `.headphonesLost` and `.interruption`. The test `everyCause` (`SessionEnginePauseTests.swift`) expects the sound now and must change.

## Should fix

### 3. Flipping back and studying again changes the score and loses study time (shown)
`Logic/SessionEngineRound.swift:53`, `Store/SessionKeeper.swift:69` and `:81`
- **Case:** 3 cards wrong, then exit. On Study the user flips back to card 1, which also shows the answers, and presses Continue. The same 3 cards are now right. The round ends with 6 of 6. The old session is rewritten from 3 wrong to 3 right. The new sitting gets no record, so its 18 seconds are in no session and do not count for minutes or streak.
- A sitting with only a correction, or only practice, loses its time in the same way (correction shown, practice read).
- **Spec:** 3.4 "The first try counts. A new answer after Previous question replaces it." Flipping back is not Previous question. 3.9: study time counts all active time.
- **Fix, time:** keep a record for a sitting once anything was answered in it, also practice or a correction.
- **Fix, score:** when a card already has an answer and was not reached by Previous question, keep the old answer. The code comment calls replacing it a choice, but the plan does not, so Vince should hear of it. It must be settled before flipping is connected (module 9).

### 4. An old answer puts a card back on the missed list (shown)
`Store/SessionKeeper.swift:107`
- **Case:** card X is wrong in a whole-set round, and the user exits. Then X is right in a picked round, so it leaves the missed list. Later the user finishes the old round without seeing X again. X is missed again.
- **Spec:** 3.4 "A card leaves the missed list when its first try is right in a later round."
- **Plan:** this follows from "count when the round ends". I think that is wrong for this case.
- **Fix:** at the end of a round, take `missed` for each card from its newest answer in `history`. Use the round's own answer when there is none, such as after a reset. Set finished can keep showing the round as it was.

### 5. A new round throws away the answers of an open place (shown)
`Store/SessionKeeper.swift:105`, `Store/SessionKeeper+Rounds.swift:21`
- **Case:** 5 of 6 cards answered, all wrong. The user deletes card 6 in Edit set. Continue gives nothing, so Study starts a new round. That replaces the place, and the 5 wrong answers never reach the missed list. The engine can finish such a round, and a test proves it, but the keeper never hands it over.
- **Spec:** 3.4 "Missed means wrong or skipped, everywhere".
- **Fix:** when a new round replaces a place that has answers, count those answers first, in the same write.

### 6. Tests that prove less than they seem to
- `SessionKeeperTests` plays rounds by hand. Its `correct()` never moves the queue or position, as the engine does. Add tests with the real engine, picker and files together for: a correction after Continue, a picked round closed by iOS, flip back then Continue, and a picked round in the middle of an open round. `WholeSetTests` covers only the plain path and a correction in the same sitting.
- `FakeSounds.stop()` does nothing, so no test proves that a pause stops the sounds (3.5). Log it.

## Small

7. **A set with only broken cards gives a streak day** (shown). `Logic/SessionEngineStartAndEnd.swift:61`. A this or that card without a second answer cannot be asked. The round is saved as finished with 0 answers, and the day counts. Fix: do not start a new round with an empty queue. The app must also say something when `start` does nothing, such as for a set of only flashcards before module 6.
8. **A crash between two files can count one answer twice in Stats** (read). `Store/SessionKeeper.swift:42`. The record is saved, the place is not, so the card is asked again and a second record gets it too. The comment only says it is asked again. Very rare. Fix: correct the comment, or leave it.
9. **Saving runs before the Right sound** (read). `Logic/SessionEngineAnswer.swift:93`. Each answer writes at least two whole files and waits for the disk. `sessions.json` grows for ever. Measure on the iPhone 13 with a year of sessions before changing anything.
10. **Play again and the question start together** (read). `Logic/SessionEnginePause.swift:34`. The sound lasts about 0.65 seconds. The end of a round has a wait for this, resume does not. Listen on the phone first.
11. **Pause at "whole set or missed"** shows question number 0 (read). `Logic/SessionEnginePause.swift:18`. The pause screen would say "question 0 of 15". The screen must leave the line out when `state.card` is nil.
12. **The strictness numbers** sit in `Logic/AppSettings.swift:8`. 4.5 wants them in `DetectorSettings`. That file was off limits for this task, so move them in module 14.
13. **`goesOnWith`** (`Logic/SessionEngine.swift:35`) keeps a whole phase, but only "was it the scope question" is used. A Bool says it more plainly.
14. **`repeatQuestion()`** (`Logic/SessionEngine.swift:76`) is used only by tests. Keys send a movement and the stem has its own way. Remove it unless a screen needs it.

## Hard to explain in one minute
- `CardPicker.practiceGap` (`Logic/CardPicker.swift:86`). It also keeps other waiting practice within 5 cards. One example in the comment would help: "A waits with 5 cards before it, so B goes behind A."
- `SessionEngine.act` (`Logic/SessionEngine.swift:51`). Say it like this: one thing at a time, and the rest wait in line.
- `SessionKeeper.correctEarlier` (`Store/SessionKeeper.swift:68`). It is clear once "sitting" and "round" are explained: one round can take several sittings.

## What the plan explains, and I agree with
- Practice is sent as `.moved`, never as an answer.
- The round is saved as finished before the last feedback plays.
- Finished ids are kept next to the sessions, because `SessionRecord` in 4.3 has no field for it. Rightly a question for Vince.
- A file from a newer app is kept under another name.
- Previous question also goes back to a practice card, and is used up on both cards.

## Compiling in the app
I read for this but could not build it. Our `Result` and `Progress` hide Swift's own. The one place in the app that needs Swift's already says `Swift.Result`. `Timer` is only a private name inside `LiveClock`. The Mac build is the real check.
