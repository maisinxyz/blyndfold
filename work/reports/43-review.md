# Task 43 review, round 3 (last): new sounds and listening page

Measured with own code (own loudness meter, ffmpeg as second meter). The six changed sounds were measured again; the other 16 are byte equal to round 2 (313ad0e), so their round 2 numbers stand. Nothing was played. No judgement of how it sounds.

## Must-fix
None. Every number in the task is met and no defect was found.

## Optional, most important first
1. **Both right-5 now leave out today's lowest note, D1.** The task says "same notes as today", so tell Vince and log it. It removes the ripple (below), and a small speaker plays almost nothing that low.
2. **Wrong B: the lower note is now the weaker one.** C4 is 6 dB under E4 at 20 to 100 ms (today 4 dB above, rounds 1 and 2 level). Both notes are there and in tune.
3. **Wrong starts slower than the task's "about 3 to 12 ms":** the attack is set to 20 ms in both sets. At 10 ms it is 14 (A) and 17 dB (B) under its peak, today 4. Fits "gentle", but it is a change to log.
4. **Wrong A is close to its small speaker limit:** it loses 7.7 LU, limit 8 (B 4.8, today 14.9).
5. **right-5 B: the low D2 starts under the body knock** (unchanged). For the first 0.06 s the 88 Hz knock is 7 to 8 dB above D2; the D3 above it is clear.
6. **Code.** `make()` is still the hardest part to explain in one minute. Outside SETTINGS: 9 s for "no hand", `* 8` thud length, 0.003 s shortest string attack.

## Round 2 findings now
| Finding | Now |
| --- | --- |
| Wrong: A and B too close | Solved: 9.2 (was 6.3). One set with other dice differs from itself by at most 5.9 |
| B right-1, right-2 ended by the fade | Solved: 55 and 47 dB under the peak when the fade starts (were 23 and 29; today 43 and 49). B right-1 now ends at 0.36 s, today 0.42 |
| Wrong louder than right-1 to right-4, 0.1 s | Mostly solved: -18.3 (A), -18.2 (B). Only right-1 is softer, by 0.6 to 0.7 |
| Ripple in right-5 A at about 73 Hz | Solved: 10 to 15% (was 28 to 37; today 16 to 26). B 13 to 22% |
| Pause B swings between the ears | Solved: at most 2.2 dB (was 10). B right-1 no longer ends to the left (1 dB, was 7) |

**A against B** (RMS dB over 1/3-octave x 20 ms cells, loudness matched; in brackets the most one set differs from itself): right-1 to 5: 10.6, 7.9, 11.0, 10.1, 7.3 (5.5, 4.8, 5.4, 4.0, 5.2). Other sounds 9.2 to 11.1. Every sound is at least 1.4 times its own largest difference. Against today: A 8.8 to 19.8, B 7.5 to 20.7.

**Build-up, loudest 0.1 s:** A -18.9, -18.0, -17.4, -16.7, -16.0. B -18.9, -18.2, -17.4, -16.8, -16.0. Smallest step 0.6 (asked 0.5).

## Passed
- Format, exact lengths, first and last samples 0, no clipping, true peak -6.8 dB at most, DC 0.000001 at most. Ears even over the whole file, 0.0 dB.
- Loudness within 0.01 LU of target, spread 7.5; ffmpeg within 0.3. Audible length within 7% of today for the four voice-following sounds.
- No click or cut tail: outside note starts, content above 9 kHz is 48 dB or more under the peak (today's worst 38). In right-5 no burst or step where an old note is stopped. Hit at 0.68 s and last note at 1.19 s, each within 3 ms.
- Small speaker loses 2.1 LU at most apart from wrong. Mono 1.2 at most. Above 5 kHz 0.12%, below 150 Hz 8.0% at most.
- Right notes in the right order, each within 6 cents (best of four window lengths). No slow beating (re-rise 0.7 dB at most). Noise floor at 5 to 12 kHz -74 dB or lower.
- Both scripts give the same bytes again. No change without `--write`, nothing played. Only task 43 files differ from origin/brains-5-and-7.
- Page, 390x844 from disk: 36 buttons, 52 high, 1.09 MB. All 48 sounds started match their label's WAV (error 40 dB or more under). Runs in order, 1.5 s apart; a new tap stops the rest. No autoplay, request, console error or sideways scroll. Failure message shows.

## Could not be checked here
How anything sounds, on any speaker or headphones. iPhone Safari: silent switch, AAC, a call or lock during a sound. The Files preview may not run the page's script, so decide how Vince opens it.
