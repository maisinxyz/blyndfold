# Task 28, review: notes to cards (and a quick look at the rest)

Read on `sets-logic` at 11f2098. The list was made before reading `28-plan.md`. **Ran** = seen by running it on Linux with `PlainNoteLanguage`; **read** = from the code only. Lost minus signs were left out, another agent has those. Not looked at: Apple's NaturalLanguage, the screens, a real phone. The full suite was not run again.

**Verdict: notes to cards fails.** Sets, folders, saving and deleting: one real point (12), one to measure (18).

## A. Cards that teach something wrong

1. **Multiplication signs vanish.** `NoteLines.swift:63-64`. Ran.
   `Factorial of 4: 4*3*2*1` gives "432*1". `l*w*h` gives "Lwh". `5**2` gives "52".
   Fix: take `*` and `**` off only when no letter or number touches them on the outside.

2. **"False" for a statement that is true, and a wrong answer that is right.** `WrongAnswers.swift:27, 70`. Ran.
   - "Paris is a big city in Europe. Rome is the capital of Italy." gives "Rome is a big city in Europe" = **false**.
   - "Sodium is a metal that reacts with water. Potassium is a soft silvery metal." gives "Potassium is a metal that reacts with water" = **false**.
   - `Viruses: not alive`, `Rocks: hard mineral things` gives "Rocks: not alive" = **false**. The check on "not" is skipped for labels and only looks at the first word ("generally not alive at all" passes too).
   - `Enzymes: proteins`, `Antibodies: Y-shaped molecules in blood` gives "Antibodies: proteins" = **false**, and asks "Proteins": Enzymes or Antibodies.
   Fix, two steps: (a) in `isSpecific`, look for a negative word anywhere, and before the line that lets labels through. (b) A meaning that starts with "a" or "an" names a kind, not one thing: use it only for a flashcard. (b) makes more flashcards, and one-word labels stay a risk because a vocabulary list looks the same. **Ask Vince** about (b).

3. **The same number written in another way counts as another answer.** `WrongAnswers.swift:64-66`, `Fact.swift:28`. Ran.
   `Boiling point of water: 100 °C`, `Steam point: 100°C` gives "Boiling point of water: 100°C" = **false**. Also "has two lungs" / "has 2 lungs", and "1914-1918" / "1914 – 1918".
   Fix: before comparing, split a number from its unit, make all dashes one kind without spaces, take the comma out of 1,000, and turn "one" to "ten" into digits.

4. **Three spaces inside a sentence cut it into two columns.** `NoteLines.swift:80-91`. Ran.
   `Osmosis is the movement   of water` gives "Osmosis is the movement" = "Of water". `Paris is the capital of France.   Rome is the capital of Italy.` gives one card with Rome's sentence as the meaning of Paris'. Text copied from a PDF has such gaps.
   Fix: split on spaces only if the first part has no link and no end mark in it. A tab may still split.

5. **Tables with more than two columns take the wrong column.** `FactFinder.swift:34`. Ran.
   `1 | Osmosis | movement of water` gives "1" = "Osmosis". `ubiquitous | adj | found everywhere` gives "Ubiquitous" = "Adj". Also with a row of column names (Word, Type, Meaning). The real meaning is gone and is not listed as skipped, on purpose according to the comment.
   Fix: drop a first column of only numbers. Use the column names when they are there. With three columns and no names, list the row as skipped.

6. **Capitals change symbols.** `Fact.swift:65`, used in `QuestionMaker.swift:24, 46, 62, 68`. Ran.
   `bb: blue eyes` gives "Bb", which is another genotype. `m/s` gives "M/s", `kg` gives "Kg", and `m: metre` and `M: mega` both show "M".
   Fix: leave the first word alone when it is short or holds a sign, with the limit in the settings.

7. **Half a thought becomes a term.** `SentenceReader.swift:43`, `NoteWords.swift:9`. Ran.
   "No insects are mammals" gives "No insects" = "Mammals". "Newton said that gravity is a force" gives "Newton said that gravity". "Arteries carry blood away and veins are thin" gives "Arteries carry blood away and veins". "Another cause was nationalism" gives "Another cause".
   Fix: add no, few, all, every, another, only and the like to `opening`; refuse a term with "that" in it. The "and" case cannot be solved safely by rules: name it in the report.

8. **Smaller wrong cards.** Ran.
   - `Permutations of n things: n!` gives "N" (`NoteWords.swift:78`). Keep "!" after a number or a single letter.
   - `+1: charge of a proton` gives "1", `>90: obtuse angle` gives "90", `-ase: ending of enzymes` gives "Ase" (`NoteLines.swift:17`). Ask for a space behind `+`, `>` and `-` when a number or letter follows. The test that takes "-Osmosis" as a bullet then has to be decided again.
   - "The top speed is max. 100 km/h." gives "The top speed" = "Max" (`PlainNoteLanguage.swift:6`). Add max, min, avg, est, temp to `beforeNumber`. NaturalLanguage may differ.
   - `What is osmosis?` with `Diffusion is the spreading of particles.` right below takes that line as its answer (`FactFinder.swift:92`). Leave a line that is a full fact about another term alone.

## B. Notes that vanish silently

