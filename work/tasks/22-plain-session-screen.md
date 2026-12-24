# 22 A plain screen to play a whole set (modules 5 and 7)

**Goal:** Vince can do a whole starter set on his iPhone by dragging the head only, close the app in the middle, and go on where he was.
**Specs:** engineering-spec 3.2 (the finger), 3.4, 3.5, 4.2, 4.4, the rows of modules 5 and 7 in 6. `work/reports/brains-report.md`, "What the Mac must do to connect it", steps 2 to 11. That list is right except where task 20 changed it.
**It stays plain.** The drawn screens come in module 8. System text and buttons on the dark background, no copies of the pictures, no new colours.

**Build**
1. `ManualSource.setUp(for:question:)` takes the engine's question id. Update its callers and tests.
2. One small `@Observable` object makes `Store`, `SessionKeeper`, `Speaker`, `SoundPlayer`, `Haptics` and `SessionEngine` once and copies `state`. Screens only read `state` and call the engine. A failed load of the starter sets shows the same words as `CardListView` and is never saved as "no sets".
3. **Start:** the five starter sets as buttons, with "Continue, question 7 of 15" where a place is saved. Flashcards are left out of a round until module 6: say so in one line. "Sounds and voice" stays here, because module 4 is not passed yet. The card type switch and "Read the questions" go, as their comments say.
4. **Session:** the question number, the progress, the question, the answers as buttons (also tappable while the voice speaks), the head with its movement label, Skip, Pause and Back. Hints for the movements that count now, in plain words. The answer being read is marked, and not by colour alone. Right and wrong are shown in words too. Never show the right answer after a miss (D-41).
5. **The other states:** the whole set or only the missed ones, "Did you mean ...?", paused with Keep going, the exit card, and Set finished with the score, Study missed or Study again, and Done.
6. **Pauses (3.5):** the scene is not active, headphones gone, a call or Siri. `AudioSession` is the place for the last two: today it only says that sound was lost, not why. `engine.hasHeadphones` at the start and at every change.
7. `store.problems` are shown to the user. `mode`, `strictness`, `voiceSpeed` and vibration come from `store.settings`.
8. The screen stays on during a session, as 3.6 says, and not on the start screen or when paused.
9. VoiceOver labels, Reduce Motion as today, and the largest text size: everything can still be reached, by scrolling if needed. The head must stay large enough to drag.

**Tests:** logic that is not SwiftUI goes in `Logic/` with tests (words, which button does what). `work/ui-tests` uses the card type switch: change it as little as possible so it still proves the same drags, and make sure it compiles.
**Files:** `Screens/`, `App/`, `Inputs/ManualSource`, `Output/AudioSession`, `LogicTests`, `work/ui-tests`. A small file per job. No package, no network.
**Not now:** the numbers of Stats, streak and calendar, flashcards, settings, flipping.
**Done means:** `swift test` passes, the app builds for the iPhone and the Simulator with no compiler warnings, and you list what only Vince can check on the phone.
