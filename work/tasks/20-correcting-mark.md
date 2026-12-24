# 20 The card being corrected gets its own mark (modules 5 and 7)

**Goal:** a card never loses its first try unless Previous question went back to it. Fixes N3 in `work/reports/brains-check.md` (ways A and B are the exact steps).
**Specs:** engineering-spec 3.4 ("The first try counts..."), 4.3 (`QueuedCard.isCorrecting`, new, approved by Vince 2026-12-24), D-70. Read "Previous question" in `work/reports/brains-report.md`.
**Work in:** `/Users/vincee_ong/Desktop/blyndfold/.claude/worktrees/brains`, branch `brains-5-and-7`. Do not commit.

**Why it happens:** `usedPrevious` means two things. `RoundState.isCorrecting` in `Logic/SessionEngineRound.swift` guesses "marked and has an answer", which is also true for the card Previous question came from, if that card was answered before.

**Build**
- `QueuedCard` gets the saved field `isCorrecting: Bool`. Only the card Previous question goes back to gets it. Any answer, to that card or to another one, takes it away. So a correction the user left, flipped past and then answered another card is over, and `flippingOnEndsACorrection` stays as it is. The guess goes.
- `usedPrevious` then only means "Previous question is used up here". The workaround in `forgetOldMarks`, that a card met again after flipping back may use it once more, was only there because of the guess: remove it if the tests agree, so it works once per question as 3.2 says.
- Follow every place that makes, copies or repairs a `QueuedCard` (`CardPicker`: new rounds, practice turns, a set edited or a card deleted, flipping). The mark must stay with its card, also after the app was closed, and must never move to another one.
- No app version was ever shipped, so old files need no conversion.

- The merge with module 4 left two things that belong to this task: `FakeSounds` needs `length(of:)`, and `WholeSetTests.swift:62` gives a warning about `gone`. Fix both in the tests.

**Files:** `Logic/SessionTypes`, `Logic/SessionEngineRound`, `Logic/CardPicker`, `Logic/SessionPorts` (comments), and their tests. Another file only if it does not compile without it.

**Done means**
- First a failing test each for way A and way B, then the fix.
- The earlier fixes N1 (a correction survives a deleted card) and practice corrections still hold.
- A random-call test, with fixed seeds, mixes answers, Previous question, exit, flipping, deleting and Continue on small sets, and checks that only a corrected card's first try changes. It finishes in about ten seconds.
- `swift test` in `LogicTests/` passes with no warnings. Report the exact count.