9. **Lines that look like a chapter.** `LineShapes.swift:7, 9`, `FactFinder.swift:22`. Ran: no card, not listed.
   `CH4: methane` and `CH3 - methyl group` ("ch" plus a number), `Bank notes: paper money`, `Topic 1: Osmosis is the movement of water`.
   Also markdown headings with a fact in them, `# Osmosis: movement of water` (`NoteLines.swift:35`), and a fact above a line of `====` (`NoteLines.swift:29`).
   Fix: "ch" needs a dot or a space. "notes" only for a subject at the start of the notes. Read what stands behind the colon as a fact, and list it as skipped if it is none.

10. **Short sentences between blank lines.** `FactFinder.swift:67`, `LineShapes.swift:26`. Ran.
    "Water boils at 100 °C", "WW2 ended in 1945", "The heart has four chambers", each with a blank line around it: all taken for titles, no card, not listed. Only the last line of the notes is listed.
    Fix: it is a title only when the next line belongs to the same block. Else list it.

## C. Whole kinds of notes that give nothing

11. Listed as skipped, so not silent, but common. Ran.
    - `der Hund = the dog`, `velocity = distance / time`, `osmosis -> water moving`. 3.8 does not name "=" or an arrow. Task 31 asks to check "=".
    - A term with its meaning on the next line, without a colon. The term itself is dropped without being listed.
    - `1. What is the capital of France?` with `- Paris` below: two help cards, and the answers are listed as skipped. `isUnder` needs a deeper indent when both lines have a bullet.
    - `He: helium`, `he: él`, `you: tú`: a label should not be refused for being a pointing word.
    Fix: add " = " and arrows to the label marks (**ask Vince**, 3.8 lists the forms), let a plain bullet stand under a numbered question, skip the pointing check in `labelFact`.

12. **A set with genotypes can never be saved.** `DraftEditing.swift:103`. Ran for the state.
    Multiple choice with "Tt", "TT", "tt": two fields count as not filled, so Save waits for ever. The plan chose "ignoring case"; the specs do not say it.
    Fix: compare with capitals. `MadeCardCheck` has the same rule for cards of the model.

## D. Time

13. **Long text without full stops: twice the text, about four times the time.** `SentenceReader.swift:15`. Ran, debug build.
    1,250 words 0.24 s, 2,500 words 1.1 s, 5,000 words 4.0 s. 10,000 would be about 16 s (worked out, not run). Every "is" copies and reads the whole text before and behind it. Back does not work in the meantime, because `checkCancellation` is only called for each line. The speed test uses "loose words here", which has no "is" in it.
    Fix: skip a link when more than `termLetters` stand before it (for "called": more than `meaningLetters`), before copying. Add this text to the speed test.

14. **Two terms that come back all the time**, such as a dialogue "Romeo: ...", "Juliet: ...". `WrongAnswers.swift:21, 30, 61`. Ran: 250 lines 0.19 s, 500 lines 0.75 s, 1,000 lines 2.3 s. Every meaning of a term is compared again for each candidate. Rare. Fix: one limit in the settings for the meanings compared per term.

    Lines of only `>` or `[` also grow too fast (4,000 signs 0.7 s). Nobody types that: leave it.

## E. Tests, numbers, comments

15. **The sample notes miss all of this.** 565 tests pass (says `28-status.md`, not run again here) and every example above still goes wrong. Add one note for each of: signs in formulas, genotypes and units, three columns, PDF gaps, facts between blank lines, CH4, "a kind of" facts, negatives in a label.
16. **The model path loses cards that need help.** `MadeCardCheck.swift:31`. Ran: a flashcard with a blank answer is thrown away, so a model can never give a card for "Needs your help", and dropped cards are not in `skipped`. A made-up true or false statement does pass; the comment only says that right or wrong cannot be seen. Waits for T-10, but note it there.
17. **Numbers outside the settings.** Read. `WrappedLines.swift:30` (at least half, twice), `NoteLines.swift:49` (a tab is 4), `NoteWords.swift:44` (plural s only over 3 letters). `sameBelow = 0.3` was tuned on shared letters; Apple's distance has another scale, so the Mac must tune it again. In the plain version "Huge: very large" and "Enormous: extremely big" count as different.
18. **Every key press writes all drafts and waits for the disk, on the main thread.** `Store+Drafts.swift:15`, `JSONFile.swift`. Ran on Linux: 200 cards and 10,000 words, twice in the draft, take 3 ms each time. Measure it on the iPhone 13. If typing stutters, wait a moment after the last key.

## F. What Vince could not explain in one minute
- `FactFinder`: `isAboveList`, `onlyPoint`, `onlyPlainLine`, `answerBelow` and `isTitle` each decide what the next line is, with other conditions. Put the choice in one small table in a comment.
- `WrappedLines.unwrapped`: two "at least half" rules. One worked example in the comment would do.

## The merge and the rest
Nothing broken found. `goBack`, `usedPrevious`, `isCorrecting`, `corrected` and `practiceEar` are gone from the app; the names in `RoundAndSavingTests.swift:232-242` are for loading old files and belong there. No unneeded code found. Thread safety: the memory of `PlainNoteLanguage` is locked and the maker shares nothing else. Damaged files: read only, no crash found.

## Fix first
1, 9, 10, 6, 2a, 3, 4, 5, 13. Then 7, 8, 12. Ask Vince: 2b and "=" (11).
