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

## Version 2, finished

Fresh copy of origin/review/module-2 in `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.y8ju4hAHTE`, with a throwaway probe (counters, load delay, spring log) and throwaway tests. Screenshots and logs in `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.zfzLFxYEM0/out`. iPhone 18 Pro unless said.

- (d) PASS (8 tests, real touches; `out/d`): slant 40 right 100 down is Yes in Multiple choice and True or false; 47 right 250 down in This or that is nothing; True or false, 110 left and back to 38 low (ending 10 left, 0, 8 right) is nothing, and 38 straight down is Yes (control). True or false: down held is Repeat, one side right is nothing, shake right first is No, down and back is Yes. This or that: quick left is Lean left; 25 right, out and back, down and back are nothing. Multiple choice: 40 left or right, 15 down, quick up, out and back are nothing.
- (e) PASS. Home swipe in the middle of a drag (True or false shake, and an early Multiple choice drag): the app left to the Home screen, on return nothing was read and the head was in the middle (`out/e/EHome*`; control `testShakeHeldOnOneSide` without the swipe reads No). Drags before the head loaded (probe: 9 s delay), one of them still down while it arrived: nothing read, no crash, the next drag reads Next (`out/e2`). `blyndfold-head.usdz` removed from the installed app: space stays empty, four drags read nothing, no crash (`out/e3`).
  Seen on the way, not part of the check: XCUITest still lists an element "Head" while nothing is loaded and when the file is missing, although `HeadView` sets `accessibilityHidden(!loaded)`. VoiceOver was not tried, so whether it speaks it is not known.
- (f) PASS. The screen was shown (2 s) and removed 40 times with taps and small drags going on: `ManualSource` 40 made, 40 freed; `HeadRig` 40 made, 40 freed; `OneFinger` 39 made, 39 freed (the head loaded in 39 of the 40). Without any touch iOS makes no `OneFinger` at all, so the first run (40/40 for the other two) said nothing about it (`out/f`).
- (g) spring PASS (yaw logged every frame after letting go from 0.70 rad, `out/spring-*`): overshoot 27.4 %, at rest after 1.2 s; with Reduce Motion on, 0.0 % overshoot, at rest after 0.6 s.
- (g) largest text PASS (accessibility XXXL; iPhone 18 Pro portrait, iPad mini (A20 Pro) portrait and landscape; `out/text`, `out/ipad`): "Drag the head", "Previous", "Lean right" and the switch are readable, nothing is cut off or overlaps. The switch's own words stay at their normal size (the iOS segmented control).

Result: (d), (e), (f), (g) all PASS, no app fail found. Not testable here: AirPods motion, camera, vibration, stem presses. Feel of the drag and VoiceOver speech are for Vince's iPhone. Text size and Reduce Motion are reset, both Simulators are shut down, nothing committed.
