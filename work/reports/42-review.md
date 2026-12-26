# Task 42, review: shorter waits

Commit 312da32, read on Linux. "Proven" = a test in a copy (Swift 6.1.3, fake model and player). Nothing was tried in Xcode, on an iPhone or with the real voice. Paths are in `My App.swiftpm/`.

**No must fix in the session code.** The one thing to fix before Vince measures is on the test page.

## Must fix
None.

## Should fix
1. **The new button breaks when tapped twice.** `Screens/VoiceTestView.swift:186`. Tap "Read it as in a session", tap it again while the question is read. The late "stopped" report of the first run has the same words as the second run, so the page says "Stopped" while it reads, and the row ends after the question: no option is read, no wait is shown. Cause: runs are told apart by text. Give each run a number. *Proven with a copy of the page's two functions without SwiftUI: "Q", "L" and "R" asked, only "Q" read.*
2. **"From tap to first sound" shows something else after that button.** `Output/PhononVoice.swift:177`, `VoiceTestView.swift:53`. Tap the button and look at Numbers: every option overwrites the number, and for an option it runs from `speak()` and includes the pause that was asked for. "Slowest so far" can be spoiled too. Report it only when `reading.gap` is nil. *Read. The pause sitting before that marker is proven.*
3. **The page cannot show that `quietBelow` is wrong.** `Output/PhononVoice.swift:16, 178`. The wait it shows uses the same 0.002 as the cutting. If the model's quiet is louder than 0.002, nothing is cut, the ear hears a longer wait, and the page still shows about 0.5. The number is a guess and no Zoey sound is in the repo. Measure the quiet and a soft s, f and h of real Zoey sound on the Mac, or have Vince judge by ear and not by the number. *Read.*

## Note
4. **The pause is lost in three cases.** The next text then starts as soon as it is made. *All proven: 240 samples of quiet instead of 11,760.*
   - Other headphones during the question: it is read again, but the hint is gone (`Output/SessionVoice.swift:38`), so the option is also made late.
   - Apple read the question and Phonon reads the option (Phonon failed, or finished loading).
   - Speed changed (`PhononVoice.swift:78`). As designed, but not needed: speed is only applied while playing. Without that `didSet` the text and its pause could stay. No screen changes speed during a session yet.

   A changed voice is right: made again, pause kept.
5. **Answer now comes a little earlier.** `Logic/SessionEngineQuestion.swift:40, 57`. The quiet after a text is cut to 0.05 s, so the sound follows an option almost at once, and the 1 s after a statement now counts from nearly the last word. The rules did not change. Vince should listen for it. *Read.*
6. **The real wait is longer than 0.5 and 0.3.** The pause starts when the player says the last text was heard, and the way to the ear comes on top. The task accepts this. Tell Vince, most of all for Bluetooth. *Read.*
7. **Missing tests:** the three cases of 4 through `SessionVoice` (only speed is tested, in `PhononVoice`), and random orders of speak, prepare, stop and losses.
8. **Hard to explain in one minute:** `pause(before:)` with `speechEnded` and `quietBefore` (`PhononVoice.swift:162, 185`). Use a small time line in the walkthrough.
9. **The spec does not have 0.5 and 0.3 yet** (engineering-spec 3.4, Timing). Add them after Vince's yes.

## Looked for and not found
- 1,500 random runs of 40 steps on `PhononVoice` (speak, prepare, stop, speed, voice, lost headphones, late pieces, time): every text reported exactly once, never inside `speak()`, every stream was let go, nothing played after the last stop. *Proven.*
- `QuietEdges` against a simple version on 2,000 random sounds in random pieces: the same every time, so long texts and pauses inside are safe. Soft sounds: see 3. *Proven.*
- A prepared text heard too soon, or two voices at once: none. A text that is not wanted is let go before the new one is asked for. *Read.*
- States, movement windows and the start of answer time: unchanged. Every way to `readOption` except the one after the question calls `hush()`. *Read.*
- Numbers outside a settings struct: none. Test page: no compile error seen, but only Xcode can tell.
