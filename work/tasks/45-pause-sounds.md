# Task 45: Pause and Play again as question and answer, and a new Set finished

**Vince, 2026-12-25:** "the 'Right answer' sound are good, same with got it and wrong, but the main ones that sound unpolished are pause and play again. set finished also sounds a bit unpolished. could you draft 5 sounds each that iterate off of each other, the pause and unpause should play off of each other, sounding like one complete sound if they are played together, like a question and answer type theory, that haircut and a shave uses to make it catchy." Earlier: polished, subtle but noticeable, keep the general gist.

**Read:** ui-spec 6, `ui-kit/sounds/make-new-sounds.py`, `make-listen-page.py`, `listen.html`, `work/reports/43-review.md`.
**May touch:** only `ui-kit/sounds/make-pause-sounds.py`, `ui-kit/sounds/pause-ideas/`, `ui-kit/sounds/make-pause-page.py`, `ui-kit/sounds/listen-pause.html`, `work/tasks/45-*`, `work/reports/45-*`. Not the app, `felt/`, `new-a/`, `new-b/`, `listen.html`, the older scripts or the specs. Nobody plays sound on a machine.

## The music
D major. One beat is 0.28 s, half a beat 0.14 s [P]. The first note of the question is beat 1 of a bar of four. The answer always enters on beat 4, 0.84 s after the question began, and is home on the next beat 1, 1.12 s. So there is a short breath before the answer, and the last note falls on the strongest beat. Same idea as "Shave and a Haircut" (busy question, breath, short answer), other rhythm, other notes.

The thought behind all five: question and answer begin on the same A5. The question goes **down** and stops on E5, the second step over the dominant (A): it hangs. The answer goes **up** and is home on D6. Today's Pause falls and Play again rises too, so the gist stays.

Times in seconds from the start of each file. "Rhythm" counts: x on a half beat, - silence.

| | Question (Pause) | Answer (Play again) | New against the one before |
| --- | --- | --- | --- |
| 1 | A5 0, E5 .28. Falls a fourth. `x-x-` | A5 0, D6 .28. The same rhythm, up a fourth. `x-x` | The bare idea: two notes down, two notes up. No chords |
| 2 | A5 0, A5 .14, E5 .28. `xxx-` | A5 0, D6 .14 light, D6 .28 full. `xxx` | Rhythm: one note more, da-da-dum. The question knocks twice before it falls, the answer knocks twice on the home note (round 2) |
| 3 | A5 0, A5 .14, F#5 .28, E5 .56. `xxx-x-` | A5 0, B5 .14, D6 .28. `xxx` | Melody: it walks instead of jumping, down one step more in the question, up in the answer |
| 4 | Notes of 3. Under them, soft: D4+F#4 at 0, B3+D4 at .28, open A3+G4+C#5 at .56 (A7) | Notes of 3. Under them: A3+G4+C#5 at 0 (still A7), then D4+F#4+D5 at .28: G falls to F#, C# rises to D | Harmony: low chords. The question's last chord leans, the answer's chord lets go |
| 5 | A5 0, A5 .14, F#5 .28, D5 .42, E5 .56. The chords of 4. `xxxxx-` | The notes and chords of 4, then very soft A6 .35 and D7 .42 | Ending: the question dips under and curls up at the end, as a voice does when it asks. The answer gets two tiny high notes after home |

No well-known tune: 5-2 5-1, 5-5-2 5-1-1, 5-5-3-2 5-6-1, 5-5-3-1-2 5-6-1. "Shave" is 1-5-5-6-5, 7-1. The answer never uses 7-1 in the tune.

**Set finished.** Same beat. Rises to home as today, in the rhythm of question 3 (`xxx-x`), with the same notes D, E and A as pair 1.

| | Notes | New against the one before |
| --- | --- | --- |
| 1 | D5 0, E5 .14, A5 .28, D6 .56, long | The bare climb, single notes |
| 2 | 1, then A5 .84, D6 1.12, long | Rhythm: answer 1 closes it, so it says home twice |
| 3 | D5 0, E5 .14, A5 .28, F#5 .56, A5 .84, B5 .98, D6 1.12, long | Melody: it waits on F#5 in the middle, then the walking answer of 3 brings it home |
| 4 | 3, with soft chords: D3+A3+F#4 at 0, B3+D4 at .56 (B minor), A3+G4+C#5 at .84 (A7), D3+A3+D4+F#4+D5 at 1.12, rolled a little | Harmony: a full road home |
| 5 | 4, but the last chord first holds G4 and lets it fall to F#4 at 1.40, and very soft A6 1.26, D7 1.40 | Ending: one last leaning note lets go, with the tiny high notes of answer 5 |

