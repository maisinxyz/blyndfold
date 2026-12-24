# Task 31, cloud: finish tasks 26, 27 and 28

The three cloud runs of 2026-12-24 stopped at 21:51 UTC, at Vince's usage limit. Their pushed commits are good. What was not pushed is lost: the check and review reports of 27 and 28, and the parts of 26 on random runs and on days. Each run finishes one part on its own branch. The rules of the old task file still hold, except where this file says something else.

## For all three
1. **First bring the branch up to date:** merge `origin/brains-5-and-7` into it. The app has changed since (tasks 29 and 30): **there is no way back to an answered question any more**, practice plays in both ears, and `goBack`, `usedPrevious`, `isCorrecting`, `corrected` and `practiceEar` are gone. Where the two disagree, `brains-5-and-7` and the specs win. Remove what the branch still has for the old rule, also in its tests and comments. A test of a removed rule is deleted, not bent. Then run the whole suite before anything else.
2. **Save early.** The usage limit is shared by all runs and can come at any moment. Push after every finished part. A check or review report is pushed the moment it exists, before its points are fixed. Keep `work/reports/<task>-status.md` with what is finished, what is running and what comes next, so another run can take over. Delete it at the end.
3. Up to 10 subagents are allowed, but use as few as the work needs, usually 2 to 4. Finish instead of widening: no new parts.
4. The old notes on what task 25 changes on the Mac no longer hold. Tasks 25, 29 and 30 are merged.

## A. Task 26, branch `cloud-check-5-7`
The part reports `26-tables`, `26-rules`, `26-saving`, `26-words` and `26-review` are there.
1. Repeat every finding on the new code: still there, gone with Previous question, or changed. Two likely go: "after a correction, Stats and the missed list disagree" and "a correction can change an older round".
2. The two lost parts, small: long random runs with a fixed seed (off by default, a short one in the suite), and days (midnight, clock changes, time zones, calendars, 5,000 sessions measured). Random runs on Linux grew slower during one long process: use several short processes.
3. **New, replaces "fix nothing":** after the report is pushed, a coder fixes the findings that are plain mistakes against the specs in `Logic/` and `Store/`, smallest change, failing test first, one commit each. Not fixed but listed: what needs Vince, what only a later module can meet, and what costs more code than the mistake is worth. A checker who did not write them retests.
4. `work/reports/26-cloud-check.md`: one page. Short summary, table of findings (what, weight, fixed or why not), questions for Vince, what was not run.

## B. Task 27, branch `module-6-logic`
Engine, matcher and whole-round tests are there, 460 tests passed. The second check failed on the matcher only.
1. The merge has conflicts in `SessionEngineAnswer`, `SessionEngineQuestion`, `SessionEngineSettings` and `SessionEngineRoundTests`. While a flashcard listens, a turn left does nothing.
2. Known from the log, repeat and fix: "second" is taken for the number 2 and the other way round ("Distance in 2 seconds" accepts "distance in one second", "Distance per second" accepts "distance per 2"), and "one thousandth" accepts "one". Look for fixes of the first round that are only partly done.
3. One full check and one review of the matcher and the flashcard states, fix, retest. "CO2" against "carbon dioxide" is a question for Vince.
4. `work/reports/27-flashcards.md` as task 27 asks.

## C. Task 28, branch `sets-logic`
Drafts, saving, folders and notes to cards are there, 567 tests passed. The first check and the review failed on notes to cards only. Sets, folders, saving and deleting looked sound.
1. Known from the log, repeat and fix first: **minus signs are lost, so cards teach wrong answers** ("Absolute zero: -273 °C", "Charge of an electron: -1"). `withoutEndMarks` in `NoteWords.swift`.
2. The other points of both reports are lost. One new full check of notes to cards: signs, units, negatives ("Absolutely not"), decimals, vocabulary lists with "=", long texts without full stops (time grows too fast?), and the time to keep a draft at each key press with 200 cards and long notes. One review. Fix, retest.
3. A test of speed measures the best of three.
4. `work/reports/28-sets.md` as task 28 asks, with the 40 sample cards.
