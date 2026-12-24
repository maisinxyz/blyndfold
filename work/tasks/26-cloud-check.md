# Task 26, cloud: the full check of modules 5 and 7

**Goal.** Try to break the study session and the saving, so that Vince finds no logic mistake on his iPhone.
**Branch:** `cloud-check-5-7`, from `brains-5-and-7`. **Report:** `work/reports/26-cloud-check.md`.
**Read:** CLAUDE.md, engineering-spec 3.2 to 3.6, 3.9, 4.2 to 4.5, 7. ui-spec 4.6, 4.9 to 4.11, 4.26. `work/decisions.md`, `work/reports/brains-report.md`, `22-review.md`, tasks 16, 20, 21, 22, 24.

Split among agents, each its own part:
1. Every cell of the tables in 4.4 and every rule of 3.4 and 3.5 against the code and against a test. A list: rule, code, test, pass or fail or no test.
2. Long random runs with a fixed seed: thousands of rounds with random movements, taps, pauses, exits, lost headphones, restarts and edited or deleted cards. What must always hold: no crash, no question that waits for ever, every new card asked once, practice never changes the score, no answer lost or counted twice, a saved place loads the same, at most the allowed hard cards in a row.
3. Saving: killed between any two file writes, broken, empty, old and newer files, a full disk, two sittings of one round, midnight, clock changes, other time zones and calendars, long histories (measure 5,000 sessions).
4. Vince's nine answers of 2026-12-24, one by one.
5. The words of `SessionWords` against ui-spec, letter by letter.

Tests that are worth keeping go into `LogicTests/`, fast (the whole suite stays under a minute; the long random run is separate and off by default). **Fix nothing in the app.** Each mistake: the steps, expected, actual, file and line, the smallest fix, and a test in the report that shows it. Never commit a failing test.

## Rules for a cloud task
- Linux: no Xcode, SwiftUI, Simulator or Apple-only frameworks. What was not run is called not run. Swift 6.1.3 worked last time.
- `Logic/` and `Store/` have no SwiftUI, sensors or Apple-only frameworks. Something only Apple has goes behind a small protocol with a fake in the tests, and the report says what the Mac must write.
- Every tunable number in a settings struct. Failing test first. No third-party packages.
- Existing files: only the smallest needed change, named in the report. Never the specs, `CLAUDE.md`, `Package.swift`, `Screens/`, `App/`, `Output/` or `work/decisions.md`.
- On the Mac, task 25 now changes `SessionEngineAnswer`, `SessionEngineStartAndEnd`, `SessionState`, `SessionWords`, `SoundPlayer` and `StartView`. Do not fix the points of `work/reports/22-review.md` too.
- Unclear in the spec: the smallest safe choice, marked [P], in the report under "Questions for Vince", in short plain words with what is built now. Change nothing marked [S].
