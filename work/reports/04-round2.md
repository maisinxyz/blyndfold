# Round 2 check: 04 Head view, spring, Turn / Lean switch

Checked 2026-12-23 against the uncommitted working tree (`Package.swift`, `App/Info.plist`, `Screens/ContentView.swift`, `Screens/HeadView.swift`). No app code, test or spec was changed. All builds and trial changes ran in copies outside the repo; the unmodified copy was compared with the repo at the end and is identical.

## Verdict: FAIL

- **F1 (white launch): fixed.** **F2 (spring mass outside the settings): fixed.**
- **F3 (new, blocking): a loading spinner shows at the top left of the head area on launch.** ui-spec 5.4 [P] and the task say the space stays empty until the head loads. It was there in round 1 too; round 1 passed 04-4 wrongly.
- **F4 (new, a real memory leak): no HeadView is ever freed.** No effect today with one head on screen. It will matter as soon as the head is shown per question (step 3).

Everything else passed in the Simulator. The look does not match pictures 13 to 15 yet. That is not a fail of this task (it names no picture), but it is the main polish work: see "Polish".

## Setup

- Xcode 27, iOS 27.3 Simulator, iPhone 18 Pro (402 x 874 points).
- **Clean build**: exact copy of the repo. Used for launch, video, large text and screenshots.
- **Logging build**: a copy that writes each frame's time, finger target, drawn angles and gesture events to a file. All angles, times and percentages below come from it.
- **Real touches**: a rebuilt UI test project that plays timed one- and two-finger touches through XCTest's private event interface. "Held" means the finger is still down.
- Scratch: `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/chk04r2.kREnsS4ChG`

## The fixes

| # | Check | Steps | Expected | Actual | Result |
|---|---|---|---|---|---|
| R2-1 | F1, light appearance | Video of the clean build. 3 launches each right after uninstall + install, 4 more cold launches, 4 taps on the Home Screen icon. Every recorded frame measured | No white or light frame after the tap | From the Home Screen the app opens as a black window, then #0A0A0B. No light app frame in any launch. `04-round2-launch-light.png` | PASS |
| R2-2 | F1, dark appearance | 3 cold launches, video | Same | Same: black, then #0A0A0B | PASS |
| R2-3 | Built Info.plist | `plutil -p` on the built app | Dark key present, orientations kept | `UIUserInterfaceStyle = Dark`. iPhone: Portrait only. iPad: all four. `UILaunchScreen` still there | PASS (iPad read from the plist, not run) |
| R2-4 | F2, numbers in one place | Read the code, compare logged frames with round 1 | All spring numbers in `HeadSettings`, same motion | `dragMass` is now in the struct and used in the damping formula. Overshoot is still 27.4 %, as in round 1 | PASS |

## Release path (@GestureState + onChange)

| # | Case | Actual | Result |
|---|---|---|---|
| R2-5 | Drag 120 pt down, up, right, left (Turn), right and left (Lean), held 2 s, released | Target 0.470 / 0.699 / 0.436 rad. Each springs back with 27.4 % overshoot, within 1 % after 0.69 s, ends at 0. Right goes to screen right (mirror) | PASS |
| R2-6 | Largest drags: 360 right, 400 down, 400 up, diagonal, 360 lean, start in the empty corner, finger leaving the head area | Stops at the limits (0.90 / 0.50 / 0.45 rad). Returns to 0 | PASS |
| R2-7 | Tap with no movement | Head does not move | PASS |
| R2-8 | Flicks of 50 and 60 ms | Moves part of the way and springs back to 0. At 30 ms the Simulator delivered no movement, so the head stayed still | PASS |
| R2-9 | Second drag 150 ms after release, the other way | Follows the new finger from where the head was. No jump. Returns to 0 | PASS |
| R2-10 | Fast left-right shake; 8 flicks 120 ms apart | Follows, no stall during the drags (longest frame 34 ms), ends at 0 | PASS |
| R2-11 | App frozen 1 s at a time while 14 flicks arrive (touch start and end can land in one update) | Never stuck. Ends at 0 | PASS |
| R2-12 | **System cancel: Home swipe with a second finger while the first holds the head turned** | `onEnded` was **not** called. The new path ran and the head returned to 0. With the round 1 code it would have stayed turned | PASS |
| R2-13 | **System cancel: Control Centre pulled down mid-drag, then closed** | `onEnded` not called. The head stays turned behind the overlay because drawing is paused, then springs to 0 when it closes. `04-round2-system-cancel.png` (panels 1, 2) | PASS |
| R2-14 | **System cancel: Notification Centre mid-drag, then closed** | Same. Panels 3, 4 | PASS |
| R2-15 | Touch recognisers switched off in code during a drag | Head returns to 0, next drag works | PASS |
| R2-16 | Settings opened from the shell mid-drag, then back | Springs to 0 on return | PASS |
| R2-17 | Second finger lands on the head mid-drag | The first drag is cancelled and the head springs back while the first finger is still down. It rests at 0 afterwards. Normal for one-finger gestures; noted for Vince | PASS |

A real phone call was not tested.

## Round 1 checks again

