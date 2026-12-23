# Module 1, round 3 check: the head

Checked 2026-12-23 on the uncommitted main folder. No app code, test or spec was changed by this check.

## Verdict: PASS

No app fault found. Two things could not be shown reliably with the Simulator test tool (Control Centre mid-drag, and drags while the Mac was heavily loaded), see below.

| # | Check | Result |
|---|---|---|
| 1 | F3 no spinner, F1 no light frame | PASS |
| 2 | F4: 40 heads shown and removed | PASS |
| 3 | Real drags | PASS |
| 4 | Control Centre and Home swipe mid-drag | Home swipe PASS. Control Centre: passed by Vince on the iPhone, not testable reliably here |
| 5 | Reduce Motion | PASS |
| 6 | Drag before the head has loaded | PASS |
| 7 | Missing head file, VoiceOver | PASS |
| 8 | Largest text | PASS |
| 9 | iPhone 18 Pro Max and iPad | PASS |
| 10 | `swift test`, clean build, Info.plist | PASS |
| 11 | Look next to picture 15 | see `module1-look.md` |

## Setup

- Xcode 27, iOS 27.3 Simulator: iPhone 18 Pro, iPhone 18 Pro Max, iPad Air 11-inch (M4). One at a time.
- **Bundle ids tested.** Checks 1 to 8 on the iPhone 18 Pro used `my-app.swiftpm.My-App` (copy taken before the id changed). Check 9, and a second clean build for check 10, used a fresh copy of the main folder with `maisinxyz.blyndfold`. The only app file that differs is `Package.swift` (bundle id and team).
- Scratch builds with logging added (copies outside the repo) were used for checks 2, 4, 5, 6 and the accessibility part of 7.
- Real touches: a copy of `work/ui-tests/` with tests added.
- The Mac was heavily loaded at times (load 10 to 57) while Xcode builds ran.

## 1. Launch: PASS
- **Steps:** record the screen, start the app. Light appearance: 2 launches right after uninstall and install, 2 cold launches. Dark appearance: the same. Every recorded frame measured.
- **Expected:** no white or light frame, no spinner, empty space, then the head fades in.
- **Actual:** in all 8, the Home Screen darkens to black, then the background with only the Turn / Lean switch, then the head fades in (about 0.3 s on the recording). The brightness never goes up again except as the background and head fade in. No spinner in any frame.
- `module1-round3-launch.png`
- Launches were started with `simctl launch`, not by tapping the icon.

## 2. Memory (F4): PASS
- **Steps:** scratch build that shows and removes `HeadView` 40 times (1.2 s shown, 0.4 s away), counts `HeadRig` made and freed, reads the app's memory. Run twice.
- **Expected:** every rig freed, memory flat.
- **Actual, both runs:** 41 made, **41 freed**, 40 heads loaded.

| Memory (MB) | start | cycle 1 | 10 | 20 | 30 | 40 | end |
|---|---|---|---|---|---|---|---|
| Run 1 | 41.3 | 48.1 | 48.3 | 49.6 | 49.5 | 49.3 | 49.2 |
| Run 2 | 41.3 | 48.3 | 47.8 | 47.8 | 49.2 | 49.4 | 49.4 |

(Round 2 had 0 freed and 53 to 109 MB.)

## 3. Real drags: PASS
- **Steps:** drag 120 pt up, down, left, right (Turn), left and right (Lean), the largest diagonal in all four corners (Turn), two largest lean diagonals, a tap, a quick flick, a second drag during the spring back. Screenshot while held and 2 s after release.
- **Expected:** head follows (mirror: right goes to screen right), nothing cut off, back to the middle, a tap moves nothing.
- **Actual:** as expected. Right goes to screen right. No clipping in any pose, shoulders stay still. The flick (40 ms) turned the head up to 0.73 rad (about 42 degrees) and it returned to 0.
- `module1-round3-drags.png`
- **Failures seen, and why they are not counted:**
  - Quick flick failed once in the first run ("did not come back to rest"; the after picture shows the head in the middle). It passed 2 of 2 repeats.
  - Second drag during spring back failed 2 times ("head did not move"). The app's log shows the test tool delivered the whole first drag in 0.2 ms and, once, never delivered the second. It passed 9 times otherwise (8 logged or clean runs after the load dropped, 1 before). A stall in the app at the first touch cannot be fully ruled out from this; no frame gap over 0.07 s was logged in the failing run.

