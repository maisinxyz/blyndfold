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

## Details of part b
Use the real engine, matcher, picker, keeper and store, as in `WholeFlashcardSetTests`. Do not repeat a test that is there already.
1. **Streak:** a round with flashcards counts when it is finished, whatever the score: all Not quite, all tapped, Knew it and Missed it. A round that is left does not.
2. **Midnight:** the last card is a flashcard. The day is that of the last answer, for a round that starts at 23:59 and one that is continued the next day.
3. **Last card:** answer and end are one write. Close the app right after a spoken, a wrong, a tapped, a skipped and a Knew it answer, and while the voice still reads the other side. The next start knows the round as finished, once.
4. **Only the missed ones:** a flashcard that was Not quite, tapped or skipped is missed, a right one is not. Then a round of only those.
5. **Continue:** the same card with the same side up.
6. **Editing in the middle of a round,** through `Store.save(draft)` and `Store.deleteSet`: new meaning, another type both ways, the card on top deleted, all cards left deleted, the set deleted. Known: "Continue, question 2 of 2" can show a wrong total after a change of type (`27-flashcards.md`, "Known and left"). It can happen now, so settle it if it needs little code.
7. `RandomRunTests`: flashcards that can be asked, with a fake microphone and matcher: right, wrong, "um", silence, tap, no microphone, finished, cut off, failed, late reports. The model checks them as strictly as the other cards.

## Details of part e
1. **Third hard card** (`26-rules.md`, F3): `repaired` gets the difficulty and spaces the waiting cards. A set in its own order stays in its order.
2. **`sets.json` not opened once** (`26-saving.md`, 6) [P]: in a run where the sets could not be opened, `progress.json` is not written either, because its places belong to sets the app cannot see. The user is told, as for any file that is not opened. Reset stats still works. Look too at what else could be damaged in such a run: folders, drafts, the set on Study.
3. **"Start, 1 cards"**: one card everywhere a number of cards or sets is said.

## Part d: left as it is
Mistake 5 is Vince's question 6 and mistake 6 is his question 7. Every small fix would answer them for him. A list of known names such as "Country" only helps for the names in the list, and drops a row without a word when it is wrong. Listing the row as skipped says that nothing came of it, while there is a card.
