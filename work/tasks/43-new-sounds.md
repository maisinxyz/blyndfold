# Task 43: new, more polished sounds to choose from

**Vince, 2026-12-25:** "make new, more polished sound effects and I can listen to them myself. keep the general gist but make sure they sound good, polished and subtle but noticeable."

**Read:** ui-spec 6, `ui-kit/sounds/make-right-sounds.py` (its `rise()` is the music of right-1 to right-5), `ui-kit/sounds/sound-recipes.js` (keys open, got, wrongG, pause, play2, done).
**May touch:** only `ui-kit/sounds/make-new-sounds.py`, `ui-kit/sounds/new-a/`, `ui-kit/sounds/new-b/`, `ui-kit/sounds/listen.html` and, for the page, `ui-kit/sounds/make-listen-page.py`. Not the app, not `felt/`, not the specs, not today's scripts.

## Measured today
| Sound | File s | Sounds until (-40 dB) s | Loudest 0.4 s, LUFS | True peak dB |
| --- | --- | --- | --- | --- |
| answer-now | 0.800 | 0.24 | -22.6 | -10.2 |
| got-it | 0.800 | 0.16 | -29.7 | -13.1 |
| pause | 0.844 | 0.35 | -21.7 | -10.7 |
| play-again | 1.080 | 0.57 | -20.5 | -6.7 |
| wrong | 0.800 | 0.30 | -21.0 | -8.5 |
| right-1 to right-5 | 0.52, 0.64, 0.78, 0.90, 2.50 | 0.42, 0.49, 0.69, 0.76, 2.31 | -20.9, -19.5, -18.2, -16.9, -14.6 | -7.1 to -5.3 |
| set-finished | 1.990 | 1.19 | -14.5 | -7.7 |

(Mono files counted as the app plays them: the same in both ears.)

- The six small sounds are plain sines: in answer-now, got-it and pause 98% of the energy sits in one octave. The same 4 ms straight attack and the same recipe for every note. Mono, no room, only two faint echoes. The same tanh limiter on all.
- Loudness goes over 15 LU, from got-it to set-finished. Wrong has 98% of its energy at 200 to 500 Hz, so a small speaker loses nearly all of it.
- The Right sounds are stereo with a room and layers: they do not sound like the same family as the rest.

## The two sets
Same notes, times, direction, chords and key as today, from the recipes. One instrument family for all 11 sounds of a set.
- **A, today refined:** a felt mallet on a wooden or soft metal bar. Each partial has its own attack and decay, so the tone starts a little bright and turns round. A faint felt touch.
- **B, a real instrument:** a soft felt piano, worked out as strings: two or three slightly detuned strings a note, stretched overtones, two-stage decay, hammer softness that depends on how hard it is hit, a quiet body knock and felt noise. Warmer than A, and heard as another instrument.
- Both: a natural soft attack (about 3 to 12 ms, not a straight line), touch noise under the note, tiny fixed differences between notes (time, tuning, strength, place), short warm stereo room (early reflections and a dark tail), works in mono, clean fades. No hard or tanh limiter: make headroom by the mix.
- right-1 to right-5 keep the build-up of `rise()`, each step fuller, right-5 a real finale. In right-5 the roll stays 0.085 s a step, the main hit at 0.68 s and the last tune note at 1.19 s, because the vibration follows them. No bright saw synth in B.
- wrong stays gentle, low and short: no buzz, no beating that sounds like an alarm. Let its overtones carry it on small speakers.

## Numbers it must meet, checked by the script itself
- WAV, 44,100 Hz, 16 bit PCM, all stereo (the player takes mono and stereo). [P] for the small ones, which were mono.
- File length exactly as today. For answer-now, got-it, pause and play-again also the -40 dB time above within 10%: the voice follows. So their room is very short.
- Loudness, loudest 0.4 s: answer-now, pause, play-again -21; wrong -23 (round 3); got-it -25; right-1 to 5 -22.5, -21.3, -20, -18.8, -17.5; set-finished -18.5. All within 0.3 LU. Total spread at most 7.7 LU instead of 15. [P] (round 2)
- Loudest 0.1 s: grows by at least 0.5 LU at every step from right-1 to right-5. The other six sounds within 5 LU of each other. [P] (round 2)
- Left and right ear within 1.5 dB of each other over the whole file. [P] (round 2)
- True peak (8 times oversampled) under -1 dBTP; aim under -4. No clipped samples. DC under 0.0005. First and last sample 0, no step at the ends.
- Small speaker: after a 500 Hz high-pass (24 dB an octave) and a 4 kHz low-pass, loudness falls at most 6 LU, 8 for wrong and the low-heavy Right steps.
- Above 5 kHz at most 3% of the energy, below 150 Hz at most 10%.
- In mono (L+R)/2 it loses at most 3 LU.
- Every main note is present at its own pitch within 10 cents.

## Script
One Python script, numpy only (scipy is not on every machine). All numbers to tune in one settings struct at the top. Fixed seed per sound, so changing one sound leaves the others alone. No argument: makes everything in memory, compares with the files (allow 1 step of difference in 16 bit) and prints the table with pass or fail; `--write` writes. Nothing is ever played. Do not import the old script with changes to it; copying or importing its loudness meter is fine.

## Page `listen.html`
One file under 10 MB, everything inside. Sounds as AAC at high quality by ffmpeg, from today's Resources, new-a and new-b, not made louder or softer. For an iPhone, 390 wide, dark, plain words, buttons at least 44 high, VoiceOver labels. At the top "Five right in a row" for Now, New A, New B: right-1 to right-5, 1.5 s between starts. Then a row per sound: name, when it plays, buttons Now, New A, New B. Nothing plays by itself, a new button stops the old sound (also the rest of a run), the playing button is marked. Web Audio, decode from base64 without fetch, `navigator.audioSession.type = "playback"` where it exists so the silent switch does not mute it, resume on tap, and a visible message when a sound cannot play. No links, no network: add a Content-Security-Policy that allows none.
Test it in headless Chromium (Playwright is installed, `require('playwright')`), muted: `--mute-audio`. Check the file from disk, 390 by 844, every button, stop on new tap, no request, no console error, no sideways scrolling.

**Done:** script prints all pass, a second run gives the same files, page tested, nothing else changed.
