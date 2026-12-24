# 18 Right answers that build up to a finale (module 4)

**Vince, 2026-12-24:** the Right sounds are too generic and boring. They should build up like the ace sound in Valorant, to a final tune at 5 right answers in a row.

## Part 1: three versions to listen to, no app change
Files only in `work/sound-options/`.
- Five sounds per version, Right 1 to Right 5. Together they are one piece of music: each adds a layer and tension to the one before, and 5 is the payoff, a short finished tune that feels earned. Someone with closed eyes must hear which step they are on.
- **Our own tune.** The feeling of an ace, never its melody, rhythm or samples. No samples at all: every sound is made in code, so the entry owns it.
- Three clearly different characters:
  - **A, Punch:** drum hits and a bright synth, closest to a game.
  - **B, Rise:** the warm Felt notes, growing into full chords with a deep hit under the end.
  - **C, Anthem:** wide, big and cinematic, like brass and choir.
- Real sound design, not beeps: attack noise, several slightly detuned voices, filter movement, a sub hit, some room at the end, stereo width that still works in mono.
- 1 to 4 last at most 0.9 s, because the next question comes 1.1 s after an answer. 5 lasts at most 2.5 s. The main hit comes within 0.05 s, so an answer feels instant.
- D major, like the rest of the family (Answer now, Set finished). Even the first one must sound clearly like "right".
- 44,100 samples a second, 16 bit. Peak at most 0.9 of full scale, no clicks at the start or end. 1 no louder than today's right.wav by much, 5 clearly bigger but never startling in AirPods.
- One script that makes everything again, `make-sounds` in Python or JavaScript, with a fixed dice, so the same files come out each time.
- `listen.html`, opened from disk: for each version a button for the whole run 1 to 5 with a pause like a real session, one for each step, and today's sounds to compare. Works without internet.

## Part 2, after Vince picks: into the app
`FeltSound`, `SoundPlayer`, `HapticRecipe` and their tests, `ui-kit/sounds`, ui-spec 6 and the vibration that grows with the sound. After 5 the build-up starts again at 1, so every five in a row get a finale [P]. A wrong or skipped answer starts again at 1. In module 5, the next question waits until the finale has ended [P].

**Vince picked B, Rise (2026-12-24).** So for part 2:
- Ship `b-1.wav` to `b-5.wav` byte for byte as `right-1.wav` to `right-5.wav`, in `Resources/` and `ui-kit/sounds/felt/`. They replace `right.wav`. The script goes to `ui-kit/sounds/make-right-sounds.py`, making only version B, with the same bytes as a check.
- The note made in code is no longer needed: remove `FeltSound` and its tests. The recipe stays in ui-spec 6 for the later game cues.
- These files are stereo, the others are mono: the player must play both, one after the other, without a restart, a click or a wrong speed.
- `Sound.right(inARow:)` stays. 1 to 5 play their step, 6 is step 1 again, 10 is the finale. The rule is pure code with a test. Vibration follows the same step.
- Vibration: 1 to 4 grow a little each time. 5 follows the finale in the file: a roll, the deep hit at 0.73 s, a soft landing. Measure the times in the file, do not guess.
- The page: rows Right 1 to 5, and one row that plays the run 1 to 6 with a pause of 3 s, with and without vibration.
- Give the length of a sound to whoever asks, so module 5 can wait for the finale.
- Specs: ui-spec 6 (table, the "in a row" bullet, the sentence on what is made in code), engineering-spec 3.4 and 4.1 where they name the climbing note or 1.1 s: after the finale, the next question comes when it has ended [P]. Change only those sentences.
