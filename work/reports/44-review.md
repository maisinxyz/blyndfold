# Task 44, review: single words

Commit 9d05c1f, read on Linux. "Proven" = run in a copy (Swift 6.1.3, fake model and player). "Read" = only read. Nothing was tried in Xcode, on an iPhone or with real Zoey sound, so how often the sounds below happen is not known. Paths are in `My App.swiftpm/`.

**No must fix. A session with `.today` is as before.** Fix 1 to 3 before Vince listens (small). Fix 4 before D or E may be chosen for a session.

## Should fix before Vince listens
1. **The cut can play a breath instead of the word, or "is Iron", without saying so.** `Output/PhononVoice.swift:37-38`, `Output/WordCut.swift:43`. *Proven on made-up sound:*
   - "The answer is Fat" with no clear pause before "Fat", 0.25 s quiet, then 0.12 s of soft breath: only the breath is played. The same when the first pause is good but lead-in and word are quick (together under 0.9 s), because the last pause wins.
   - "The answer" (0.42 s), pause, "is", 0.15 s, "Iron": "is Iron" is played.

   Two numbers make both safer: `leadInLasts` from 0.5 instead of 0.35, `shortestWord` 0.2 instead of 0.1. In doubt it then falls back, and the page says so. A longer breath still passes. For that, also ask that the part after the pause is not much quieter than the lead-in (`Loudness.level` has it).
2. **The page says "Stopped" while it plays.** `Screens/VoiceTestView.swift:253`. Tap Iron A, then Iron B before A ends, which is how Vince will compare. The late report of A has the same words as B. The line with the word and the way stays right. Give each tap a number (same cause as point 1 of the task 42 review). *Read.*
3. **"No safe cut" does not say why.** `VoiceTestView.swift:299`. All four cut numbers are guesses. If D falls back often, nobody knows which one to change. Show how long the lead-in and the quiet parts were. *Read.*

## Fix before D or E is used in a session
4. **A text with a mark inside can lose its first word.** `Output/WordInSentence.swift:82`, `Output/ShortWay.swift:25`. Without headphones, This or that says "Left: Iron" (`Logic/SessionEngineQuestion.swift:71`). If the pause before "Left" is under 0.2 s and the one after it is longer, exactly one pause counts and only "Iron" is played: the user no longer hears the side. The same for "Paris, France" and "Mt. Everest". *The first two proven on made-up sound, the third read.* Fix: with a mark between the words, say it alone, at the temperature of the way. No answer on the page has such a mark, only a typed one can.
5. **Short questions go into the sentence too.** "The answer is: Which is acidic?" and "The answer is: Spiders are insects." are three words and from the starter sets. The task asks for it (every text of one to three words). Ask Vince if it must be answers only. *Read.*

## Note
6. **The calm copy stays in memory** after the page closes, until the app restarts. Fine for a test page. Let Vince look at "Memory in use" before and after. `Output/PhononModel.swift:109`. *Read.*
7. **"Slowest so far" mixes all ways** (`VoiceTestView.swift:75`), and D and E are slower by nature. Use the line under One word to compare. *Read.*
8. **A very soft first sound that is longer than the pause before it** loses its start: 0.13 s of soft f after 0.09 s of quiet lost 0.02 s. Too little to act on. *Proven.*
9. **Missing tests:** a mark between the words, a breath after the word, "The answer | is Iron" with a short second pause, a prepared word that has no safe cut, and random orders of all calls. The order of temperature and speaking in `PhononModel` has no test in the repo, because the tests cannot import Phonon.
10. **Hard to explain in one minute:** the loop in `WordCut.swift:36-41`. Use a drawing with lead-in, quiet and word. `calmMaking` (`PhononModel.swift:208-216`) needs two sentences: a line of people, each waits for the one before.
11. **Code nobody needs, numbers outside the settings:** only `wayWidth = 52` on the test page, which goes with it.

## Looked for and not found
- **(a)** 300 random runs of 60 steps on the new voice with `.today` and on the voice of `shorter-waits`: the same requests, reports and sound every time. *Proven.*
- **(b)** Only the calm copy ever gets a temperature. Four texts at once, and texts dropped while waiting or while made: temperature and speaking always came as a pair. After a failed voice change the calm copy is gone and B, C and E are off. *Proven with a stand-in for Phonon. That the real core keeps the temperature per copy is read from its Swift side only.*
- **(c)** 150 random runs for each of B to E, 60 more for D (speak, prepare, stop, speed, voice, way, failure, lost headphones, time): each text reported once and never inside `speak()` or `stop()`, no sound after a stop, never two makings at once, none left open. *Proven.* The 4 s limit covers sentence and fallback together. *Read.*
- **(e)** `PhononModel` and the page compile without warnings in Swift 5 and 6 mode against stand-ins, not against real SwiftUI. Nothing plays by itself. B, C and E are off without the calm copy, every other button uses the setting. Labels are there, and five buttons fit on an iPhone 13 and wrap at large text. *Read, except the compiling.*
- All 472 tests pass, no warnings.
