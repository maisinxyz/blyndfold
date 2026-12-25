# Task 43 review: new sounds and listening page

Measured with own code (own loudness meter, ffmpeg as second meter). Nothing was played. No judgement of how it sounds.

## Must-fix
None. All 22 files meet every number in the task, and the page works.

## Optional, most important first
1. **A and B are close to each other in the Right sounds.** Difference = RMS dB over 1/3-octave x 20 ms cells, loudness matched. In brackets: the most one set differs from itself with other dice (3 tries).
   - Small sounds and Set finished, A against B: 10.2 to 12.1 (up to 5.1). Wrong 9.3 (6.1).
   - right-1 to 5, A against B: 7.6, 7.6, 7.8, 5.1, 7.4 (5.4, 5.1, 5.2, 3.9, 5.5). right-4 is only 1.3 times its own dice.
   - Against today: A 8.4 to 19.8, B 8.5 to 21.3, always more than the dice. Likely cause: both sets share the same pad and drum.
2. **The Right build-up is flat in short windows.** Loudest 0.4 s rises 3.5 LU as asked (today 6.3). Loudest 0.1 s: A -17.3, -17.0, -16.9, -17.1, -16.3; B -16.9, -17.0, -17.7, -16.7, -16.5; today -16.9 to -12.5. In B, right-3 is below right-1. The bass (+35 dB A, +29 dB B under 250 Hz), length and number of bands do grow. This follows from the task's targets.
3. **Got-it has the loudest 50 ms of both sets:** -14.4 LUFS, today -20.7, right-5 -16.0 (A) and -16.4 (B). It is the softest over 0.4 s, as asked, but the sound lasts only 0.16 s. Also from the task's target; a lower one is a choice for the lead.
4. **Some sounds lean to one ear.** Got-it is one centred note, but the right ear is 3.1 dB (A) and 2.5 dB (B) stronger, 5 to 6 dB in its tail. right-1 A is 4.4 dB left, right-3 B 3.7 dB left. Today's got-it is mono.
5. **right-5 B: fast ripple in the low notes.** 60 to 500 Hz content goes up and down by 40% at about 74 Hz (today 16 to 26%, A 19 to 27%), plus 2 dB ripples at about 37 Hz from 1.66 to 2.21 s. Without the D1 note it drops to 17 to 25%. Mostly below what a small speaker plays.
6. **B's tone changes little over short notes.** Got-it, 2nd overtone against the note, 15 to 80 ms: B -9.1 to -9.9 dB, A -14.3 to -18.6. The two-stage decay hardly shows: Set finished falls 42, then 35 dB/s.
7. **right-5 A: the A5 at 0.255 s does not rise at its own pitch** (-1 dB; today +9, B +5), because the first A5 still rings. Its overtones do rise 6 dB.
8. **Numbers outside SETTINGS** in make-new-sounds.py: `2 * power` for small sounds, `9 * release`, 0.004 s knock attack, 12 and 14 kHz cuts, 24 overtones, 1.5 s limit for the long fade.

## Passed
- Format, lengths (exact), first and last samples 0, no cut tail (last 20 ms at -88 dB or less), no clipping. True peak -6.8 dB at most. DC 0.000001 at most.
- Loudness within 0.01 LU of target, spread 5.0; ffmpeg agrees within 0.2. Audible length within 9% of today's for the four voice-following sounds.
- Small speaker loses 2.1 LU at most, wrong 7.2 (A) and 5.2 (B), today 14.9. Mono loses 1.2 LU at most. Above 5 kHz 0.1% at most. Below 150 Hz 9.8% at most (right-5 A, limit 10).
- No click: outside note starts, content above 9 kHz stays 52 dB or more under the peak.
- Notes, order and times match the recipes and `rise()`. Every main note has a peak within 6 cents of its pitch (best of four window lengths). Tune notes start 1 to 7 ms after their written time (soft attack). right-5: hit at 0.68 s, last note at 1.19 s, each +1 to +3 ms.
- Wrong and the other chords: no slow beating (re-rise 0.6 dB at most in A and B, except point 5). Touch noise 31 dB or more under the sound; 5 to 12 kHz floor -77 dB or lower.
- Script: same bytes again in a copy, changes nothing without `--write`, plays nothing. The page script also gives the same page.
- Page, 390x844 from disk: 36 buttons, 52 high, 1.09 MB. All 48 sounds started match their label's WAV (error 40 dB or more under, no gain change). Runs in order, 1.5 s apart. New tap stops the rest. No autoplay, request, console error or sideways scroll, also at 200% text. Failure message shows.
- Git: only task 43 files differ from origin/brains-5-and-7.

## Could not be checked here
- How anything sounds, in the hand, on an iPhone speaker or on headphones.
- iPhone Safari: silent switch, AAC decoding, a call or lock during a sound (the button may stay marked until the next tap). By reading, nothing blocks it. The Files preview may not run scripts, so decide how Vince opens the page.
