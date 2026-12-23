# Round 1 check: 04 Head view, spring, Turn / Lean switch

Checked 2026-12-23 against the uncommitted working tree (`Screens/HeadView.swift` new, `Screens/ContentView.swift` changed). No app code, test or spec was changed. Every temporary change ran only in copies under the scratchpad (`/private/tmp/claude-501/s/498723674607/scratchpad/chk04/`).

## Verdict: FAIL

- **F1 (blocking): the app shows a white screen for about 3 s at launch when the phone is in light appearance.** D-89 says dark only. Details in 04-12.
- **F2 (minor): one spring number sits outside the settings struct.** The drag spring's `mass: 1` is written inline in HeadView. Details in 04-9.

Everything else in "done when" passed in the Simulator, including a real drag gesture made with XCUITest.

## Environment

- Xcode 27 (`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`), iOS 27.3 Simulator, iPhone 18 Pro (900011FD-...), 402 x 874 points. Shut down after the check. Appearance is back to light, text size to Large and Reduce Motion to off, and the unmodified build is installed again.
- App build: `xcodebuild -scheme "My App" -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath <scratch>/chk04/dd clean build`
- Logic tests: `swift test --scratch-path <scratch>/chk04/lt` in `LogicTests/`
- **How the real drag was made:** `simctl` cannot drag, so I hand-wrote a throwaway Xcode project in `<scratch>/chk04/uit/` (`DragUITests.xcodeproj`). It has one UI-testing bundle and no app target. It drives the installed playground app through `XCUIApplication(bundleIdentifier: "my-app.swiftpm.My-App")`. Each drag is `XCUICoordinate.press(forDuration: 0.1, thenDragTo: +offset, withVelocity: 400, thenHoldForDuration: 2.5)` from the centre of the element labelled "Head", followed by a release. The XCUITest call blocks while the finger is down, so a shell loop took a `simctl io screenshot` about every 0.4 s during the run. I matched those shots to the drag steps with time stamps that the test logged. Source: `<scratch>/chk04/uit/DragUITests/DragTests.swift`.
- **Numbers:** a second scratch copy (`<scratch>/chk04/inst/`) logs the frame time, the finger's target and the drawn angles once per rendered frame, plus the Reduce Motion flag on release. I ran the same UI test against that copy. The screenshots come from the unmodified build.

## Results

