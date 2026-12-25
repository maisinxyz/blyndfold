# Task 40: the finished logic on one branch

December 25, 2026. Cloud, Linux, one helper at a time. Nothing went to `main` or to `brains-5-and-7`.

## In short
- **`joined-logic`** holds the rules of modules 5, 6, 7, 9, 10 and 12 together. There is nothing new to see on the iPhone.
- **`voiceover-fix`** holds only a small VoiceOver fix for modules 5 and 7. It is in `joined-logic` too.
- **All 891 logic tests pass** on Linux, no warnings. **The app was not built:** there is no Xcode here.
- One review of the merge and the changes: nothing must be fixed (`40-review.md`).

## What changed
| Part | Now |
| --- | --- |
| VoiceOver (`39-read-rest.md`, 1, 2, 8) | It should stay silent after Skip and the page buttons, except those that leave. The hint of the head says "Double tap and hold, then drag ...". The voice model cannot load twice at once |
| Edit takes out the last open card | "3 of 3 done", was "0 of 3 done". The answers still count once, also while the round is played |
| `FolderStats` | Uses `SetLookup`, does the same as before |
| Found by the review | In a run where the sets cannot be opened, choosing a set no longer overwrites the set on Study |

## How the merges were solved
1. **`all-logic`:** only `work/ai-log.md`. All lines kept.
2. **`tabs-logic`:** three files, and two things git could not see.
   - `SessionEngineStartAndEnd`: the shared start of a round from `tabs-logic`. It now also passes the difficulty, which `all-logic` needs to keep hard cards apart.
   - `SessionKeeper+Progress`: both rules kept. Together they lost the place when a set was only swiped, so now the first swipe opens the round.
   - `RandomRunTests`: the stricter side. Both known mistakes it left out are fixed, so it checks them now. It plays 14 seeds instead of 10, because with 10 two things did not come up often enough.
   - Two tests used a flashcard as "cannot be asked". They now use a card without wrong answers.

## Tests
- Swift 6.1.3 in Docker. `Loudness.swift` ran with a stand-in for Apple's Accelerate, not committed. `printCards` is a tool and is skipped.
- 500 more random seeds after the second merge, before the later fixes: no broken rule.
- **Not run:** Xcode, Simulator, iPhone, VoiceOver, sound, microphone, Apple's word list and model, the real Accelerate.

## Open mistakes
- **New, for module 9:** a card stack that is still used after an edit counts answers twice. Study must make a new one after every edit.
- **New, for module 8:** `QuestionView` cannot show a flashcard yet, and the start page still says they are left out. No set has one today. This must be built before New set (module 10).
- **Tests to add:** flashcards through the card stack and See answers, and `StudyTab` with the real `SetList`. Both worked in a try.
- **Tidying:** `StatsWords.count` is the same as `Int.counted`, `hasNewCardAhead` the same as `!isThrough`.
- **Known, all still open:** the lists in `37-all-logic.md`, and saving that gets slower after months of study (`38-tabs-logic.md`).

## What the Mac must do
1. **Modules 5 and 7:** merge `voiceover-fix` into `brains-5-and-7` and build it. Then the steps in `work/handoff.md`, and Vince's test, with VoiceOver on for Skip and Keep going.
2. **After his OK:** build `joined-logic` without warnings, and run plain `swift test` in `LogicTests`.
3. **Module 6:** the list in `27-flashcards.md`. Show `shownSide`, not `card.prompt`.
4. **Module 8:** the question screens, with the flashcard part.
5. **Module 9:** steps 2 to 8 in `38-tabs-logic.md`. Step 1 is done here.
6. **Modules 10 and 12:** the list in `28-sets.md`. `deleteFolder` can say no, so the screen must tell the user.

## All open questions for Vince
Nothing waits for them today. Each says what is built now.

**Module 6, flashcards**
1. Should short terms be stricter? Built: "meiosis" counts as right for Mitosis.
2. May opposites such as hot and cold count as the same? Built: they may, and the Mac must measure it first.
3. Should "I'm not sure" be left out of an answer? Built: "I'm not sure, osmosis" is Not quite.
4. Should "carbon dioxide" count for CO2? Built: Not quite.
5. Is a tap after you started to speak the end of your answer? Built: yes, what you said is checked.
6. Does an extra number make an answer wrong? Built: yes, Not quite.
7. What if the microphone breaks? Built: that card goes on with Knew it and Missed it, no pause.
8. When does iOS ask for the microphone? Built: before the first flashcard.

**Module 8, question screens**

9. Lower the 60% rule or change picture 51? Built: the rule says Not quite where the picture shows Right.

**Module 9, the tabs**

10. Should skipped cards count as wrong in Top sets? Built: "9 questions, 6 right, 1 wrong", and the 2 skipped show nowhere.
11. Should Study again, after only the missed cards, start the whole set anew? Built: it goes on where the whole set was left.
12. May Study say "Card 1 of 2" while the card stack says "Card 3 of 5"? Built: yes, with an open round of only the missed cards, until one swipe.
13. Does swiping one card open the round? Built: yes, so Start no longer asks "only the missed?"; turning a card does not.
14. Is there no way back in the card stack? Built: no way back.
15. When does See answers show a peeled answer as looked at? Built: only when the page is opened again.
16. What happens when the break ends during a question? Built: nothing, the timer only says it is over.
17. Do the credits also go in About? Built: no, as in the ui-spec; the engineering spec says yes.
18. May the field `breakTotal` go into engineering-spec 4.3? Built: it is saved, but not in the spec.

**Module 10, New set and Edit set**

19. Does a card added to a finished set count as done? Built: "4 of 4 done" after a round played to its end, but "3 of 4 done" after a round that an edit ended.
20. When the sets cannot be opened for one run, what counts? Built: the streak and Stats do, missed cards do not.

**Module 12, notes to cards**

21. Is "Charge of an electron - 1" minus one? Built: just 1.
22. Is "=" a link between a word and its meaning? Built: yes.
23. Are arrows ("casa -> house") links too? Built: no, the line is listed as skipped.
24. Are more flashcards fine in exchange for fairer questions? Built: yes.
25. May one-word meanings ("Enzymes: proteins") be used in questions? Built: yes.
26. Is the first row of a table without a line under it a card? Built: yes.
27. Should columns that are not used be listed? Built: no.
28. Should a side that ends in "?" always show first? Built: no, a random side, so the voice can read "206" and want the question.

**Module 14, camera (and 15, AirPods)**

29. Do the 8 seconds run while a flashcard listens and the camera is off? Built: yes.
30. Should Answer with get "Automatic"? Built: no, so once a mode is chosen there is no way back to best available.

## [P], decided in this run
- After an edit ended a round, the place of that round is kept, only for the row.
- The mistakes and tests above that only a later module can reach are listed, not built.