## 4. System interruptions mid-drag
- **Home swipe: PASS.** Steps: hold the head turned with one finger, swipe Home with a second, open the app again. Actual: the app went to the background, the drag was cancelled 1.34 s after it began (the holding finger lifted at 4 s), the head is in the middle on return.
- **Control Centre: passed by Vince on the iPhone, not testable reliably here.** The Simulator only sometimes accepts the second finger. In the one run that opened it mid-drag (cancelled at 2.1 s, finger up at 6 s) the head was in the middle after closing. The test `testControlCentreMidDrag` in `work/ui-tests` failed 2 of 2 times for this reason ("Control Centre did not open").

## 5. Reduce Motion: PASS
Measured from the drawn angle in every frame after release (turn, nod, lean, diagonal).

| | From | Overshoot | Within 1 % | Exactly 0 |
|---|---|---|---|---|
| Reduce Motion off | 0.44 to 0.90 rad | 27.4 % | 0.69 to 0.70 s | 1.2 s |
| Reduce Motion on | the same | 0.0 % | 0.40 s | 0.6 s |

## 6. Drag before the head has loaded: PASS
Scratch build waiting 12 s or 15 s before loading.
- **Held through the load:** finger down on the empty space 1.6 s after start, held. The head appeared while held, already turned and nodded to the finger (0.71 / 0.26 rad), and returned to 0 on release. No crash.
- **Dragged and released before the load:** the head appears in the middle and no movement is made. A drag after that works and returns. No crash.
- `module1-round3-load-missing.png` (held before load, held after load, released, missing file, corrupt file)
- One longest frame of 0.24 s at the moment of loading.

## 7. Missing head file: PASS
- **Steps:** remove `blyndfold-head.usdz` from the built app; separately replace it with random bytes. Launch, drag, switch to Lean, drag.
- **Expected:** no crash, VoiceOver does not announce "Head". With the file: "Head" and "Sideways drag".
- **Actual:** no crash, empty space, one log line each ("is missing", "Could not load the head"). With the file: `Head`, and `Sideways drag` with `Turn` (selected) and `Lean`.
- **How VoiceOver was checked:** the UI test tool lists a `Head` element even when there is none, but it also lists a control probe marked hidden, so it cannot judge this. Instead a scratch build walked the app's own accessibility tree (what VoiceOver reads): missing file gives `Turn`, `Lean`; with the file `Head`, `Turn`, `Lean`; the hidden probes are absent. VoiceOver itself was not run.

## 8. Largest text size: PASS
- **Steps:** `accessibility-extra-extra-extra-large`, launch, turn and lean drags.
- **Actual:** nothing cut off or overlapping, drags work. The words Turn and Lean do not grow (the normal behaviour of an iOS segmented control; it is a temporary switch).
- `module1-round3-large-text.png`

## 9. Pro Max and iPad: PASS
- **Steps:** launch, turn, lean, largest diagonals. iPad also in landscape.
- **Actual:** shoulders fade out with no hard vertical edge (the pixel columns at both ends of the 420 wide drawing are the plain background on both devices). Nothing cut off in any pose.
- `module1-round3-promax-ipad.png`
- Lean drags on the iPad failed 2 times while the Mac was heavily loaded ("head did not move" in the screenshot taken 2 s into the gesture; tests took up to 88 s each). Both directions passed when repeated at low load, and the largest lean passed.

## 10. Tests and build: PASS
- `swift test`: 8 of 8 pass.
- Clean builds (before and after the id change): no compiler warnings. One tool line, `appintentsmetadataprocessor ... No AppIntents.framework dependency found`, not from our code.
- Built Info.plist: `UIUserInterfaceStyle = Dark`, `CADisableMinimumFrameDurationOnPhone = true`, iPhone portrait only (iPad all four).
- No network or permission calls in the code, so airplane mode and "no permission" change nothing. Going back: there is no navigation yet.

## Not testable here
- Frame rate, neck look and spring feel on the iPhone (D-55, D-56).
- VoiceOver speech itself.
- A real phone call during a drag.
- AirPods motion, camera, vibration and stem presses: not testable here, and not part of module 1.
- Swift Playground on the iPad.

## Simulators
All shut down. iPhone 18 Pro set back to light appearance, Large text, Reduce Motion off. During boots, some Simulator system processes (`maild`, `swcd`, `iconservicesagent` and others) wrote Mac crash reports; none is from the app or from this check. Two older `DragUITests-Runner` crash reports (14:34 and 15:03) are from before this check started.
