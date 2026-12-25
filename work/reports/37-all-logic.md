# Task 37: flashcards and sets together

December 25, 2026. Branch `all-logic`, from `brains-5-and-7`. Linux, cloud. Nothing went to `main`.

## In short
- Spoken flashcards (module 6) and sets, folders and notes to cards (modules 10 and 12) are now on **one branch**, with modules 5 and 7. Logic only: there is nothing to see on your iPhone yet.
- **All 757 logic tests pass**, no warnings.
- Flashcards follow the newest rules. The tests found 2 mistakes there, both fixed. 8 more were fixed in sets, saving and notes.
- **The app itself was not built.** There is no Xcode here. That is the first thing for the Mac.

## Merged
| Branch | Conflict | Solved |
| --- | --- | --- |
| `module-6-logic` | `SessionEngineAnswer.swift`: the comment of `record` | The words of `brains-5-and-7`. The function is no longer private, because flashcards use it |
| | `RandomRunTests` did not know the listening step (no conflict in git, but it did not compile) | Taught, and later the random runs got real flashcards |
| `sets-logic` | none in code | |
| both | `work/ai-log.md` | All lines kept |

`App`, `Screens` and `Output` were not touched. Every test of the three sides is still there, except those of rules that are gone: five minutes for the streak, the switch for the old voice (both removed on `brains-5-and-7` before), and flashcards being left out.

## Fixed
| What went wrong | Now |
| --- | --- |
| "Continue, question 2 of 3" where 2 of 4 is right, after a flashcard got another type | Counted as Continue counts it |
| All cards left deleted while the round is played: difficulty counted twice | Once |
| A third hard card in a row after the card on top was deleted | The cards that wait are spaced again. If the card where you stopped is still there, Continue opens that one [P] |
| `sets.json` cannot be opened once: Continue damaged the saved place | Places and missed cards stay as they are on disk in that run, and the app says so [P] |
| In such a run a folder could be deleted under your real sets, and a draft could hold the wrong cards | The folder stays, changes to an old set are not kept as a draft, the set on Study stays [P] |
| "Start, 1 cards" | "Start, 1 card" |
| "bb x Bb" became "Bb x Bb", "kg (kilogram)" became "Kg" | Short symbols keep their letters, also in front of words |
| An open line "bb:" vanished next to "Bb: ..." | A card to fill in |

**Not fixed, on purpose:** mistakes 5 and 6 of `28-sets.md` (a table without a line under its names, and columns that are not used). Every small fix would answer questions 16 and 17 below for you.

## Tests
- Swift 6.1.3 in Docker. `Loudness.swift` ran with a stand-in for Apple's Accelerate, so its real maths is only tested on the Mac. `printCards` is a tool and is skipped.
- Random runs with flashcards: about 1,300 extra seeds, no broken rule.
- The test for 10,000 words in 2 seconds failed twice while other tests ran next to it. Alone it takes 1.8 s for all eight texts together.
- Checked by an agent that wrote none of it (`37-check.md`), then reviewed (`37-review.md`).
- **Not run:** Xcode, Simulator, iPhone, real microphone and speech, NaturalLanguage, Apple's model.

## Open mistakes
- **New, small:** "i x R" and "a x b" get a capital, because "i" and "a" are also words. "ox:" next to "Ox: ..." gives a blank card too many. Short words such as "dr" and "im", also in other languages, stay small at the start of a card.
- **New, small:** after Reset stats in the middle of a round, the next answer puts the earlier answers of that sitting back in the history. No screen can do that today.
- **For module 10:** `deleteFolder` can now say no. The screen must tell the user.
- **Known:** the speech matcher (`27-flashcards.md`) waits for Apple's word list and 30 real answers. Notes to cards: `28-sets.md`, all but the symbols. Module 9 and 14: `26-cloud-check.md`.

**From the review** (`37-review.md`): nothing must change before the Mac. Left for later:
- A flashcard made from a question in your notes can show the answer and ask for the whole question. See question 19.
- Module 9: after Reset stats, a sitting that still goes on should start as a new one. Else flipping saves no place, and picked cards bring old misses back. No screen can do that today.
- With the speech matcher: a flashcard side with only signs, such as "±", can be saved but never be said right.
- Some tidying: one double function, one double check, trimming a name in four places, and `repaired` is long.

## Questions for Vince
Nothing waits for them. Behind each: what is built now.

**Flashcards** (details: `27-flashcards.md`)
1. Words that look alike: "meiosis" for Mitosis counts as **right**. Stricter for short terms?
2. Opposites, such as hot and cold: may count as **right**. Decide after the Mac has measured.
3. "I'm not sure, osmosis" is **Not quite**. Leave out such phrases?
4. "Carbon dioxide" for CO2 is **Not quite**. Should it count?
5. A tap after you started to speak: **what you said is checked**. Good?
6. Camera off while a flashcard listens: the 8 seconds **do run**. Good?
7. An extra number makes it **Not quite**. Good?
8. The microphone breaks: that card goes on with **Knew it and Missed it**, no pause. Good?
9. The iOS question for the microphone comes **before the first flashcard**. Good?
10. Picture 51 shows Right where the 60% rule says **Not quite**. Lower the 60%, or change the picture?

**Notes to cards** (details: `28-sets.md`)

11. "Charge of an electron - 1": **1**, not minus one. Or under Needs your help?
12. "=" is a link: **yes**. Fine?
13. Arrows ("casa -> house"): **no**, the line is listed. Should they count?
14. More flashcards in exchange for fairer questions: **yes**. Fine?
15. One-word meanings ("Enzymes: proteins") in questions: **yes**. Keep?
16. First row of a table without a line under it: **becomes a card**. Ask the user?
17. Columns that are not used: **not listed**. List them?

**New**

18. When your sets cannot be opened for one run, answers of that run count for the streak and Stats, but **not for missed cards**. Good?
19. A card such as "How many bones does an adult have?" / "206" gets a **random side**, as for every flashcard (D-162). So the voice can read "206" and want the question back. Proposal: a side that ends in "?" always shows first. Settle this before module 12.

## For the Mac
1. Build `all-logic` in Xcode, no warnings, and run plain `swift test` in `LogicTests`, `LoudnessTests` too.
2. Finish modules 5 and 7 first: task 36, then Vince's test. This branch does not have task 36.
3. Module 6: the list "What the Mac must do" in `27-flashcards.md`. Important: the question screen shows `card.prompt`, and for a flashcard that can be the answer. Use `shownSide` before any set with flashcards goes in.
4. Modules 10 and 12: the list in `28-sets.md`: NaturalLanguage, `sameBelow`, speed on the iPhone 13, the screens.
