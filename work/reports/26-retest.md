# Task 26, retest of the fixes for Saving 2, 3 and 4

2026-12-25, `wt-recheck` at b620d64. Linux, logic only. Whole suite: **388 tests passed**, before and after the probes. Nothing changed or committed.

| Fix | Commit | Verdict |
| --- | --- | --- |
| Saving 2: a failed save takes its half file away | 156f0c1 | **pass** |
| Saving 3: the last answer saves its round as finished | 95fdda2 | **pass** |
| Saving 4: a cut-off reset never looks done | b620d64 | **pass** |

## Checks (all new probes pass)
| Check | Result |
| --- | --- |
| Old probes: saving 2 and 3 | now pass |
| Old probe: saving 4 | still fails, as expected. It puts `progress.json` back by hand in the old write order. Replaced by the next row |
| Reset, copy before every real write (with open round, finished round, picked round) | pass. The same probe fails on the old code |
| 600 kills: whole, missed and picked rounds; last card right, wrong, skipped; 1, 2 and 6 cards; one or two sittings; then Continue and Study again | pass: round finished, streak 1, no place left, difficulty and missed as uncut. 36 copies count the round twice (the known "asked again"). 18 picked copies lack the last miss (Saving 5, unchanged). Minutes: at most the 5 s of the card asked again |
| 300 random games with pause, leave app, back arrow, exit and Continue | pass: never finished while a new card is left, finished exactly once at the end |
| Exit, pause, leave app, skip during the last feedback | pass: one finished record, right minutes and difficulty |
| Old place with nothing left; deleted cards; practice waiting behind the last new card | pass |
| Failed save: error passed on, old file untouched, no `.new` left, next save works | pass |
| Real 2 MB disk: history does not fit, place does | pass: place saved. Fails on the old code |
| Real 2 MB disk, full at the last answer (0, 4, 8 KB free), then space again | pass: user told, no `.new` left, the next answer saves the finished round |
| Real 2 MB disk, full at reset (0, 4, 8, 40 KB free) | pass: never looks done with old misses left |
| All other old probes | unchanged, they still fail |

No fail, so there are no fail steps.

## Limits (not fails of these fixes)
1. **Nearly full disk at the last answer** (4 or 8 KB free): `progress.json` is saved and drops the place, `sessions.json` does not fit. If the app closes before the next save, the round is not finished and there is no Continue. Before the fixes the place stayed. This comes with fix 2 (the place now fits). Belongs to Saving 7, question for Vince.
2. **Only `progress.json` cannot be saved during a reset:** numbers show zero, old misses stay. The user is told. The old code does the same.
3. **For module 9:** any save with no new card left now closes the sitting, also "left" and "paused". Flipping back after the end, in the same sitting, would not be saved (by reading).
4. Killed between the two files at the last card and continued the next day: both days count for the streak (by reading).
5. All remaining cards deleted: the place stays and the record is unfinished, as before.

## Not run, and one slip of mine
- Not run: Xcode, Simulator, a real iPhone disk, killing the process by signal (folder copies stand for it). Not testable here: a locked phone or empty battery.
- **Slip:** my first disk run did not see the small test disk (Swift runs in its own root). The probe filled this cloud machine's real disk until it was full, several times, during one run of about 8 minutes. The probe removed its filler each time. The disk is at 20% now. Anything else running on this machine then may have failed with "no space". The results above come from the corrected run on the 2 MB disk.
