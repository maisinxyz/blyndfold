# Logic tests report (brains-tests)

Date: 2026-12-24
Worktree: /home/user/blyndfold/.claude/worktrees/engine
Directory: LogicTests
HEAD check: `git log --oneline -1` showed `be193c5 Session engine for three card types, and a whole set played from start to finish (D-07, D-22, D-28, D-65, D-70, D-72, D-145, D-164)` (matches the expected "Session engine for three card types..." commit).

Swift version (`swift --version`):
```
Swift version 6.1.3 (swift-6.1.3-RELEASE)
Target: x86_64-pc-linux-gnu
```

## Results

| # | Command | Result | Last line |
|---|---------|--------|-----------|
| 1 | `swift test --scratch-path .build/runner 2>&1` (clean build) | PASS | `✔ Test run with 285 tests passed after 1.538 seconds.` |
| 2 | `swift test --scratch-path .build/runner` | PASS | `✔ Test run with 285 tests passed after 1.488 seconds.` |
| 3 | `swift test --scratch-path .build/runner` | PASS | `✔ Test run with 285 tests passed after 1.562 seconds.` |
| 4 | `swift test --scratch-path .build/runner` | PASS | `✔ Test run with 285 tests passed after 1.685 seconds.` |

Exit status: run 2, 3 and 4 exited with 0. Run 1 output was captured in full by the harness; no failure lines were present.

Warnings in the clean build (run 1): 0 (`grep -c 'warning:'` on the full saved output returned 0).

Error lines: none. `grep -c 'error:'` returned 0 for run 1 and for runs 2, 3 and 4.

## Notes
- Runs 2 to 4 were sent to log files inside the build directory: `LogicTests/.build/runner-run2.txt`, `LogicTests/.build/runner-run3.txt`, `LogicTests/.build/runner-run4.txt`. No tracked file was changed other than this report. Nothing was committed.
- Run 1 full output was saved by the harness at `/root/.claude/projects/-home-user-blyndfold/b4f8ce52-5e4a-5598-8e48-643c85bb91bc/tool-results/be7exijzw.txt`.