## The sound
One instrument for all 15, that sits beside today's right-1, got-it and wrong (they stay). Those are felt sines at 1, 2 and 3.93 times the pitch. Keep that identity, and add what makes it polished:
- Partials with their own attack and decay, so a note starts a little brighter and turns round and warm. A warm lower part that blooms a few ms later and carries the note.
- Natural soft attack, faint felt touch. No choked notes: in new-a the hand damping cut the short sounds off (hand .08 s), which may be why they sound dry. Let notes overlap and ring, the last note longest, damped softly to be in time.
- Small fixed differences between notes: a repeated note is never a copy. Slight accents: home and the question's last note carry weight, the pickup is lighter, the tiny high notes at least 12 dB under the tune.
- Short warm stereo room, clean tail. Low chords clearly under the tune, no mud.
Reuse make-new-sounds.py by importing it (importlib; its filters, room, meters), do not copy it whole and do not change it.

## Numbers, checked by the script itself
- WAV, 44,100 Hz, 16 bit PCM, stereo.
- Faded (last time any sample is above -40 dB of the peak): Pause at most 1.0 s, Play again at most 0.80 s. File lengths: Pause at most 1.10, Play again at most 0.95, Set finished at most 2.19 (today 1.99).
- Voice may start [P]: from then on every 50 ms stays 30 dB or more under the loudest 50 ms. Print it for all 15. For the app today: the voice comes 1.5 s after Set finished starts (`finishedWordsDelay`), and right away after Play again.
- Loudness, loudest 0.4 s: -21 LUFS for the ten, -20.5 for Set finished [P], within 0.3 LU (today's right-1: -20.9). Also print the loudest 0.1 s, spread at most 4 LU over the 15.
- True peak under -1 dBTP, aim under -4. No limiter. DC under 0.0005. First and last sample 0. Last 20 ms under -45 dB.
- Small speaker loss at most 4 LU, above 5 kHz at most 3%, below 150 Hz at most 10%, mono loss at most 3 LU, ears within 1.5 dB.
- Every tune note at its own pitch within 10 cents and starting within 15 ms of its written time. Every chord note present.
- Together: answer mixed in at 0.84 s: peak under -1 dBTP, measured onsets on the half beat grid within 15 ms.
- Neighbours differ: spectrogram difference as in the 43 review (1/3 octave x 20 ms, loudness matched) well above the difference from other dice (seed). Print both.
- Deterministic: fixed seed per sound, a second run gives the same files. No argument: compare and measure. `--write`: write.

Files: `pause-1.wav`, `play-again-1.wav`, `set-finished-1.wav`, up to 5.

## Page `listen-pause.html`
Made by `make-pause-page.py`, look and player code of `listen.html`. Title "Blyndfold pause sounds". WAV inside as base64, not changed (lossless and no gap at the start, so Together stays in time). Under 10 MB. No Content-Security-Policy tag, no links, no network.
- Pause and Play again: a card for Today and 1 to 5, one plain sentence each, buttons Together, Pause, Play again. Together starts both on the audio clock: answer 0.84 s after the question. Today: 0.48 s [P], a multiple of its own 0.12 s step.
- Set finished: Today and 1 to 5.
- In a row: Right, Got it and Wrong of today, one button each and one that plays the three in a row, 1.2 s apart [P].
- Buttons at least 44 high, at 390 wide no sideways scroll, VoiceOver labels. Nothing plays by itself, a new tap stops everything. Error message if a sound cannot play.
Test in headless Chromium, `--mute-audio`: every button, right buffers at the right times, stop on a new tap, no request, no console error.

**Done:** script says ALL PASS, twice the same files, page tested, review done, `work/reports/45-pause-sounds.md` written, branch pushed.

## Round 2, after the review
- Play again 2 was A5 A5 D6, the first three notes of the bugle call "Taps". Now A5 D6 D6 [P].
- The last chord of Set finished 4 and 5 has D5 on top instead of A4, so the C#5 before it goes home.
- A second knock on the same bar starts from a deeper dip, so it is heard as a second note.
- Page: today's Set finished is louder than the new ones, and the page says so. Rows wrap with very large text.
