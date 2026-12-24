# Logic tests report (brains-tests), final run

Date: 2026-12-24
Commit: 06e1533 A correction survives a deleted card, a place with nothing to ask is not played (D-70, D-150)
Clean copy: `git worktree add --detach /home/user/blyndfold/.claude/worktrees/final HEAD` (a CheckerProbeTests.swift file was present, untracked, in the engine worktree, so the runs were made in the clean copy, which has no probe file)
Directory run: /home/user/blyndfold/.claude/worktrees/final/LogicTests
Swift: Swift version 6.1.3 (swift-6.1.3-RELEASE), Target: x86_64-pc-linux-gnu

## Commands and results

1. `rm -rf .build/runner`, then `swift test --scratch-path .build/runner` (clean build): PASS (exit 0)
   Last line: `✔ Test run with 317 tests passed after 8.170 seconds.`
   Warnings: 0. Error lines: 0.
2. `swift test --scratch-path .build/runner`: PASS (exit 0)
   Last line: `✔ Test run with 317 tests passed after 8.309 seconds.`
   Warnings: 0. Error lines: 0.
3. `swift test --scratch-path .build/runner`: PASS (exit 0)
   Last line: `✔ Test run with 317 tests passed after 8.081 seconds.`
   Warnings: 0. Error lines: 0.

Total: 317 tests, all passed, in each of the three runs.

## Tests per suite (from `swift test list`, sums to 317)

AppSettingsTests 4, CardKindTests 2, CardPickerTests 25, DragAngleTests 8, FeltSoundTests 5, FlippingTests 8, GestureDetectorTests 34, HapticRecipeTests 3, JSONFileTests 13, ManualSourceTests 20, NowReadingTests 3, RoundAndSavingTests 10, ScoreTests 6, SessionEngineEventTests 15, SessionEnginePauseTests 17, SessionEngineRoundTests 44, SessionEngineStateTests 14, SessionKeeperTests 28, SessionTypesTests 9, StarterSetsErrorTests 4, StarterSetsTests 5, StatsTests 8, StoreTests 8, StudyDaysTests 17, VoiceChoiceTests 6, WholeSetTests 1.

## Notes
- The engine worktree (commit 06e1533, with the untracked CheckerProbeTests.swift present) also passed 317 tests in its own `.build/runner` build. Those runs are not the final result, because the probe file is not part of the commit.
- Logs for this run are in the scratchpad folder /tmp/claude-0/-home-user-blyndfold/b4f8ce52-5e4a-5598-8e48-643c85bb91bc/scratchpad (final-clean-run2.txt, final-clean-run3.txt, final-suite-counts.txt). The clean run 1 log was moved there from work/.
- Nothing was committed. The extra worktree /home/user/blyndfold/.claude/worktrees/final was left in place.
