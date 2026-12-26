# Task 45: five pairs of Pause and Play again, five endings

**Listen:** `ui-kit/sounds/listen-pause.html`, in Safari on the iPhone. **Sounds:** `ui-kit/sounds/pause-ideas/`. Nothing in the app changed. Nobody has heard them: everything here is measured or read from the notes.

**The idea.** Pause asks: it starts on A and falls to E, a note that wants to go on. Play again answers: the same A, but up, home to D. One beat is 0.28 s. The answer comes 0.84 s after the question starts, so after a short breath, and lands on the strong beat. That is the trick of "Shave and a Haircut", with another rhythm and other notes. All 15 use one instrument: a felt mallet on a bar, with a warmer tone that swells just after the hit.

| | Pause, the question | Play again, the answer | New |
| --- | --- | --- | --- |
| 1 | A5 E5 | A5 D6 | The bare idea |
| 2 | A5 A5 E5 | A5 D6 D6 | Rhythm: one note more, da-da-dum |
| 3 | A5 A5 F#5 E5 | A5 B5 D6 | Melody: it walks in steps instead of jumping |
| 4 | As 3, chords D, B minor, A7 | As 3, chords A7, D | Harmony: a chord that leans, then one that lets go |
| 5 | A5 A5 F#5 D5 E5, chords of 4 | As 4, then tiny A6 D7 | Ending: the question curls up, the answer gets two tiny high notes |

| | Set finished | New |
| --- | --- | --- |
| 1 | D5 E5 A5 D6 | The bare climb |
| 2 | 1, then A5 D6 | Rhythm: Play again 1 closes it, home twice |
| 3 | D5 E5 A5, F#5, A5 B5 D6 | Melody: waits in the middle, then Play again 3 brings it home |
| 4 | As 3, chords D, B minor, A7, D | Harmony |
| 5 | As 4, with G4 falling to F#4 in the last chord, and tiny A6 D7 | Ending: one last note leans and lets go |

| Sound, 1 / 2 / 3 / 4 / 5 | File, s | Faded (-40 dB), s | Voice may start (-30 dB), s | Loudest 0.4 s, LUFS |
| --- | --- | --- | --- | --- |
| Pause | 1.08 / 1.08 / 1.09 / 1.09 / 1.09 | .90 / .92 / .99 / .99 / .99 | .76 / .77 / .89 / .89 / .90 | -21.0 |
| Play again | .94, all | .74 / .74 / .73 / .77 / .78 | .63 / .63 / .63 / .65 / .65 | -21.0 |
| Set finished | 1.62 / 2.18 / 2.18 / 2.18 / 2.18 | 1.33 / 1.88 / 1.89 / 1.97 / 2.00 | 1.18 / 1.74 / 1.74 / 1.79 / 1.84 | -20.5 |

Today: right-1 -20.9, Pause -21.7, Play again -20.5, Set finished -14.5 LUFS. Highest true peak of the new ones -10.5 dBTP. Review: `45-review.md`.

**Good to know when choosing**
- Today's Set finished is 6 LU louder than the new ones, so it can win by loudness alone. A chosen one can be made louder.
- Set finished 2 to 5 still ring when the voice comes in pocket mode (1.5 s, `finishedWordsDelay`). Then about 1.9 s is needed. Number 1 fits.
- After Play again the app goes straight on to the card. If the voice should wait for the answer to fade, that needs about 0.65 s. It is an app change, so Vince's choice.
- Play again 2 (5-1-1) shares its first three pitches with "Here Comes the Bride" and "O Tannenbaum", in another rhythm, and stops before their fourth note. Number 3 has no such likeness we know of.
- 1 and 2 of Pause are the most alike by measurement. Play again 1 is the closest to Answer now: both are two notes going up, but it is much slower.

**Decided without asking, all [P]:** the notes, the beat, where the voice may start (-30 dB), Set finished at -20.5 LUFS, the instrument and its room, today's pair 0.48 s apart in Together, 1.2 s between the three in a row, WAV in the page. Play again 2 was A5 A5 D6 first, but that is how the bugle call "Taps" starts.

**Not checked:** how anything sounds, on AirPods or the iPhone speaker, or next to the voice. Whether an ear hears 1 and 2 apart. The page in Safari on an iPhone: it was tested in Chromium only. Tunes were compared from memory, not in a database.

**Putting a choice into the app.** Pause and Play again go together by number, Set finished can be another number.
1. Copy the files over `pause.wav`, `play-again.wav` and `set-finished.wav` in `My App.swiftpm/Resources` and in `ui-kit/sounds/felt`, with exactly those names. Example: `cp ui-kit/sounds/pause-ideas/pause-3.wav "My App.swiftpm/Resources/pause.wav"`. No code changes: the player takes stereo.
2. With Set finished 2 to 5, set `finishedWordsDelay` in `SessionEngineSettings.swift` to 1.9, and run the logic tests.
3. After Vince's yes, change the three rows in ui-spec 6. Then listen on the iPhone.

To change a note or the sound: edit the top of `make-pause-sounds.py`, run it with `--write`, then `make-pause-page.py`.
