# Task 52: today's sounds in other tones

**Goal:** Vince hears Pause, Play again and Set finished with today's tunes, played on other instruments, and chooses. Nothing in the app changes. Small task: quick and cheap.

Vince, 2026-12-25: "the sound should ues the same general sound as the "today" sounds but different tone, make one sample where it uses the tone of 3 (marimba), among other tones". The lead reads it as: same melody, order and rhythm, other instrument [P]. Still true: 3 to 4 tones at most, Pause and Play again are a question and its answer, polished, subtle but noticeable.

**Files it may touch:** new `ui-kit/sounds/make-today-tones.py`, `ui-kit/sounds/make-today-tones-page.py`, `ui-kit/sounds/today-tones/*.wav` (`1-pause.wav`, `1-play-again.wav`, `1-set-finished.wav` ...), `ui-kit/sounds/listen-today-tones.html`, `work/reports/52-today-tones.md`. Nothing else: no app, no other sounds or pages, no specs. Import the code of `make-simple-sounds.py`, `make-style-sounds.py` and `make-simple-page.py`.

## Notes, seconds, from `sound-recipes.js`
- Pause: A5 0, D5 .11. Strength .42, .46.
- Play again: A4 0, D5 .11, the short recipe `play` [P]. Second note stronger or longer, as there.
- Set finished: D5 0, F#5 .10, A5 .20, D6 .32. Strength .40 .42 .45 .55.
- One common stretch of at most 1.2 per tone where it needs it. No other change.
- Together: Play again starts .48 after Pause, or a little later on the same pulse if the tones blur.

## Samples
1 marimba, exactly the instrument of idea 3 in `make-simple-sounds.py`. 2 felt piano. 3 kalimba. 4 bowl. 5 glass, or the clearest other instrument there. 6 the other way round: today's felt (`FELT` in the recipe, built as the recipe's player builds it) with the notes and rhythm of idea 3.
Tune ring, strength and warmth: clean at this quick rhythm, today's tune still heard in 1 to 5, six different tones. One tone at a time, no chords, no octave below.

## The script fails when
- Pause + Play again have more than 4 tones, Set finished more than 4, two start together, or a pitch lies below the note.
- Notes or rhythm of 1 to 5 differ from the recipe by more than the one stretch.
- Not faded (-40 dB) by: Pause 1.0 s, Play again .8, Set finished 2.0.
- Loudest 0.4 s is not near -21 LUFS (Set finished -20.5), true peak is not under -1 dBTP, there is a click, or the WAV format differs from `simple/`.
Own code, fixed seeds, no samples, no downloads, no sound services. Nothing is ever played.

## Page `listen-today-tones.html`
Look of `listen-simple.html`. Title: Blyndfold today's sounds in other tones. Under the heading one sentence: today's Set finished is louder than the new ones. Cards: Today; Today, same loudness (today's three at the loudness of the new ones); 1 to 6 with one plain sentence each; last Right 1, Got it, Wrong of today. Buttons Together, Pause, Play again, Set finished. One file under 10 MB, no Content-Security-Policy tag, no outside links, nothing plays by itself, a new tap stops the last sound. Right after `<title>` a meta tag `claude:search`, two sentences on what the page is. Run the page test that exists, headless.

## Done
Script passes, page test passes, one other agent measured it once, `work/reports/52-today-tones.md` (half a page: samples in plain words, notes, tones, length, loudness, what was not checked), pushed to `today-tones`.
