# Task 37: review of flashcards and sets together

Commit `bcab11b`, changes since `c01d2b0`, and how the three sides work together. I made my own list before I read the task and the check. Probes ran in a copy on Linux. Not run: Xcode, iPhone, the whole suite.

**Verdict: nothing must change before this branch goes on to the Mac.** No crash, and no new way to lose an answer or count it twice with what a user can do today. (Known: a crash in the milliseconds between two files counts the last answer twice in Stats.) Finding 1 needs Vince before flashcards made from notes can be played. Finding 2 belongs in the task of module 9.
Paths are in `My App.swiftpm/`.

## Findings, by weight

| # | What goes wrong for the user | Where | Smallest fix | New / known |
| - | --- | --- | --- | --- |
| 1 | **Notes with questions give flashcards that are unfair half of the time.** "How many bones does an adult have?" / "206" becomes a flashcard with the question as term. The session picks the side at random. So it can read "206", say "Say the term out loud", and wait for the whole question. "Bones in an adult" is Not quite (probe, with the fake word list), and the card lands on the missed list. The other way round it asks "Say what it means" about a question. The sample notes hold 8 such questions. Each one that becomes a flashcard has this | `Logic/QuestionMaker.swift:70`, `Logic/CardPicker.swift:35` and where practice picks a side (`practice.termFirst`), `Logic/SessionWords.swift:110` | **Ask Vince**, because the random side is [S] (D-162). Proposal: a card whose prompt ends in "?" always shows the question first, with its own line, "Say the answer out loud." | new, each side alone is as its spec says |
| 2 | **Flipping, then Reset stats, then flipping on: the place is not saved any more** in that sitting. Probe: places [2], reset, two swipes, places []. Stats is one tab away, so this can happen as soon as module 9 exists | `Store/SessionKeeper+Progress.swift:18` | No code now. In module 9: a new sitting (`started`) after a reset. Do not simply let flipping save again, or old answers come back. Add a test | new since `69b00c1`, no screen can do it today |
| 3 | A flashcard with a side of only signs ("±", "∞", "≥") counts as full, is saved and asked. When that side must be said, no answer can be right: always Not quite | `Logic/DraftEditing.swift:95`, `Logic/SessionEngineRound.swift:20` | With the speech matcher on the Mac: use "has a letter or number, or a sign the matcher can say" in both places | matcher part known (`27-check-matcher.md`), that such a card can be saved is new |
| 4 | A **picked** round puts the old missed marks back after Reset stats, and the mark of a card that was deleted meanwhile. The fix of part b covers only rounds with a place | `Store/SessionKeeper+Progress.swift:13` (`cardsBefore`) | Together with the known "earlier answers come back" point: a reset ends the sitting. One fix for 2 and 4 | new, same family as the known one, no screen can do it today |

## Smaller, for tidying
- **The same question asked twice in code.** `hasNewCardAhead` (`Logic/ProgressCleaning.swift:42`) is `!isThrough` (`Logic/Flipping.swift:49`). Came in with the merge. Delete the first one.
- **The same check twice in one file.** `Store/Store.swift:38` and `:83`. Set `self.problems` first, then use `setsWereOpened`.
- **Trimming a name** is written four times (`NoteWords.trimmed`, `DraftCard.trimmed`, `Store+Folders`, `Store+Sets`). `String.trimmed` is enough.

## Hard to explain in one minute
- `CardPicker.repaired`: one function drops deleted cards, makes new options, ends the round, spaces hard cards and cleans numbers. Move the spacing (the last comment and four lines) into its own function with a name. No change in what it does.
- `SessionKeeper.saveProgress`: three ways out. For the module report: "picked: count again from the start. Place still there: replace it. Place gone: count only this answer."

## Missing tests
1. A question from notes played as a flashcard, both sides (after Vince's answer to 1).
2. Reset stats during flipping and during a picked round (2 and 4).

## Checked and fine
- **Decisions of 2026-12-24:** no way back in the session. The last answer and the end are one write, for flashcards too. The streak looks only at finished rounds, on the day they end, whatever the score.
- **Known and still so:** flipping back on Study and then Continue asks an answered card again, and the first answer stays. Vince's "no way back" was about questions in a session. Settle it in module 9.
- `sets.json` that cannot be opened: places, folders, drafts and the set on Study are safe. New cards added during an open round come in the next round, as planned (`28-plan.md`).
- `Logic/` has no SwiftUI and no sensors. No force unwraps in `Logic/` or `Store/`. No new tunable number outside a settings struct.
- **Compiler:** Swift 5.9 tools, with the app's regex setting and strict concurrency switched on: no warnings in `Logic/` and `Store/` on Linux. Xcode still has to confirm.
- R1 to R3 of `37-check.md` are still open. I agree they can wait.
