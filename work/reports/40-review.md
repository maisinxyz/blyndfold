# Review of task 40: the two merges, B2, B3 and voiceover-fix

Commit `0a22957`. Probes ran in a copy on Linux (Swift 6.1.3). Not run: Xcode, Simulator, VoiceOver, iPhone. Paths are in `My App.swiftpm/`.

**Verdict: nothing must be fixed before this goes on to the Mac.** No code or test of either side was lost. One protection from `all-logic` does not reach the new code of `tabs-logic` (1).

## Must fix
None.

## Smaller
**1. Choosing a set in a run that could not open the sets overwrites the user's real choice. Proven.** `Store/Store+CurrentSet.swift:7`
- Steps: History is the set on Study. In the next run `sets.json` cannot be opened, so the starter sets show. Tap an arrow or a tile (`choose`). In the run after that the sets open again.
- Expected: Study and Break still say History, as after playing a set in such a run (`SessionKeeper.swift:77`, test `theSetOnStudyStays`).
- Actual: the starter set. No cards or answers are lost, and no screen calls `choose` yet.
- Fix: `guard setsWereOpened, appState.currentSet != set, ...`. Tried: right, and 864 tests pass (all but the two voice suites). Add the test to `SetsNotOpenedTests`.

**2. The start page says something that is no longer true. By reading.** `Screens/StartView.swift:25`: "Flashcards are left out for now. They come later."
- The engine now asks them. `QuestionView` has no flashcard part: it always shows the term, also when the meaning is read, and has no "Knew it" and "Missed it". Only Skip gets the user on.
- Nobody can meet this today: the starter sets have no flashcards and there is no screen to make one.
- Fix: no code now. Write in the plan that the flashcard screen comes before New set, and that this line goes with it.

**3. New cards in a set that is done: the row now has two answers. Proven.**
- Round played to its end, then one card added: "4 of 4 done". Round ended by an edit (B2), then one card added: "3 of 4 done", while Study says "Card 1 of 4", Start.
- `Store/SessionKeeper+Study.swift:16`, `Logic/SetProgress.swift:37`. The first is question 4 of `38-tabs-logic.md`, the second is new with B2.
- Fix: none now. Add this example to question 4, so one answer from Vince settles both.

**4. No test puts flashcards through the logic of the tabs. Proven that it works.** Both sides only met in this merge, and the two tests that had a flashcard now use another card.
- My probe: a set with flashcards and one empty flashcard. Numbers, card stack, two swipes, Continue, a late `left()`, answers, See answers, peeling and Stats were all right.
- Fix: add one such test to `CardStackTests`, and one with `StudyTab` fed by the real `SetList` (also right in a probe).

**5. The same thing twice in code. By reading.**
- `StatsWords.count` (`Logic/StatsWords.swift:12`) is `Int.counted` (`Logic/Counted.swift:3`). Delete the first one.
- `hasNewCardAhead` (`Logic/ProgressCleaning.swift:39`) is still `!isThrough` (`Logic/Flipping.swift:49`). Known from `37-review.md`, but B2 now uses it in a second file. Use `isThrough` in both places.

**6. A comment is no longer true. By reading.** `Logic/SessionTypes.swift:42`: a `Place` is "where the user is in a round that is not finished". Since B2 it can also be a round an edit ended, without answers. Add that sentence there.

**7. `work/ai-log.md` has no line for task 38.** `38-tabs-logic.md` ends with the text for it.

## Fine
- **First swipe opens the round** (`SessionKeeper.swift:45`): needed and tested. Without that line many tests fail. Turning a card still opens nothing. A `left()` that comes after the questions started is ignored.
- **`RoundOfRequest` with difficulty:** right, and tested. With an empty difficulty `theCardOnTopWasDeletedAfterTwoHardOnes` fails. In 60 random rounds the row, the stack and the question agreed on the card and its number.
- **B2:** both halves hold. The row says "3 of 3 done", and the difficulty counts once: when the round is still played, after only the missed, and at the next round by swiping. With the old `hasPlace` check the new test fails, so the trap is guarded. The two older tests were changed for the right reason: the place stays, without answers.
- **An old card stack used after an edit** still counts answers twice: tap, edit, `left()`, swipe gives 1.0 where 0.75 is right (proven). By reading, the merge did not cause it. The comment in `CardStack.swift:16` forbids it, so Study must make a new stack after every edit.
- **B3:** the same dictionary, no change in what it does.
- **Tests:** none missing. `flashcardsAreLeftOut` is rightly gone, and one voice test only has a new name. `RandomRunTests`: the two known mistakes it left out are fixed, so both exceptions are rightly gone.
- **`voiceover-fix`:** the four edits do what points 1, 2 and 8 of `39-read-rest.md` ask. Back on "whole set or missed" is also `.exit`, so it rightly has no trait. "Load the voice" still works after a failed load. Only the iPhone can show that VoiceOver is silent.
- No new number outside a settings struct, no SwiftUI in `Logic/`.

## Hard to explain in one minute
`SessionKeeper.saveProgress`. For the module report: "The first save opens the round. While it is open, each save replaces the place. Closed by an edit or a reset: only the new answer counts."
