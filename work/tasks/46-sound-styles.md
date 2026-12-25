# Task 46: Pause, Play again and Set finished in six different styles

**Vince, 2026-12-25:** pause, play again and set finished sound unpolished. Pause and Play again should sound like one complete sound when played together, a question and an answer. "make some sounds that vary, some could be catchy and like a tune, some are simplistic, some are minimalist, etc."

**Read:** ui-spec 6, `ui-kit/sounds/make-new-sounds.py`, `make-listen-page.py`, `listen.html`, `work/reports/43-review.md`. Task 45 (branch `pause-sounds`) makes five versions of one idea; nothing here repeats its notes, rhythm or instrument.
**May touch:** only `ui-kit/sounds/make-style-sounds.py`, `ui-kit/sounds/make-style-page.py`, `ui-kit/sounds/styles/`, `ui-kit/sounds/listen-styles.html`, `work/tasks/46-*`, `work/reports/46-*`, and one line in `work/ai-log.md` (lead). Not the app, `felt/`, `new-a/`, `new-b/`, `listen.html`, the older scripts or the specs. Nobody plays sound on a machine.

## The six styles, each in one line
- **A Minimalist:** A4, then D5; one slow note each, 0.56 s apart; a round, almost pure tone like a soft bowl.
- **B Simple:** F#5 E5, then C#5 D5; four even steps of 0.28 s; a soft felt piano.
- **C Catchy:** D5 F#5 A5 E5, a rest, then G5 C#6 D6; long, short-short-long, and the answer rhymes with that; a wooden marimba with body.
- **D Playful:** B5 F#5 A5 E5, then C#6 E6 D6; a skipping rhythm (long-short) of 0.09 s steps; a light kalimba, plucked metal tongues.
- **E Warm:** an open chord (A3 D4 G4 B4, later E5), then D major (A3 D4 F#4 A4, later D5); chords that swell, no beat to tap; soft bowed or held tone, no strike.
- **F Modern:** a flick F#6 to B5+E6, then a flick A5 to D6+F#6; two quick gestures 0.5 s apart; smooth glass.

## The notes
Seconds from the start of each file. "Answer at" is when Play again starts in Together, counted from the start of Pause. Every time is a multiple of the step, so the phrase has one pulse.

| | Step | Pause | Answer at | Play again | Set finished |
| --- | --- | --- | --- | --- | --- |
| A | .56 | A4 0 | .56 | D5 0 | A4 0, D5 .56, D6 1.12 (softer, over the D5 that still rings) |
| B | .28 | F#5 0, E5 .28 | .56 | C#5 0, D5 .28 | F#5 0, E5 .28, G5 .56, C#5 .84, D5 1.12 with soft D4+F#4+A4 |
| C | .105 | D5 0, F#5 .21, A5 .315, E5 .525 | 1.05 | G5 0, C#6 .105, D6 .315 | D5 0, F#5 .21, A5 .315, E5 .525, G5 .63, B5 .735, F#5 .945, A5 1.05, C#6 1.155, D6 1.365 with soft D4+A4+F#5 |
| D | .09 | B5 0, F#5 .18, A5 .27, E5 .54 | .81 | C#6 0, E6 .18, D6 .27 | B5 0, F#5 .18, A5 .27, E5 .45, A5 .72, C#6 .81, E6 .99, D6 1.08, soft D5 1.35 |
| E | .20 | A3+D4+G4+B4 0, E5 .40 | .80 | A3+D4+F#4+A4 0, D5 .20 | G3+D4+F#4+B4 0, A3+D4+G4+B4+E5 .40, D3+A3+D4+F#4+A4 .80, D5 1.00, F#5 1.20 softer |
| F | .10 | F#6 0 (light), B5+E6 .10 | .50 | A5 0 (light), D6+F#6 .10 | F#6 0, B5+E6 .10, B5 .50, G5+C#6 .60, A5 1.00, D5+D6+F#6 1.10 |

### Why they work
- **Open, then home.** Each question stops on a note or chord of the dominant side: A in A, E in B, C and D, a hanging chord in E, the open fourth B+E in F. Each answer ends on D (F adds the major third on top). E: G falls to F#, B falls to A, the classic letting go.
- **Stop, then go.** Each question ends lower than its highest note and fades. Each answer steps or jumps up into its last note; in E a new top note opens.
- **C sticks because it rhymes.** short-short-long closes both halves, and both long notes (E5, D6) fall on a strong beat, 0.84 s apart. The question climbs the home chord D F# A and drops to E; the answer climbs the rest, G C#, into D. Set finished says short-short-long three times, each one step higher: F# A E, G B F#, A C# D.
- **D is a ball on the stairs**: down in hops, then up over home and onto it from both sides (C# under, E over).
- As steps of the scale: A 5 1. B 3 2 7 1. C 1 3 5 2, 4 7 1. D 6 3 5 2, 7 2 1. The lead knows no tune that goes like these in these rhythms. "Shave" is 1 5 5 6 5, 7 1, Westminster 3 1 2 5, both different.

## The sound
Six instruments made in code, and they must really differ: in attack, overtones, ring and register. Reuse make-new-sounds.py by importing it (importlib): filters, room, meters, `struck` and its string piano where it helps. Do not copy it whole, do not change it. All tunable numbers in one settings block.
- **A bowl:** nearly sine, a little 2nd and a trace of a slowly moving upper partial, attack about 25 to 35 ms, slow gentle beating between two near voices.
- **B felt piano:** the strings of set B, attack 5 to 8 ms, notes ring over each other. Must not sound cut off: in 43 the hand (.08 s) choked the short sounds.
- **C marimba:** partials near 1, 4, 9.2 with fast dying tops, a soft wooden knock, a quiet octave below each tune note for body. Keep it warm and round.
- **D kalimba:** 1, about 5.4 and a little 2 and 3, the high one dying in some 40 ms, a tiny thumb touch, quick pluck of 2 to 3 ms (soft-edged, no click). Thinner and lighter than C, no octave below.
- **E pad:** several slightly apart voices with 4 to 8 soft harmonics, attack 80 to 140 ms, the tone gets brighter as it swells and darker as it goes. Enough between 500 and 2000 Hz that a small speaker plays it.
- **F glass:** pure partials near 1, 2, 2.76 or gentle FM that turns to a sine, attack 4 to 6 ms, sparkle dying within 80 ms, light stereo width. No harsh top. The light first notes at least 6 dB under the main hit.
- All: small fixed differences between notes, the last note of a phrase carries weight, short warm room, clean tail. Not one same envelope with other overtones.

## Numbers, checked by the script itself
- WAV, 44,100 Hz, 16 bit PCM. Stereo [P], today's small ones are mono; `right-1` is stereo.
- Faded (last time any sample is above -40 dB of the peak): Pause at most 1.0 s, Play again at most 0.80 s. The fade is the tone's own, not a cut. Files: Pause at most 1.15 s, Play again at most 0.95, Set finished at most 2.19 (today 1.99).
- Voice may start: from then on every 50 ms stays 30 dB or more under the loudest 50 ms. Print it for all 18.
- Loudness, loudest 0.4 s: -21 LUFS for Pause and Play again, -20.5 for Set finished [P], within 0.3 LU (today's right-1 -20.9). Print the loudest 0.1 s too, spread at most 5 LU over the 12 short ones.
- True peak under -1 dBTP, no limiter. DC under .0005. First and last sample 0. Last 20 ms under -45 dB of the peak. No click: no jump inside the sound that stands out from its surroundings.
- Small speaker loss at most 6 LU, above 5 kHz at most 3%, below 150 Hz at most 10%, mono loss at most 3 LU, ears within 1.5 dB.
- Every written note there, within 10 cents (E: 15, because its voices lie apart). Onsets within 15 ms of the written time (A and E: the start of the rise, their attack is slow by plan).
- Together, answer mixed in at its time: true peak under -1 dBTP, onsets on the step grid.
- The six differ: for every pair of styles a spectrogram distance (1/3 octave x 20 ms, loudness matched), printed as a table for Pause and Play again, well above the distance that another seed of the same style gives.
- Fixed seed per sound, a second run gives the same files. No argument: make in memory, compare, measure. `--write`: write.

Files: `styles/minimalist-pause.wav`, `-play-again.wav`, `-set-finished.wav`, and the same for `simple`, `catchy`, `playful`, `warm`, `modern`.

## The page `listen-styles.html`
Made by `make-style-page.py`, look and player code of `listen.html`. Title and heading "Blyndfold sound styles". WAV inside as base64, unchanged. Under 10 MB. No Content-Security-Policy tag, no links, no network.
- Cards: Today, then A to F, each with one plain sentence and four buttons: Together, Pause, Play again, Set finished. Two by two at 390 wide if four in a row would be cramped.
- Together starts both on one audio clock, the answer at its time above. Today: 0.48 s [P], four of its own 0.12 s steps.
- Last card, today's sounds that stay: Right 1, Got it, Wrong. Today = the files in `My App.swiftpm/Resources`.
- Buttons at least 44 high, no sideways scroll, VoiceOver labels with the style's name. Nothing plays by itself, a new tap stops the sound that plays. A message if a sound cannot play.
- Test in headless Chromium with `--mute-audio`: every button, the right buffers at the right times, stop on a new tap, no request, no console error.

## Done means
Script says ALL PASS and gives the same files twice, page tested, reviewed by a second agent, `work/reports/46-sound-styles.md` written, branch `sound-styles` pushed.