| # | Check | Actual | Result |
|---|---|---|---|
| R2-18 | Build | Succeeds, 0 compiler warnings (only the usual `appintentsmetadataprocessor` line) | PASS |
| R2-19 | `swift test` | 8 of 8 pass | PASS |
| R2-20 | Neck bends, shoulders still | Uses the `neck` joint. The shoulder strip (y 540 to 552 pt) has 0 changed pixels in all 11 poses. `04-round2-drags.png` (rest, down, right, left / up, max right, max down, max up / diagonal, lean right, lean left, max lean) | PASS |
| R2-21 | Reduce Motion on | All 12 releases: 0.0 % overshoot, within 1 % after about 0.4 s | PASS |
| R2-22 | Frame rate | Median 16.7 ms (60 fps, Simulator maximum), 95 % of frames under 17 ms. Longer gaps (up to 0.22 s) came at launch, around switch taps, and in the first moments of the first drag of each run (0.11 s and 0.08 s), right after the test tool had read the whole view tree. Probably the tool, not proven. No gap over 34 ms in the later drags and springs | PASS in Simulator |
| R2-23 | Head file missing / corrupt | No crash, empty space, log line for each. `04-round2-missing-corrupt-large.png` | PASS |
| R2-24 | Labels | `Head`; `Sideways drag` with `Turn` (selected) and `Lean` | PASS |
| R2-25 | Largest text size | Nothing cut off or overlapping. Same picture, right panel | PASS |
| R2-26 | No network, no permission | No network code, no permission used | PASS |
| R2-27 | **Space empty until the head loads (ui-spec 5.4 [P])** | **Fails, F3 below** | **FAIL** |
| R2-28 | Going back | No navigation yet | N/A |

## Fails in detail

### F3: loading spinner at the top left
- **Steps:** cold launch the clean build and record the screen.
- **Expected:** only the switch on the dark background until the head appears.
- **Actual:** a gray system spinner at about (31, 254) points, the top left corner of the head area, until the head replaces it (about 0.2 to 1 s in the Simulator). `04-round2-loading-spinner.png`, and panels 6 to 8 of `04-round2-launch-light.png`.
- **Likely cause:** `RealityView { ... }` without a `placeholder:` shows its own progress view while its async setup runs.

### F4: the retain cycle is real
- **Steps:** scratch copy that shows and removes HeadView 40 times, one second each, and counts how many `HeadRig` objects are made and freed.
- **Expected:** at most one alive.
- **Actual:** 41 made, **0 freed**. Memory grew steadily from 53 to 109 MB, about 1.5 to 2 MB per head.
- **Cause, proven:** the same copy with `[weak rig]` in the frame subscription freed 40 of 41 (the last was still on screen) and stayed at 43 to 48 MB. Removed heads do not keep drawing, so the cost is memory only.

## Polish (not fails)

Measured from picture 15 and from trials in a scratch copy. `04-round2-vs-picture15.png`: picture, app now, trial. `04-round2-framing-trials.jpg`: now, new framing, turn, nod / lean, diagonal, with fade, with lights.

1. **The head is too small and sits low.** Ear to ear is 134 pt; the picture has 175. The crown is 52 pt below the top of the area; the picture has 28. **Suggest `cameraDistance` 6.6 (was 8.6) and `bustMiddleY` +0.01 (was -0.18), field of view still 30.** Measured result: 178 pt and 30 pt.
2. **The bust ends in a hard edge**, like a cut-out floating on the screen. ui-spec 4.8 says it fades out at the shoulders. With the closer camera the shoulders also hit the sides and bottom of the area, so the fade is needed with item 1. **Suggest a top-to-bottom mask: solid to 0.80 of the height, clear at 0.97.** It looked close to the picture.
3. **Clipping, only after item 1.** Now nothing is clipped in any pose. With the closer camera, turn, nod and lean alone still fit, but the largest turn and nod together cuts the forehead and nose straight off at the right edge of the 360 area. **Suggest drawing the 3D view wider than 360 (the full 402 screen width) while keeping the head's scale and the 360 used for the drag maths.** Not tried.
4. **The light is flat and gray.** The picture has a soft light from the left and a blue edge on the right, with a darker face between. Picture samples at eye height and above: left (131,133,135), middle (80,81,88), right (71,78,108). A trial with a warm light from (-4, 2, 2.5) at 1500 and a blue one from (4, 1.5, -0.5) at 2500 came nearer, but its blue is too strong and the face too bright. Start from there, use a paler blue, and lower the default light. Needs Vince's eye.
5. **The head pops in at once** when loaded. Suggest a fade of about 0.2 s, which also suits Reduce Motion.
6. **Motion:** nothing jerky found in the logs, apart from the first-drag gap in R2-22. The neck does not pinch or tear in any pose.
7. **Battery:** the head is redrawn every frame at rest. The app used about 16 % of one Mac core when idle (one sample, Debug build). Skipping the joint update once the spring has settled is worth a look later.

Items 1, 2 and 4 change looks. ui-spec 4.8 covers the size and the fade; the light is only in the pictures.

## Not testable here

- Frame rate, neck look and spring feel on the iPhone 13 (D-55, D-56).
- A real phone call during a drag.
- AirPods motion, camera, vibration and stem presses: not testable here, and not in this task.
- iPad and Swift Playground were not run this round.

## For work/vince-checks.md

The round 1 list still holds, with two changes: the white flash should now be gone, and after pulling down Control Centre mid-drag the head should come back to the middle when it closes.

The Simulator was reset (light, Large text, Reduce Motion off), has the clean build installed, and is shut down.
