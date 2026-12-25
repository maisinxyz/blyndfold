# Task 38, cloud: the logic behind the five tabs (module 9)

**Goal.** Facts, words and rules for Study, Stats, One session, See answers, the break timer and Settings, as pure tested Swift. No screens.
**Branch:** `tabs-logic`, from `brains-5-and-7`. **Report:** `work/reports/38-tabs-logic.md`.
**May touch:** `Logic/`, `Store/`, `LogicTests/`. New code in new files, existing files only where named here. Never specs, `App/`, `Screens/`, `Output/`, `Package.swift`, `work/ai-log.md`.
**Not:** folders and the order of sets (branch `sets-logic` has `SetList`, `FolderStats`), anything [later], [T-xx] or Open without a default.

## What each tab needs
| Tab | Exists | Missing |
| --- | --- | --- |
| Study | `Place.flipped`, `FlipTime`, `continueRound`, `newRound`, saving of kind `flipping` | Which set shows, arrows, tiles, look, words, the card stack, a flipping sitting that saves |
| Sets | `SetList`, `FolderSize`, `FolderStats` on `sets-logic` | "5 of 24 done" of a row |
| Stats | `StudyDays`, `Stats`, `StatsPeriod` | The words, last 7 days, calendar shades, last sessions, the button, "Nothing here yet" |
| One session | `AnswerFilter`, `Score`, `pickedRound` | Its words, tags, buttons, peeling, See answers |
| Break | `AppState.breakEnds`, `breakLeft` | The timer |
| Settings | `AppSettings`, `resetStats` | Names, lines and notes of the choices |

Common rules: words exactly as in ui-spec, always English, minutes rounded down, one is singular. No clock, date or calendar of its own: they come in. Damaged files never crash. Tunable numbers in a settings struct. Cards that cannot be asked (`SessionRound.canBeAsked`) are left out of every count that a round follows from; so flashcards join by themselves when module 6 changes that one function. Everything below that no spec says is [P].

## Part A: the points of 26-cloud-check and Study
**Small fixes**, each a failing test first:
1. `Stats.missedCards`: no sort by start, the list is in the order played. Its test gives them in order.
2. `nextRound(after:onlyMissed: false)` after a missed round: if the set has an open whole-set round, continue that one instead of replacing it.
3. `beginAfterScope(onlyMissed: true)`: `inSetOrder = false`, so hard cards are spread.
4. The exit card: the engine puts "the round is over" into `SessionState`, `hasPlace` reads that and not the bar. Before the first question nothing changes.
5. Flipping back after the last new card: see the stack.

**Study** (ui-spec 4.1, spec 3.9), new files:
- `StudyTab`: made each time Study opens, from the sets **in the order of `SetList`** (given, not sorted here), `AppState.currentSet`, and whether it is a wide screen. The order stays as it was at opening, else studying a set would move it to the front and the arrows would never reach the third set. Previous and next loop. A current set that is gone: the first one. No sets: empty state. Tiles: the next three after the current one, looping, never the current one or one twice. Swapping in fresh sets drops deleted ones.
- Look: cards, cover or recent, by a given random source, once at opening. Current set more than half flashcards: cards. Wide screen: cover.
- `SetProgress`, of one set: new (no place and no session of it), open at card n of total, or finished/other: card 1. Words "Card 7 of 15", "New, 15 cards", button Continue or Start, share for the bar, missed cards of last time (for picture 67). Study shows what Continue opens (the newest place). The row on Sets, "5 of 24 done" or "New", always follows the whole-set round; finished is "24 of 24 done".
- `CardWords`: front and back of all four types. This or that joins question and both answers in the shown order (never the right one first by rule); only a leading "A", "An" or "The" becomes small.
- `CardStack` (main actor, in `Logic/`, saving through `SessionKeeping`): the whole-set round as cards, from its place or a new round. Top card, two behind, flipped or not, number, type, missed last time or not. Tap flips. Swipe either way: next card. `back()` exists as logic. Uses `FlipTime`, `Place.flipped`, kind `flipping`, and brings the answers of the open round along.
  - The first touch starts a sitting (`started`). Leaving the tab or the app ends it (`left`); the next touch starts a new one with a new id.
  - Only tapping saves the time but opens no round: a set with nothing open keeps "New" or Start and its question about missed cards. The keeper needs one condition for that.
  - Past the last card: saved as finished, once, and the stack begins again at card 1 of a new round. Back right after that opens the last card again as a new sitting, without the old answers: they are counted already.

## Part B: Stats, One session, See answers
- `StatsPage` (ui-spec 4.12): today, the last 7 days up to today (share of the longest, letter, today, missed), streak, best, calendar with the four shades from 1, 9 and 13 minutes, words of a chosen day ("Tue, Dec 22", "14 min" or "No studying"; days to come cannot be chosen), the four periods, top sets with "46 questions, 24 min" and the two bar shares, last sessions (3 on Stats, all on All sessions, newest played first), "Study the 26 I missed" with its cards, and "Nothing here yet" until a round was finished.
- Times: "Today, 8:12 AM", "Yesterday, 8:12 AM", else "Tue, Dec 22, 8:12 AM"; another year adds it. No special spaces.
- `SessionFacts` (4.13) from a session or a finished round: title, name, "6 of 8 right, 4 min", three bar shares, filters with numbers, cards with question, tag and answer, the button per filter with its words and cards. A deleted card shows "This card was deleted", is in no button. A deleted set: "Deleted set". A flipping session has no answers and says "Flipped".
- Button to round: `SessionKeeper.pickedRound`. Peeling: one function in `Store/` that marks the answer as looked at, writes only at a change.
- **See answers**: a round can take several sittings, and each has its own record. So it shows the answers of the whole round, the same numbers as Set finished, and peeling marks the record that holds the answer. The engine gives the finished round out.

## Part C: break and Settings
- `BreakTimer` (3.10, 4.15): 5 to 30 in steps of 2.5, start 10, quick 5, 10, 15, 20. Start, pause, go on, + 2:30 (total at most 30, also while paused), end. Saves the end time, or the time left when paused, and the total for "left of 10 min" and the ring. One new optional field in `AppState`, so old files open.
- Clock changed while the app is open: a second clock that nobody can set shows the jump, and the end moves with it. While the app was closed: never more left than the total. Say when the notification must be planned, moved or cancelled, as facts only.
- Ended while closed: cleared, open on Study. "Back to Biology", without a set "Back to Study".
- `SettingsWords` (4.16, 4.17): name, line and value of the core choices, notes, the action pages, the sound list of built sounds, "Hear it" sentence. Choices of modes that are not built are left out by a list that is given.

## Order and done
One helper at a time. Coder A, B, C (Opus), each read, tested and committed by the lead. Then one full check, one review by others, fixes, retest. Done: all tests pass on Linux, no warnings, pushed, report of one page.