| # | Check | Steps | Expected | Actual | Result |
|---|---|---|---|---|---|
| 04-1 | Builds with no warnings | Clean build | 0 compiler warnings | BUILD SUCCEEDED. The only "warning" line is the usual `appintentsmetadataprocessor ... Metadata extraction skipped`, which does not come from the code. | PASS |
| 04-2 | `swift test` still passes | Run it | All pass | 8 tests in 1 suite pass | PASS |
| 04-3 | Head loads and shows on a dark screen | Launch, wait 3 s, screenshot | Bust in the 360 x 360 area, background #0A0A0B, switch under it | The bust shows, and the switch is under it. Pixels inside and outside the head area are both `0a0a0b`, so the RealityView is clear. Head element frame is (21, 243.7, 360, 360). `04-round1-rest.png` | PASS |
| 04-4 | Empty space until loaded (ui-spec 5.4 [P]) | Fast screenshots during launch | Switch visible, head space empty | One frame shows the switch with the head space empty, then the bust appears | PASS |
| 04-5 | **Real drag: nod.** Turn mode | Press the head centre, drag 120 pt down, hold 2.5 s, release | Chin goes down while held. Springs back with a small wobble | Mid-drag the chin is down and the top of the head faces the camera. Target pitch is +0.4697 rad, which matches the formula for 120/360. Drawn pitch is the same at release. After release it springs back with one swing past the middle (27.4 %) and is within 1 % after 42 frames (0.7 s). `04-round1-drag-turn-down.png` (mid-drag, shortly after release, about 2 s after release) | PASS |
| 04-6 | **Real drag: turn right / left.** Turn mode | Drag 120 pt right, hold, release. Then the same to the left | Turns toward the finger (mirror) and springs back | Right: the nose turns to screen right, toward the finger (yaw +0.699). Left: the nose turns to screen left (yaw -0.699). Both spring back with a small wobble. `04-round1-drag-turn-right.png`, `04-round1-drag-turn-left.png` | PASS |
| 04-7 | **Real drag: lean right / left.** Tap "Lean", then drag 120 pt right, hold, release, then left | The top of the head tips toward the finger. No turn | Right: the top tips to screen right (roll +0.436, yaw 0). Left: the mirror image of that. Both spring back. `04-round1-drag-lean-right.png`, `04-round1-drag-lean-left.png` | PASS |
| 04-8 | Drag anywhere on the head area. Wrong input: a large diagonal drag | (a) Lean mode, start at 5 %/5 % of the 360 area (outside the bust) and drag 120 right. (b) Turn mode, drag +170, +300 (far past the limits) | (a) Moves the head. (b) Stays inside the limits | (a) Leans the same as from the centre. `04-round1-drag-corner.png`. (b) Yaw is 0.81 and pitch stays under 0.5 (the limit). The head turns and nods together with no tearing. `04-round1-drag-turn-far-right.png` | PASS |
| 04-9 | Spring numbers (3.1, D-54, D-56) and the settings struct | Read the code and the logged frames | Drag: 420 / 0.8. Release: 257 / 1 / 12.2. Every spring number in one struct | Release overshoot is 27.4 %. Theory for damping fraction 12.2/(2·√257) = 0.38 is 27.5 %, so the numbers are right. While dragging, the head lags the finger by at most 0.209 rad at 400 pt/s and settles on the target (at most 0.21° past it). `HeadSettings` holds size, 420, 0.8, 257, 1, 12.2 and the camera. **But the drag spring is built as `Spring(mass: 1, stiffness: settings.dragStiffness, damping: ...)` in `HeadView.swift`, so its mass 1 is not in the struct.** The task says "Spring numbers live in one settings struct". | **FAIL (minor, F2)** |
| 04-10 | Reduce Motion (ui-spec 7) | `defaults write com.apple.Accessibility ReduceMotionEnabled -bool true` in the Simulator, then run the same UI test | The head goes back with no wobble | The app logged `reduceMotion=true` on each release. No overshoot in any of the 7 drags (0.0 %). It reaches 1 % in 24 frames (0.4 s), with values such as 0.70, 0.43, 0.22, 0.10, 0.04, ... 0.0. | PASS |
| 04-11 | The drag reads the finger, not the spring (3.2) | Read the code. Logged target vs drawn values | Finger value kept apart. Release sends one clean 0 | `HeadRig.target` is set straight from `DragAngle.angles(...)` on each change and set to (0,0,0) on release. `drawn` is private and used only for drawing. The log shows `tgt` jumping with the finger while `drawn` trails it by up to 0.209 rad. Note for step 2: `rig` is `@State private` in HeadView, so nothing outside can read `target` yet. | PASS |
| 04-12 | **Dark only (D-89): white first frame** | Simulator appearance Light (the default). Terminate, launch, take screenshots as fast as possible (about every 0.45 s) | No white at any time | **White (mean brightness 254 of 255) in 8 screenshots in a row, about 3.1 s, before the dark screen appears.** `04-round1-launch-white.png`. Repeated with appearance Dark: the launch frames are black (0.5) and then #0A0A0B, with no white. **Cause:** `.preferredColorScheme(.dark)` acts only once SwiftUI draws. The launch screen (`UILaunchScreen` in the built Info.plist, with no colour and no `UIUserInterfaceStyle`) follows the system appearance. On Vince's iPhone in light mode the user sees a white flash on every cold launch. It is shorter on a phone than in the Debug Simulator, but still visible. Fixing it probably means an Info.plist / Package.swift setting, which the CLAUDE.md rule says to ask Vince about. | **FAIL (F1)** |
| 04-13 | Neck bends, shoulders still (4.7) | Compare rest and mid-drag frames pixel by pixel (gray, 3x pixels) | Shoulders do not move | The app finds the joints `shoulders\|shoulders/neck` and uses `neck` (index 1), not the fallback. Rows below y ≈ 540 pt (the shoulders) are unchanged (0–2 pixels differ). The top slopes of the shoulders next to the neck (y 493–533 pt) move a little, as `smoothstep` weights in the model are meant to. In the screenshots the neck bends and the shoulder line stays put. | PASS |
| 04-14 | Signs (4.3, mirror choice) | Look at 04-5 to 04-7 | Coder's choice: drag right turns the nose toward the finger, like a mirror | Drag right → yaw + → nose to screen right (the bust's own left). Drag down → chin down. Lean + drag right → top to screen right. All match the comment in `HeadRig.apply` and the signs of 4.3 (yaw + = the user's right, drawn as a mirror). | PASS |
| 04-15 | Frame rate (D-55) | Logged frame times in both UI test runs (about 7,000 frames) | Full rate, no stalls during drags | Median 16.7 ms (60 fps, the Simulator's maximum). The 95th percentile is 16.8 ms in the normal run and 17.9 ms with Reduce Motion. There were no gaps over 34 ms during any drag or spring. All gaps (up to 0.15 s, and 1.39 s once with Reduce Motion) happened at rest, when XCUITest read the view tree or tapped the switch. That most likely comes from XCUITest blocking the app, but I could not prove it. The phone's real frame rate is not testable here, so it is on Vince's list. | PASS in Simulator |
| 04-16 | Loading failure does not crash | Scratch copies: (a) usdz renamed, (b) usdz replaced by 5 KB of random bytes. Build, launch, wait 6 s | No crash, empty space, a log line | (a) Still running. Log: `[Blyndfold:Head] blyndfold-head.usdz is missing`. (b) Still running. Log: `Could not load the head: Failed to import entity from ".../blyndfold-head.usdz"`. The screen shows an empty head space and the switch. `04-round1-corrupt-usdz.png` | PASS |
| 04-17 | Accessibility labels (3.11) | Element tree from XCUITest | Head area and switch have spoken names | `Other, {{21,243.7},{360,360}}, label: 'Head'` (hint in code: "Drag to turn, nod or lean the head."). `SegmentedControl, label: 'Sideways drag'` with buttons `Turn` (Selected) and `Lean`. Note: a VoiceOver user cannot do anything with the head (no adjustable action). No task asks for one, and 3.11 needs VoiceOver only for studying. | PASS |
| 04-18 | Switch carries the shortcut comment | Read ContentView | `// shortcut: stands in for the session's turn/lean hint (4.2), remove in step 3.` | The exact text is there, on the `@State private var sideways` line that drives the Picker, not on the Picker itself. | PASS |
| 04-19 | Hello-world code removed | Read ContentView | Gone | Gone | PASS |
| 04-20 | Larger text | `simctl ui content_size accessibility-extra-extra-extra-large`, relaunch | Nothing breaks or is cut off | Nothing is cut off or overlaps. The segmented control's text does not grow (a standard SwiftUI segmented Picker does not grow). The head is a fixed 360. `04-round1-largest-text.png` | PASS |
| 04-21 | Pausing in the middle: app sent to the background mid-drag | UI test holds a 120 pt right drag for 6 s. After 2 s the shell opens Settings (`simctl launch com.apple.Preferences`). The finger lifts while the app is in the background, and then the test brings the app back | No crash. The head returns to the middle | No frames are drawn while in the background. The release arrived anyway, with `onEnded` logged in the background. On return the first frame still showed yaw 0.635, then the head sprang back with one swing (−0.19) and came to rest at 0. No crash and no stuck head. Cosmetic: the user sees the spring play out on return. | PASS |
| 04-22 | Gesture cancelled by the system (a call, Control Centre pulled down mid-drag) | Not reproducible here: the XCUITest touch always ends normally | Head returns to the middle | **Not tested here.** Code risk: SwiftUI does not call `DragGesture.onEnded` when the system cancels a gesture. Only `onEnded` resets `rig.target` and switches to the release spring, so after a cancel the head may stay turned until the next touch. Added to Vince's list. | NOT TESTED |
| 04-23 | No network / airplane mode, no permission | grep `URLSession\|http` in the app | None | None. No permissions are used. | PASS (N/A) |
| 04-24 | Going back | | | No navigation yet | N/A |

## Differences from the pictures (for later, not a fail of this task)

Task 04 has no picture. ui-spec 4.8 and pictures 13–15 will apply once the manual question screen is built:
- In picture 13 the head and neck fill the 360 x 360 area: the crown is near the top, and the shoulders go off the bottom and fade out ("fades out at the shoulders", 4.8). In this build the whole bust is small inside the area. It is about 330 pt wide and spans y 297–554 pt in a 243–604 pt area, with hard shoulder edges and no fade. The camera numbers (`cameraDistance`, `cameraFieldOfView`, `bustMiddleY`) are in `HeadSettings`, so this is a tuning job for that step.

## Other observations (not fails)

- Reference cycle: the update closure captures `rig` strongly, and `rig` keeps the `EventSubscription`. When the head view appears per question in step 3, each HeadRig and its bust may never be freed. That is for the reviewer.
- The update closure runs and writes `jointTransforms` every frame, even when the head is at rest. That costs a little battery and CPU on the iPhone 13.
- The drag spring has no Reduce Motion variant. Damping 0.8 can carry the head 0.21° past the held target. That cannot be seen.

## Not testable here

- Frame rate, neck look and spring feel on the iPhone 13 (D-55, D-56, 4.7).
- System-cancelled gesture (04-22).
- Swift Playground app on Mac or iPad.
- AirPods motion, camera, vibration and stem presses: not testable here, and not in this task.

## For work/vince-checks.md (iPhone 13)

- [ ] Drag the head around quickly for 10 s: no stutter, no lag behind the finger beyond the soft follow (D-55).
- [ ] Turn, nod and lean: the neck bends, the bottom of the shoulders stays still, and nothing tears or pinches at the neck (4.7). If it looks wrong or is slow, say so: the fallback is to turn the whole bust.
- [ ] Let go after each: the spring back and its one small swing past the middle feel right (D-56: stiffness 257, damping 12.2).
- [ ] Settings > Accessibility > Motion > Reduce Motion on: the head goes back with no swing.
- [ ] Phone in light mode, cold launch (swipe the app away first): is there a white flash? (Expected yes until F1 is fixed.)
- [ ] Start a drag, then pull down Control Centre with the same finger near the top or get a call mid-drag: does the head come back to the middle or stay turned (04-22)?

## Files

- `04-round1-rest.png`: at rest, unmodified build
- `04-round1-launch-white.png`: white launch frame in light appearance (F1)
- `04-round1-drag-turn-down.png`, `-turn-right.png`, `-turn-left.png`, `-turn-far-right.png`, `-lean-right.png`, `-lean-left.png`, `-corner.png`: each strip shows **mid-drag (finger held)**, **the first shot after release**, and **about 2 s after release**, cropped to the head and switch. The middle shot already looks centred because `simctl` screenshots take about 0.4 s; the wobble is shown by the logged numbers in 04-5 and 04-10.
- `04-round1-corrupt-usdz.png`: corrupt usdz, no crash
- `04-round1-largest-text.png`: largest accessibility text size
- Scratch (not in the repo): the UI test project `<scratch>/chk04/uit/`, frame logs `<scratch>/chk04/frames-normal.txt`, `frames-rm.txt`, `frames-pause.txt`, analysis script `<scratch>/chk04/an.py`. `<scratch>` = `/private/tmp/claude-501/s/498723674607/scratchpad`.
