# Task 37: flashcards and sets together, and what was still open

Branch `all-logic`, from `brains-5-and-7`. Pure logic and tests, no screens. Cloud, Linux. One helper at a time.

| Part | What | Who | Done when |
| --- | --- | --- | --- |
| a | Merge `module-6-logic`, then `sets-logic`. On a conflict `brains-5-and-7` and the specs win, fixes and tests of all sides stay | lead | the whole suite passes after each merge, pushed |
| b | Flashcards against the newest rules: streak, a round over midnight, saving at the last card, only the missed ones, Continue, a card edited or deleted in the middle of a round. The random runs play flashcards too | coder writes the tests | tests are there, a mistake they find is fixed |
| c | Symbols such as "ma", "kg", "bb" keep their letters in notes to cards | checker | `work/reports/37-symbols.md` |
| d | `28-sets.md` mistakes 5 (table without a line under its names) and 6 (unused columns are not listed), if the smallest fix is clearly right | coder | failing test first |
| e | From `26-cloud-check.md`: a third hard card after the top card was deleted; `sets.json` that cannot be opened once; "Start, 1 cards" | coder | failing test first |
| f | One check of b, d and e by a checker who wrote none of it, one review | checker, reviewer | findings solved or listed |

**May touch:** `Logic/`, `Store/`, `LogicTests/`, `work/`. Not `App/`, `Output/`, `Screens/`, except where a merge needs it.
**Left alone:** the other open mistakes of `28-sets.md`, the open points of the speech matcher, and every question for Vince in the two reports.
**Report:** `work/reports/37-all-logic.md`.
