# 16 The logic of modules 5 and 7, for a cloud session

**Goal:** the rules of a study session, and saving and score, as pure tested Swift. No screens. The Mac connects them to the app later.
**Branch:** `brains-5-and-7`, which already holds modules 1 to 4. Push only there, never to `main`. Vince agreed to start this early (2026-12-24). He tests and passes the modules in the normal order.
**Read:** CLAUDE.md. engineering-spec 3.2 to 3.5, 3.9, 4.2 to 4.4, 7, 8.5, 11. ui-spec 4.6 and the parts it points to, for what happens when. The marks in CLAUDE.md count.

**May touch:** new files in `My App.swiftpm/Logic/` and `My App.swiftpm/Store/`, new tests and links in `LogicTests/`, `work/reports/brains-*.md`. **Do not change** files that exist. If one must change, write in the report which, why, and the exact change. Not `ContentView`, `Package.swift`, the specs or `CLAUDE.md`.

## A. First, by one coder: the shared types
The types of 4.3 that A to C need, exactly as written there, in one or a few files: results, modes, records, rounds, queue, place, progress, settings, state. `Card`, `StudySet`, `CardKind`, `Gesture`, `GestureEvent` and `VoiceSpeed` exist: use them. Leave out what only later modules need, and say what. `Result` hides Swift's own: if that hurts, name it in the report and take the smallest way out.

## B. The session engine (module 5)
- Every state, table and rule of 4.4 for multiple choice, true or false and this or that, the pauses of 3.5 as one "pause" entry, and the flow of 3.4. Flashcards are module 6: leave a clear place for them, build nothing.
- Uses `Speaking`, `SoundPlaying` and `Vibrating` from `Logic/Outputs.swift`. Read their comments: a finished report can belong to an old question, and must then be ignored.
- Time comes from a clock that tests control. No test waits for real seconds.
- Movements arrive as `GestureEvent`. One for another question is dropped. The engine says which card type and question count now, so the source can be set up.
- The screen reads one state value. No SwiftUI, no files, no sensors in the engine. It hands every answer and place to a small protocol, which C implements.
- Without headphones the voice says "left" and "right" first in this or that (3.3). Whether there are headphones comes from outside.
- Confirming exists for unclear movements (4.4, 4.5). Touch is never checked.
- Order of the answers, practice cards and card order: by the card picker in C, with a random source tests can control.

## C. Saving and score (module 7)
- `CardPicker`: card order, practice cards, whole set or missed, as in 3.4 and what it points to.
- Score, missed cards, difficulty, study time, streak: 3.9. Test pauses, midnight, a changed time zone and missed days. The calendar and the date come from outside.
- `Store`: the files of 4.3 that these need, with a version number, a safe swap when writing, and a copy kept of a file that cannot be read. The folder comes from outside, so tests use a temporary one.
- Flipping, stats per week, month and year, and reset: only the calculations, no screens.

## Tests (engineering-spec 7)
Session engine: every cell of the tables in 4.4 for the three card types. Card order and score. Store. Study time and streak. One test plays a whole starter set from start to finish with fakes, closes it halfway, loads it again and ends with the right score.

## How to work
The cloud session is the lead: it plans, hands out, reads results, writes no features. Vince allows **up to 4 agents at once** in this run. Fewer when the work does not split.

| Job | Agent | Model | When |
| --- | --- | --- | --- |
| A | coder | Opus | First, alone |
| B | coder | Opus | After A |
| C, picker and score | coder | Opus | After A, next to B |
| C, `Store` | coder | Opus | After A, next to B |
| Test runs | runner | Haiku | After each part |
| Full check against this task, cell by cell for 4.4 | checker | Sonnet | When all code is in |
| Review | reviewer | Opus | Next to the check |

- Two agents never edit the same file. A problem goes back to the same coder. Three fails on the same problem: stop, write it down, go on with the rest.
- The spec is silent or contradicts itself: take the smallest safe choice, mark it [P], and list it under "Questions for Vince". Never build a guess about something [S].
- Nobody answers questions during the run. Push after each finished part.
- Linux has no Xcode and no Apple frameworks. `Logic/` and `Store/` must compile with Foundation only. If Swift is missing, install it from swift.org. If that fails, say clearly that nothing was run.
- The code must also compile in the app, where the language mode is that of `Package.swift`. No third-party packages, no network calls.

**Done when:** pushed, and `work/reports/brains-report.md` says: what was built, the test count and output, every [P], questions for Vince, the review with what was fixed, what was not tested, and step by step what the Mac must do to connect it. Plain, short words for Vince at the top.
