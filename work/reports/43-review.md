# Task 43 review, round 2: new sounds and listening page

All 22 files measured again with own code (own loudness meter, ffmpeg as second meter). Nothing was played. No judgement of how it sounds.

## Must-fix
None. Every number in the task, with the round 2 targets, is met.

## Optional, most important first
1. **Wrong: A and B came closer, 6.3 (round 1: 9.3).** RMS dB over 1/3-octave x 20 ms cells, loudness matched. One set with other dice differs from itself by 3.5 on average, 6.1 at most. Every other sound is at least 1.4 times its own largest difference; this one is level with it. Average pitch of the energy at 20 to 100 ms: A 356 Hz, B 371 Hz (round 1 B: 406).
2. **B right-1 and right-2 are ended by the fade, not by the note.** When the last 0.12 s starts, B right-1 is only 23 dB under its peak and right-2 29 dB (today 43 and 49, A 35 and 43). B right-1 stays between -18 and -23 dB for 0.14 s, then drops about 45 dB in 0.1 s. The fade is smooth: no step or click, last 20 ms at -77 and -75 dB. A shorter hold on the ringing chord would let it die away first.
3. **Wrong is louder than right-1 to right-4 in the loudest 0.1 s:** -15.9 (A) and -15.8 (B) against -18.9 to -16.7. Today it is louder than right-1 and right-2 only. Follows from the task's targets.
4. **right-5 A now has the low ripple B had.** 60 to 500 Hz content moves 28 to 37% at about 73 Hz (round 1: 19 to 27%, today 16 to 26%). Without D1, as in B, it is 17 to 22%. B is now 13 to 22%.
5. **Pause B swings between the ears,** though the whole file is even: left 10 dB stronger at 0.05 to 0.10 s, right 6 to 10 dB stronger from 0.15 s. A leans at most 3.4 dB, today is mono. B right-1 ends 7 dB to the left.
6. **right-5 B: the low D2 starts under the body knock.** For the first 0.06 s the 88 Hz knock is 7 to 8 dB above D2 (73 Hz). The D3 above it is clear.
7. **Code.** `make()` now holds the restrike, pedal and both kinds of held note and thud: the hardest part to explain in one minute. Still outside SETTINGS: 9 s for "no hand", `* 8` thud length, 0.003 s shortest string attack.

## Round 1 findings now
| Finding | Now |
| --- | --- |
| A and B close in Right | Solved: 11.8, 10.3, 11.0, 10.1, 7.5 (other dice at most 5.5, 4.8, 5.4, 4.0, 5.2). Small sounds 9.5 to 11.1, Set finished 11.0. Against today: A 8.8 to 19.8, B 7.5 to 20.6 |
| Flat build-up, 0.1 s | Solved. A -18.9, -18.0, -17.4, -16.7, -15.7. B -19.1, -18.2, -17.4, -16.8, -16.0. Smallest step 0.6. Also rises at every step over 0.05 and 0.2 s |
| Got-it loudest 50 ms | Solved: -16.9 (A), -16.6 (B), was -14.4 |
| Lean to one ear | Solved over the whole file: 0.0 dB for all 22. See 5 for inside a file |
| Ripple right-5 B | Solved. See 4 for A |
| B's tone hardly changes | Solved for short notes: got-it 2nd overtone -8.9 to -13.8 dB. Set finished falls 65, then 22 dB/s, so two stages show, but its 2nd overtone stays at -10 dB |
| A5 at 0.255 s, right-5 A | Better: rises 3 dB (was -1), B 10, today 9 |
| Numbers outside SETTINGS | Mostly solved, see 7 |

## Passed
- Format, exact lengths, first and last samples 0, no clipping, true peak -6.8 dB at most, DC 0.000001 at most. Loudness within 0.01 LU, spread 7.5; ffmpeg within 0.2. Audible length within 7% of today for the four voice-following sounds.
- No click: outside note starts, content above 9 kHz is 48 dB or more under the peak (today's worst 38).
- right-5 restruck notes: the old note falls 2 to 8 dB just before the new one, with no burst above 5 kHz and total dips of 3.0 dB at most (today 2.8). Hit at 0.68 s (+1 to +3 ms), last note at 1.19 s (+2 ms).
- Small speaker loses 2.1 LU at most, wrong 7.0 (A) and 6.1 (B). Mono 1.4 at most. Above 5 kHz 0.12%, below 150 Hz 8.6% at most.
- Every main note within 6 cents (best of four window lengths), right order; tune notes 1 to 6 ms after their written time. No slow beating (re-rise 0.8 dB at most). Touch noise 30 dB or more under the sound, 5 to 12 kHz floor -74 dB or lower.
- Both scripts give the same bytes again. No change without `--write`, nothing played. Only task 43 files differ from origin/brains-5-and-7.
- Page, 390x844 from disk: 36 buttons, 52 high, 1.09 MB. All 48 sounds started match their label's WAV (error 40 dB or more under). Runs in order, 1.5 s apart; a new tap stops the rest. No autoplay, request, console error or sideways scroll. Failure message shows.

## Could not be checked here
How anything sounds, on any speaker or headphones. iPhone Safari: silent switch, AAC, a call or lock during a sound. The Files preview may not run the page's script, so decide how Vince opens it.
