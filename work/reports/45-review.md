# Task 45 review: Pause, Play again, Set finished and their page

Measured on the written WAV files with own code (own loudness meter, ffmpeg as second). Nothing was played. No judgement of how it sounds.

## Must-fix
None. All 15 files meet the task's numbers, and the page works.

## Optional, most important first
1. **Set finished 2 to 5 do not fit the app's 1.5 s before the voice** (`finishedWordsDelay`, pocket mode). At 1.5 s they are only 15, 15, 13 and 10 dB under their loudest, and pass -30 dB at 1.74 to 1.84 s. Number 1 (1.18 s) fits. Fix: tell Vince now. If he picks 2 to 5, a later app task sets the delay to about 1.9.
2. **Today's Set finished is 6 LU louder than the new ones** (-14.5 against -20.5), so on the page louder may win, not better. It also drops 6 LU after right-5 (-14.6). Pairs: at most 1 LU apart. Fix: one line on that card, "Today's is louder", and ask Vince if he wants the new one louder.
3. **Play again 2 is 5-5-1, the first three notes of "Taps"**, the American military funeral call (there long-short-long, here short-short-long). The plan says "no well-known tune". Fix: tell Vince; number 3 (5-6-1) avoids it.
4. **2 is closest to 1:** difference 3.0 dB (Pause) and 3.6 (Play again), other steps 4.0 to 11.0. The second knock comes only 5 to 7 dB out of the dip before it (today's Play again: 39). Fix, tried in a copy: `again=(.02, .012)` makes that 11 to 13 dB. The total difference hardly moves (3.1, 3.7), so the extra knock must carry it.
5. **Play again 1 has the outline of Answer now:** two single notes going up (A5 D6, .28 s apart; Answer now D5 A5, .075 s). right-1 also rises to D6 (F#5 D6, .085 s). Slower and without right-1's chord, but the likeliest mix-up. 3 to 5 have three notes and a step. Fix: say so if Vince leans to 1.
6. **Set finished 4 and 5: the C#5 of the A7 chord has no D5 to go to** in the last chord (A4 is its top). In Play again 4 it has. In 5, A4 also sits a whole step above the held G4. Fix: D5 instead of A4 in both last chords; A3 keeps the fifth.
7. **Pause 1 and 2, heard alone, are open only by their fall to E5:** no chord or third tells the ear the key. 3 is clearer (5-5-3-2), 4 and 5 clearest (A7 under E5). Nothing to fix.
8. **Page at 200% text:** "Together", "Pause" and "Wrong" are wider than their buttons. Fix: `repeat(auto-fit, minmax(min(100%, 6em), 1fr))` for the row.
9. **Script, hard to explain in a minute:** in `events()`, one line guesses the "lean" note from `len(notes) == 1 or end != until`, with `FALLS` beside it. Fix: write the strength next to that note in `MUSIC`. `beat` does not drive the notes, though it looks as if it does, and .84 also stands in the page script. Outside SETTINGS: `hits()` (floor .12, 1536, 6, 40) and the windows in `measure()`.

## Passed
- **Files:** stereo, 16 bit, 44.1 kHz. Lengths 1.075 to 1.090, 0.940, 1.620 and 2.180 s. At -40 dB by 0.992 (Pause) and 0.782 s (Play again). First and last samples 0, last 20 ms at -81 dB or less, DC 0. True peak -10.5 dBTP at most. No clipping, step or click.
- **Loudness:** -21.00 and -20.50, ffmpeg within 0.2. Loudest 0.1 s: -18.6 to -17.2 (right-1 -16.9, got-it -23.7, wrong -15.2).
- **Spectrum:** nothing above 5 kHz to speak of, 0.6% at most below 150 Hz. Small speaker (own, steep below 400 Hz) loses 4.0 LU at most, wrong 13.0. Mono loses 0.4 at most, ears even. Middle of the spectrum 715 to 1079 Hz, right-1 874, got-it 893.
- **Notes:** all 67 tune and tiny notes at the written pitch (2 cents) and time (-1 to +12 ms). All chord notes present, 10 dB or more under the tune notes at their pitch. Tiny notes 15 dB or more under home. Home and the question's last note are the strongest.
- **Tone changes:** the 3.93 overtone falls from -11 to -38 dB against the note in 0.11 s (E5), as in today's Set finished.
- **Roughness:** only what the intervals give (about 75 Hz between D4 and F#4, 106 Hz between A5 and B5). When F#4 comes, G4 is already 8 dB under it, 15 dB at 1.55 s: no lasting clash.
- **Together:** every tune note found within 3 ms of the half beat, the answer at 0.84 and home at 1.12 s. Peak -10.5 dBTP. The question's last chord and the answer's first are both A7.
- **Music, read:** each question ends on 2, each answer on 1. In 4 and 5, G falls to F# and C# rises to D in the answer. D5 over B minor and B5 over A7 do not clash. No pair has the rhythm or notes of "Shave and a Haircut". Set finished 2 to 5 differ from right-5 (no drum, bass or fast run) and from Play again (seven notes or six, start on D5, twice as long).
- **Page, 390x844:** 28 buttons, 52 high, all labelled. Every start is sample for sample the right WAV, at 0.48, 0.84 or 1.2 s. A new tap stops the old in 20 ms. No autoplay, request, console error, sideways scroll or Content-Security-Policy tag. 5.59 MB. Failure message shows. Wording plain and true.
- **Script and git:** same bytes again, nothing changed without `--write`, nothing played. Only allowed files differ from origin/new-sounds.

## Could not be checked here
How anything sounds, in the hand, on an iPhone speaker or headphones. If an untrained ear hears 1 and 2 apart. iPhone Safari: silent switch, a call during a sound, and how Vince opens the page (the Files preview may not run scripts).

## Round 2
**Must-fix:** none. Same own code, only what changed. Nothing was played.
- **Files:** pause-1, play-again-1, -3, -4, -5 and set-finished-1, -2, -3 are byte for byte the same; the 7 named ones changed. The script gives the same bytes, ALL PASS, and changes nothing without `--write`.
- **Levels:** -21.00 and -20.50 LUFS, peak -10.5 dBTP at most, at -40 dB by 0.992 (Pause), 0.741 (Play again 2) and 1.996 s (Set finished 5). First and last samples 0. Set finished 4 and 5 still last past the app's 1.5 s (14 and 10 dB under their loudest there).
- **Play again 2:** A5 0, D6 .14, D6 .28, each on pitch within 1 cent and 4 ms late. The light D6 is 6.6 dB under home. It ends on 1 and opens with a clear leap.
- **Is 5-1-1 a known tune?** It is how the Bridal Chorus ("Here Comes the Bride", 5-1-1-1) and "O Tannenbaum" (5-1-1-1-2) begin. Both need a fourth note, and this stops after three in an even rhythm, so it is a weaker likeness than "Taps", but not none. Optional: tell Vince.
- **Second knock:** Pause 2 to 5 now rise 11 to 13 dB out of the dip (was 5 to 8), Play again 2's home knock 17. The old note drops 4 to 6 dB deeper within about 20 ms. No click: above 6 kHz it stays 78 dB or more under the peak.
- **2 against 1:** Play again 6.5 dB (was 3.6), Pause 3.1 (was 3.0). Pause 2 is still the closest step: only the extra knock tells it from 1.
- **Together:** every tune note within 3 ms of the half beat, answer at 0.84 s, home at 1.12 s.
- **Last chord of Set finished 4 and 5:** C#5 now goes up to D5. D5 is 15 to 16 dB under D6 at 1.2 s, in octaves with D4 and D6, and shows no slow beating. In 5, G4 is 8 dB under F#4 at 1.45 s and 11 at 1.6: no lasting clash. The whole step A4 to G4 is gone.
- **Page:** all 28 buttons start the right new file, sample for sample. One row at 390 and 375 wide, two lines at 320. At 200% no text overflows, no sideways scroll. No request or console error. The two new sentences are true.
