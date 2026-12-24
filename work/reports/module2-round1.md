# Module 2 full check, round 1 (in progress)

Code tested: uncommitted worktree agent-a0459dbe24f4c218f. iPhone 18 Pro Max Simulator.

| Step | State |
| --- | --- |
| 1 swift test and clean build | PASS: 58 tests, 0 compiler warnings (one Xcode tool note, "Metadata extraction skipped, no AppIntents.framework") |
| 2 drag tool | Run 2: 27 pass, 1 known fail (ControlCentreMidDrag). Run 1: 25 pass, 3 fail (ControlCentreMidDrag; QuickDownAndBack read nothing; SameTwice "(not seen)"). The two did not fail again in run 2. Not two clean runs in a row. Cause is with the coder |
| 3 to 7 | step 3 running |

Logs and pictures: run 1 `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.GHYzxkOaVf/run1`, run 2 `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.GHYzxkOaVf/run2` (test.log and build.log inside each).

## Version 2 (new touch code and nod rule)

Fresh copy in `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.GHYzxkOaVf/v2`. Everything above this line is the old version.

- (a) PASS: swift test 64 tests, clean build, 0 compiler warnings.
- (b) running.

Old version, kept as information only (extra tests, stopped when v2 arrived; logs `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.GHYzxkOaVf/extra`): Home swipe mid-drag, long holds, second finger on the head, rest in the middle, slants 100x40 and 250x47 passed; label showed until 1.0 to 1.1 s and head and words frames did not move.
- (b) 27 pass, 1 fail on v2: testQuickLean, "The words above the head: []" (the app read Lean right; the tool's 0.1 s reader never saw the words). ControlCentreMidDrag passed this time. Logs `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.GHYzxkOaVf/v2/full`. Repeating testQuickLean once.
- (b) repeat: testQuickLean passed alone (`/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.GHYzxkOaVf/v2/lean`). Test tool, not the app.
- (c) PASS: testQuickDownAndBack 5 of 5, testSameTwice 5 of 5 (`/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.GHYzxkOaVf/v2/five`).
- (d) and Home swipe running.

## Stopped at 17:28 on 2026-12-23, because Vince had to leave

Passed on version 2: (a), (b) 27 of 28 with the one fail passing on repeat, (c).

**Not finished on version 2:**
- (d) drag table rows the tool does not cover, a slanted drag down, and in True or false a drag left that comes back about 38 points low (must answer nothing)
- (e) Home swipe in the middle of a drag, a drag before the head has loaded, a missing head file
- (f) memory: show and remove the screen 40 times. `ManualSource`, `HeadRig` and `OneFinger` must all be freed
- (g) Reduce Motion and the spring, largest text on the iPhone 18 Pro, one iPad

Some of (d), the Home swipe and the steady head were seen to pass on the older version only.
