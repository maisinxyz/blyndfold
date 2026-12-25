# Modules 5 and 7, a study session and saving: report for Vince

2026-12-24, branch `last-fixes-5-7`. **Not ready for your test yet:** the last fixes (task 36) were written on Linux and are not built in Xcode. First the Mac must build the app and finish the open checks in `work/handoff.md`. Then you test with `work/vince-checks.md`.

## What they do
**Module 5, a study session.** You pick a set. The app reads each question and its answers, plays "Answer now", and you answer by dragging the head or tapping. Right and wrong each have a sound and a vibration, and then the next question comes by itself. You can skip, pause, go back to the start page and go on later.

**Module 7, saving and numbers.** Every answer is saved at once. Close the app in the middle and the set says "Continue" with the right question. Missed cards come back as practice, and the next time you can study only those. The page Numbers shows minutes, streak, calendar and top sets.

**The voice.** Zoey reads. Apple's voice reads while Zoey loads and when she fails.

The pages are plain on purpose. Module 8 and 9 build the real screens.

## Good to know when you test
**Skipping counts slower than you tap, and that is right.** A skipped card counts as missed, so it comes back as practice after 3 to 5 other cards. Skipping that practice card does not count again, and "Question 7 of 15" does not move. So 15 fast taps on Skip in Chemistry usually end with 9 skipped, at question 9 or 10, sometimes with 8 or 10. No tap is lost. Skipping a whole set takes 26 to 29 taps.

## The tricky parts of the code
**1. One thing at a time** (`Logic/SessionEngine.swift`, `act`). A tap, a movement, the voice and the clock can all speak up at the same moment. Everything joins one line, and each step ends before the next begins.

**2. An old voice can never push a new question** (`SessionEngine.say`). Each text gets a number. When the voice says "I am done", the engine checks the number. If a newer text has begun, it does nothing.

**3. Nothing gets lost** (`Store/SessionKeeper.swift`, `Store/JSONFile.swift`). The answer is saved before its sound plays, and the saved place already points at the next card. The app writes a new file next to the old one and then swaps them. After a crash you have the old file or the new one, never half of one.

**4. Round and sitting** (`Logic/SessionEngineRound.swift`). A round is all the cards. A sitting is one time you sit down. A round can take several sittings, and each sitting is its own line in the numbers.

**5. The order of the cards** (`Logic/CardPicker.swift`). The first time, the order of the set. After that shuffled, with hard cards spread out. A missed card is put back 3 to 5 cards later. If fewer than 3 are left it does not come back, because the round ends after the last new card.

**6. The streak** (`Logic/StudyDays.swift`). A day counts only when a set was finished on that day, whatever the score. A round that runs past midnight counts for the day it ends on.

**7. Zoey makes her sound while she speaks** (`Output/PhononVoice.swift`). She works faster than she speaks, so some sound is always waiting. The app counts when the waiting sound will be over. If nothing new came 4 seconds after that, she is stuck and Apple's voice reads the text. So sound that plays is never cut off, and Zoey can never leave the session waiting for ever. There are two timers: one gives up on a stuck voice, the other lets the player rest after 30 seconds without a text, to save battery. Short answers are made completely first, because only then can they be made equally loud.

**8. Two voices, one report** (`Output/SessionVoice.swift`). This file decides who reads. Zoey first. If she cannot, Apple's voice reads the same text from the start. The session hears "done" only once, whoever read. New: connecting other headphones stops the sound, but Zoey is fine, so she reads that text again once. If it happens twice in one text, Apple's voice takes over, so it can never start over and over.

**9. The first load** (`Output/PhononModel.swift`). The first time, the phone prepares the voice for itself and keeps the result. If you close the app in the middle of that, half of it can stay behind and Zoey would never load again. Now the app throws that copy away and makes a new one, once. Your sets are in another folder and are not touched.

## Every [P] and default that was built
Easy to change. Tell me what feels wrong.

**Times and numbers**
| What | Value |
| --- | --- |
| Pause before "Answer now" at true or false | 1 s |
| Silence before the question is repeated once, and then before it pauses | 8 s each |
| From an answer to the next question | 1.1 s, but the sound of five in a row plays to its end, also before Set finished |
| Difficulty of a card, 0 to 1 | starts at 0.5. Right −0.15, wrong +0.25, skipped +0.1 |
| A card is hard above | 0.6. Never more than two in a row while an easier one is left |
| Practice comes back after | 3 to 5 other cards, at most twice |
| Zoey's speed, slow, normal, fast | 0.85, 1, 1.2 |
| Zoey gives up | 4 s after the sound that still waits has ended. Then Apple's voice reads |
| Voice and sounds rest | after 30 s of nothing |
| Short texts made equally loud | up to 30 letters |

**The session**
- Zoey is the default (your choice). She loads when the app opens, and an unknown voice name gives Zoey.
- The change between Apple's voice and Zoey comes only between two texts, except when Zoey fails: then Apple reads that text from the start.
- NEW: when other headphones are connected while Zoey reads, she reads that text again once, before Apple's voice does.
- NEW: when loading the voice fails, the app throws away its prepared copy and tries once more.
- Without headphones the voice says "Left:" and "Right:".
- Turning left before the first answer has been read starts it, like turning right.
- At the first and last answer the same answer is read again.
- "Answer now" plays again each time the time to answer opens again.
- A drag down while a multiple choice question is still being read does nothing.
- True or false: held left, then right without lifting, is a No.
- An unclear movement asks "True?" first. Only head tracking needs that, so not in manual mode.
- Got it plays for next, previous, repeat and an unclear movement.
- Skip stops any sound that plays.
- After a pause the question is read again from the start. After an answer it goes on with the next one.
- A permission box of iOS is no pause.
- If iOS cuts the voice and nobody says why, it pauses.
- No Play again sound when only Set finished follows.
- The screen may turn off on the pause page.

**The score and the rounds**
- The first try counts. Missed means wrong or skipped. 12 of 15 is 80%.
- Practice changes no score, no bar and no question number. Right in a row does count practice.
- A card leaves the missed list when its first try is right in a later round.
- Continue opens the place saved last. A set has one place for the whole set and one for the missed cards.
- Study again after a round of missed cards is the whole set.
- The difficulty of a card changes once per round.

**The numbers**
- Minutes are rounded down, and pauses do not count.
- "Days studied" is a day with any study time. The streak needs a finished set (your choice).
- The streak follows the calendar, also when you travel over the date line.
- All four periods stand under each other, with the minutes under each day. The day letters turn with the first day of the week. Month and day names are always in English.
- Reset stats asks first with a normal iPhone alert, and says that your places go too.
- A sitting is saved once something was answered.
- A file that cannot be read is renamed and the app starts fresh. The words you see then are ours: no spec has them.

**Waits for a later module**
- Keys and the shake hint (8), flipping cards and Settings (9), camera and AirPods movements (13, 14), one AirPod out and pocket mode (15). Some rules for them are written and tested already, listed in `brains-report.md`.
- The page "Voice test" goes after your Swift Playground test.

## Not proven yet
Listed step by step in `36-last-fixes.md`. The full list of small choices from the first build is in `brains-report.md`; what it says about Previous question is gone.
