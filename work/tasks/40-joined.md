# Task 40: join the finished logic

Branches `voiceover-fix` (from `brains-5-and-7`) and `joined-logic` (from `voiceover-fix`). Cloud, Linux. One helper at a time.

| Part | What | Who |
| --- | --- | --- |
| A | `voiceover-fix`: point 1 (Should) and small points 2 and 8 of `39-read-rest.md` | coder |
| B1 | Merge `all-logic`, then `tabs-logic`. Fixes and tests of all sides stay; `brains-5-and-7` and the specs win | lead |
| B2 | "0 of 3 done" after an edit, see below | coder |
| B3 | `FolderStats` uses `SetLookup` | coder |
| B4 | One review of the merge and of B2 and B3 only | reviewer |

## B2
First open mistake of `38-tabs-logic.md`: the whole set was swiped or answered up to its last open card, an edit takes that card out, and the row says "0 of 3 done". Expected: "3 of 3 done". The tried fix is in `38-review.md`, point 2: in `Logic/ProgressCleaning.swift`, `remove` still calls `end(place.answers)`, but keeps a whole-set place with `position > 0`, with empty answers.

The trap: `SessionKeeper+Progress.swift` (`saveProgress`, from `all-logic`) takes "there is no place" as the sign that a round that is still played was ended by an edit, so that its answers count once. A place that is kept breaks that sign. Both must hold: the row says 3 of 3, and the difficulty counts once.

## Done
Failing test first, the whole suite passes, only `Logic/`, `Store/` and `LogicTests/` touched. Report: `work/reports/40-joined.md`.
