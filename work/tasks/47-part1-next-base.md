# Task 47, part 1: a clean base with all finished logic

Branch `next-base`, from `brains-5-and-7`. Merged by the manager: `joined-logic`, `shorter-waits` (with `say-letters`) and `single-words`.
954 logic tests pass on Linux after the merges.

**Goal:** one branch that holds all finished logic, with the open items of `work/reports/40-joined.md` that need no answer from Vince solved, and with mistakes found by long random runs fixed at their cause.

**Spec:** engineering-spec 3.4, 3.8, 3.9, 4.2, 4.3, 7. D-41, D-42, D-108, D-132, D-150. **Pictures:** none. **No screen changes.**

## 1A. Open items
1. **A card stack that is used after an edit or Reset stats counts answers twice** (`40-review.md` "Fine", `37-review.md` 2 and 4, `38-review.md` 8). Solve it in `Logic` and `Store`, so that no order of calls by a screen can bring old answers, places or missed marks back. Idea, not an order: the store counts its edits and resets, a sitting remembers the count it began with, and a save from an older count is not taken over. The user may go on flipping: the next touch then begins a new sitting on the round as it is now. The same for a picked round and a question round that is still running when the stats are reset.
2. **Saving gets slower after months of study** (`38-tabs-logic.md`). Measure first: one answer and one swipe with 0, 500, 2,000 and 5,000 sessions of 15 answers. Then make it faster **without changing the saved format and without risking data**: every change is still on disk before the next line runs, written next to the old file and swapped. Idea: `sessions.json` is encoded again as a whole each time, while only the last record changed. If no safe way helps, write down the numbers and leave it.
3. **Tests to add:** flashcards through the card stack, Continue, See answers, peeling and Stats, and `StudyTab` fed by the real `SetList`.
4. **Notes to cards** (`37-all-logic.md`, "Open mistakes"): "i x R" and "a x b" must keep their letters, "ox:" next to "Ox: ..." gives a blank card too many, short words such as "dr" and "im" stay small at the start of a card. Only fixes that decide no question of Vince and break no sample. If two of these pull against each other, leave the smaller one and say so.
5. **Tidying:** `StatsWords.count` is `Int.counted`; `hasNewCardAhead` is `!isThrough` (a damaged position must stay safe); trimming a name in four places; the check done twice in `Store.swift`; the spacing in `CardPicker.repaired` gets a function with a name.

## 1B. The hunt
Long random runs over whole lives of the app: sessions of all four card types with and without a microphone, skips, taps, repeats, pauses for every cause, stem presses, leaving and closing the app at any moment (a new `Store` on the same folder), edits, deleting and moving sets, folders, drafts, swiping on Study, picked rounds, peeling, Reset stats, breaks, a clock and time zone that change, files that cannot be read or written. After every step check rules a user would notice, for example:
- every first try is in the sessions once, score, percent, bar and Set finished agree, practice changes none of them;
- a closed app loses at most the card that was open; Continue asks the card that was next and shows the same number as Study, the row and the stack;
- never the voice and the microphone together, nothing plays while paused, nothing stuck: from every state a user action or the clock leads on;
- the streak only from finished rounds, on the day they end; no old misses after Reset stats;
- never a crash, also with damaged files.

Each mistake: find the cause, write a small test that fails first, then fix the cause. Keep one random run in the test suite that takes a few seconds at most, and tell how many extra seeds were run.

## Done means
- Every test passes, no warnings, no test dropped or made weaker.
- A reviewer who wrote none of it has read it, and its list is dealt with.
- `work/reports/47-part1.md` is written.
