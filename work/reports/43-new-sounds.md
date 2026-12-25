# Task 43: new sounds to choose from

**Vince: open `ui-kit/sounds/listen.html` in Safari on the iPhone, with AirPods, and tap Now, New A and New B.** Nothing in the app has changed. Nobody has heard these sounds yet: everything below is measured, so your ears decide.

## What was wrong with today's sounds
- The small ones are almost pure sine waves. In Answer now, Got it and Pause, 98% of the energy sits in one octave.
- Every note starts the same way, in a straight line of 4 ms, and the tone hardly changes while it rings.
- They are mono, with no room, only two faint echoes. Right 1 to 5 are stereo with a room and many layers, so the set does not sound like one family.
- Loudness is uneven: Set finished is 15 LU louder than Got it.
- Wrong has 98% of its energy between 200 and 500 Hz, which a small iPhone speaker hardly plays.
- The same limiter shapes every file, even the quiet ones.

## The two sets
Both keep the notes, times, key and meaning of today. All 11 sounds of a set come from one instrument. Each note starts softly with a little felt noise, differs slightly from the next, and sits in a short warm stereo room. No limiter.
- **A, today refined:** a soft mallet on a wooden bar. Each note starts a little bright and turns round.
- **B, a real instrument:** a soft felt piano, worked out as three strings for each note, with a quiet knock of the wood. The finale has held piano strings instead of synth sound.

## Length and loudness
The file lengths are exactly as today. "Heard" is the time until a sound is 40 dB under its peak. Loudness is the loudest 0.4 s, in LUFS.

| Sound | File s | Heard s: now | A | B | Loudness: now | A | B |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Answer now | 0.80 | 0.24 | 0.23 | 0.24 | -22.6 | -21.0 | -21.0 |
| Got it | 0.80 | 0.16 | 0.15 | 0.16 | -29.7 | -25.0 | -25.0 |
| Right 1 | 0.52 | 0.42 | 0.44 | 0.36 | -20.9 | -22.5 | -22.5 |
| Right 2 | 0.64 | 0.49 | 0.53 | 0.51 | -19.5 | -21.3 | -21.3 |
| Right 3 | 0.78 | 0.69 | 0.64 | 0.68 | -18.2 | -20.0 | -20.0 |
| Right 4 | 0.90 | 0.76 | 0.69 | 0.78 | -16.9 | -18.8 | -18.8 |
| Right 5 | 2.50 | 2.31 | 2.32 | 2.37 | -14.6 | -17.5 | -17.5 |
| Wrong | 0.80 | 0.30 | 0.32 | 0.33 | -21.0 | -23.0 | -23.0 |
| Pause | 0.84 | 0.35 | 0.34 | 0.34 | -21.7 | -21.0 | -21.0 |
| Play again | 1.08 | 0.57 | 0.54 | 0.53 | -20.5 | -21.0 | -21.0 |
| Set finished | 1.99 | 1.19 | 1.42 | 1.42 | -14.5 | -18.5 | -18.5 |

From loudest to softest: 15.2 LU today, 7.5 in A and B. The voice is about -17 to -18 by the lead's estimate, from the level in `PhononVoice.swift`, so the finale comes level with it and the rest stays under it. The finale and Set finished are softer than today, so they may feel smaller next to "Now".

## Measured by a second agent, with its own code
Three rounds, no defect left (`43-review.md`). No clicks at the start or end, no clipping (peaks at least 6 dB under full scale), no DC, notes in tune, main hit and last note of the finale on time. Right 1 to 5 get louder at every step. Both sets are clearly different from today. On the page all 36 buttons play the sound on their label, nothing plays by itself and nothing uses the network.

Listen for these, they are the weakest points measured:
- Wrong in B: the lower note is now the weaker one, 6 dB under the upper. Today it is the stronger one.
- A and B are closest in Right 2 and Right 5.
- Wrong in A loses the most on a small speaker, 7.7 LU.

## Not checked
How anything sounds, on AirPods or on the iPhone speaker. Safari on a real iPhone, the silent switch and VoiceOver on the page; it was run in a computer browser at iPhone size. A file preview on the iPhone may show the page without working buttons. The app's own tests and Xcode were not run, because no app file changed.

## Choices made without you [P]
- All new files are stereo. The small ones are mono today; the player in the app takes both.
- The loudness of each sound, with Got it the softest and Wrong softer than every Right sound. In its loudest 0.1 s only Right 1 is softer than Wrong.
- The low D1 under today's finale is left out in both sets: it made the low notes ripple.
- Wrong starts more slowly (20 ms) than the other sounds, to be gentle.

## Putting a set into the app, after your choice
1. Copy the 11 files of `new-a` or `new-b` over those in `My App.swiftpm/Resources` **and** `ui-kit/sounds/felt`. A test checks that both folders are the same. You can mix sets, but keep Right 1 to 5 together.
2. In `HapticRecipe.swift`, change `hitTime` from 0.72 to 0.69. The hit in the new finale is at its loudest a little earlier (A 0.691 s, B 0.695 s by the way the test measures). With 0.72 the test fails.
3. After your yes, change the recipe and table in ui-spec 6. Do not run `make-right-sounds.py --write` any more: it would put today's Right sounds back.
4. Run the tests, then listen in a real session with the voice.

To make the files again: `python3 ui-kit/sounds/make-new-sounds.py --write`, then `make-listen-page.py`. Every number to tune is at the top of the first script.
