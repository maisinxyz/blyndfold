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
