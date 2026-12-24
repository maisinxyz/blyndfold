# 15 Voice, sounds and vibration (module 4)

**Goal:** `Speaker`, `SoundPlayer` and `Haptics` (engineering-spec 4.1, 4.2, 6), and a plain page with a button for each, so Vince can hear and feel them. Vince asked to start before module 3 is passed (2026-12-23). This module needs nothing from module 3.

**Read:** engineering-spec 3.4 (4 to 6), 3.5, the Voice, Voice speed and Vibration rows of the settings table, 4.1, 4.2. ui-spec 4.6 step 5, 4.17 (Voice, Sounds), 6. `ui-kit/sounds/sound-recipes.js` as the reference for the recipe.

**May touch:** `Output/` (new files), `Logic/` (pure parts), `Resources/` (the sound files), `Screens/SoundCheckView.swift` (new), `Screens/ContentView.swift` (one button only), `LogicTests/`. Nothing else. `Package.swift` stays as it is: if something needs a change there, stop and say so.

## Build
1. **SoundPlayer**, on `AVAudioEngine`. Plays the seven core Felt files: answer-now, got-it, right, wrong, pause, play-again, set-finished. Copy them byte for byte from `ui-kit/sounds/felt`, found through `AppFiles`. Not the bus and wake-up sounds, not Glass or Drop: those are later.
   - Right answers in a row: the first plays the file. After that the note is made in code from the Felt recipe in ui-spec 6: second note E6, F♯6, A6, B6, then stays at B6, first note 0.75 times its pitch. The player is told the number in a row. It does not count.
   - Making the notes is pure code in `Logic/`, with tests. Make them before they are needed, so a right answer never waits.
2. **Speaker**, on `AVSpeechSynthesizer`. Voices on the device only. Default: the best installed English one (premium, then enhanced, then default), never a novelty or personal voice. Choosing the voice is pure code in `Logic/`, with tests. Speed slow, normal, fast. Says when it has finished, and whether it was stopped. Can speak in the left ear, the right ear or both, for This or that. No voice at all: no crash, and it still reports that it finished.
3. **Haptics**, on Core Haptics. Right: a light pop like confetti, building up a little with answers in a row, up to the same limit as the sound. Wrong: a soft buzz, not too strong. An on or off switch. Does nothing on iPad and where there is no haptic hardware.
4. **All three:** a small protocol each, so a fake can stand in for them in module 5. One `stop()` that stops at once. None of them decides when to play. They recover after a call, Siri, headphones going in or out, and a return to the app. Audio plays with the silent switch on, and pauses other apps' audio (D-90).
5. **The page:** a button "Sounds and voice" under the card type switch opens a sheet with Done. Plain rows, dark like the rest: each sound by the names in ui-spec 4.17; Right 1 to 6 in a row; the voice reading "What is the powerhouse of the cell?", in the left ear and the right ear, at each speed; the name of the voice in use; Right and Wrong vibration alone, and together with their sound; Stop. A stand-in until module 5: mark it with a `shortcut:` comment. The head, the words and the switch must not move.

## Decide and list as [P]
Speech rates, haptic strengths, and anything else the specs leave open. Every number in one settings struct per part.

## Done when
Tests pass, no new compiler warnings, builds for the Simulator and for a real iPhone (generic destination, no signing). Labels on every control, large text works. List what you are unsure about. Look up the current Apple documentation or SDK headers for iOS 26 instead of guessing, above all for speaking in one ear and for audio interruptions.
