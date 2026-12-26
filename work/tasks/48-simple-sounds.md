# Task 48: very simple Pause, Play again and Set finished

**Vince, 2026-12-25:** "please make the sounds more simplistic. it should be only a few tones, like 3-4 MAX." Still holds: Pause is a question, Play again its answer, one complete catchy sound together; polished, subtle but noticeable.

**Read:** `ui-kit/sounds/make-style-sounds.py`, `make-style-page.py`. Import them, do not copy or change them.
**May touch:** only `ui-kit/sounds/make-simple-sounds.py`, `make-simple-page.py`, `simple/`, `listen-simple.html` (all in `ui-kit/sounds/`), `work/tasks/48-*`, `work/reports/48-*`. Nobody plays sound on a machine.

## Limit
Pause + Play again: at most 4 tones. Set finished: at most 4. One tone at a time, no chords. Every written note counts, and an octave below counts too: so **the marimba's `tube` (.5) must go**. The script counts the tones and stops with an error above the limit, or if two start together.

## The notes [P]
Seconds from the start of each file. "Answer at" counts from the start of Pause.

| | Tones | Instrument | Step | Pause | Answer at | Play again | Set finished |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 1+1, 3 | bowl | .40 | A5 0 | .80 | D5 0 | A5 0, E5 .40, D5 .80 |
| 2 | 1+2, 4 | felt piano | .30 | A4 0 | .60 | E5 0, D5 .30 | A4 0, B4 .30, E5 .60, D5 .90 |
| 3 | 2+2, 3 | marimba | .15 | D5 0, A5 .30 | .60 | G5 0, D5 .15 | A5 0, G5 .45, D5 .60 |
| 4 | 2+2, 3 | kalimba | .12 | A5 0, E6 .12 | .60 | B5 0, D6 .12 | A5 0, E6 .12, D6 .60 |
| 5 | 2+2, 3 | bowl | .36 | E6 0, A5 .36 | .72 | E6 0, D6 .36 | E6 0, A5 .36, D6 .72 |
| 6 | 2+2, 3 | marimba | .24 | E5 0, E5 .24 | .72 | D5 0, D5 .24 | E5 0, E5 .24, D5 .72 |

Why: 1 falls a fifth, high to deep. 2 jumps up and steps down home. 3 goes up wide and back down, dum, dum, da-dum. 4 is two quick hops up, the second smaller, closing in on D. 5 says the same first tone twice: first it drops away, then it steps home. 6 is one tone twice, then home twice, in a count of three. The lead knows no tune like these; "Dashing through the snow" (A F# E D) was avoided in 2.

## Sound
Instruments and settings of task 46, tuned only where needed: at most the ring, strength, room, touch. The last tone of each sound rings longest and carries the weight. 1 and 5 share the bowl, 3 and 6 the marimba: small differences in warmth are welcome.

## Numbers, checked by the script
- Faded (last sample above -40 dB of the peak): Pause at most 1.0 s, Play again .80, Set finished 1.60. Files: 1.15, .95, at most 1.60 [P]. The fade is the tone's own, no audible cut.
- Loudest 0.4 s -21 LUFS, Set finished -20.5, within .3. True peak under -1 dBTP, also Together. The other limits of task 46 (click, DC, ends, small speaker, cents, onsets, file format) stay. A limit that does not fit so few tones may be left out with its reason.
- The six differ (`distance`, table). Same files on a second run. No argument: compare and measure. `--write`: write. Last line ALL PASS.

Files: `simple/1-pause.wav`, `1-play-again.wav`, `1-set-finished.wav`, to 6.

## Page `listen-simple.html`
By `make-simple-page.py`, look and player of `listen-styles.html`. Title and heading "Blyndfold simple sounds"; right after `<title>`: `<meta name="claude:search" content="two sentences on what the page is">`. Cards: Today, 1 to 6 (one plain sentence each that also says how many tones), last card Right 1, Got it, Wrong of today. Four buttons per idea: Together, Pause, Play again, Set finished. Under 10 MB, self-contained, no Content-Security-Policy tag, no links. Nothing plays by itself, a new tap stops the last sound. Test every button in headless Chromium, muted.
