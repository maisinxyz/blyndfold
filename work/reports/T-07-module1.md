# T-07, module 1: the same folders in a normal Xcode app

Checked 2026-12-23 on the uncommitted working tree. Xcode 27.3 (27C47), iOS 27.3 Simulator, iPhone 18 Pro Max. All work was on copies in a scratch folder.

## Verdict

- **Playground in Xcode, and normal Xcode app: PASS.** No Swift file was changed. The project file needed two exclusions first (see "First build failed").
- **Swift Playground app: NOT TESTED.** Version 4.7 is installed. Vince must try it by hand, so T-07 as a whole is still open.

## Checks

| # | Check | Steps | Expected | Actual | Result |
|---|---|---|---|---|---|
| 1 | Folders are the same | `diff -r` of all seven folders, playground against Xcode project | No difference | No difference | PASS |
| 2 | Normal app builds, plain folders | Hand-written `Plain.xcodeproj`, seven synchronized folders, no exclusions, clean build | Builds | **BUILD FAILED**, see below | FAIL |
| 3 | Normal app builds, with exclusions | Exclude `App/Info.plist` and three `.gitkeep` files, build | BUILD SUCCEEDED, no compiler warnings | Succeeded. Only the AppIntents tool line, same as the playground | PASS |
| 4 | Both launch and look the same | Install, launch, wait 10 s, screenshot | Same head and control | Same by eye | PASS |
| 5 | Head loads through `AppFiles` | Probe copies of both, one log line added in `HeadRig.attach` | A path, and nil for a missing name | Both: `<app>/blyndfold-head.usdz`, missing name gives nil | PASS |
| 6 | Neck joint found | Same log line | A `neck` index | Both: `joints=shoulders,shoulders/neck neck=1` | PASS |
| 7 | Neck joint moves | Same probe copies, start target set to yaw 0.8 | Head turns, shoulders still | Both: head turned to screen right, shoulders still | PASS |
| 8 | Dark and orientation settings | Compare the two built Info.plists | Same | Same: Dark, iPhone portrait only, iPad all four, iOS 26.0. They differ only in name, bundle id, icon and accent colour (and I did not compare the `DT...` tool keys) | PASS |
| 9 | Permission text in the playground | Scratch copy, `NSCameraUsageDescription` added to `App/Info.plist`, build, read the built Info.plist | Text is there | `"NSCameraUsageDescription" => "Probe camera text"` | PASS |

Checks 5 to 7 used changed copies of `HeadView.swift`, only to see inside. Checks 1 to 4 and 8 used the unchanged code.

## First build failed

```
error: Multiple commands produce '.../Plain.app/Info.plist'
error: Multiple commands produce '.../Plain.app/.gitkeep'
```

A normal project with synchronized folders copies every non-code file into the app. `App/Info.plist` then clashes with the app's own Info.plist, and the `.gitkeep` files in Inputs, Output and Store clash with each other. In Xcode: untick the app target for these files (Target Membership). The `.gitkeep` files can also go once those folders have real files. This is a project setting; no Swift code is involved.

## Settings that had to move by hand

From `Package.swift` to the target's build settings:
- iOS 26.0, app name, bundle id, version 1.0 and build 1.
- iPhone and iPad, iPhone portrait only, iPad all four. I kept iPad to match the playground.
- `INFOPLIST_FILE = App/Info.plist`, together with `GENERATE_INFOPLIST_FILE = YES`.
- Launch screen, scene and indirect input keys, which the playground adds by itself.
- Swift 5 language mode and the `BareSlashRegexLiterals` feature.
- The two exclusions above.

**Not moved:** the palette placeholder icon and the yellow accent colour. A normal app needs an asset catalog for them. The test app has neither.

## Bundle.main

`Bundle.main` works in both, in Xcode. Both builds put `blyndfold-head.usdz` at the top of the app, so `AppFiles` needs no change. Engineering-spec 9 says "the two types find their resources in different places". That did not hold in this test. It is not known for the Swift Playground app, so I suggest keeping the sentence until Vince has tried it. `AppFiles` is still useful. Not tested: subfolders inside `Resources`.

## Works in only one type

- No Swift code found.
- Settings only: `appIcon: .placeholder` and `accentColor: .presetColor` exist only in the playground.

## Not testable yet or here

- Background audio: not testable yet, not in the project. The key `UIBackgroundModes = audio` did reach the built playground app in a scratch copy. That does not show that audio keeps playing.
- Real permission texts: not testable yet. Check 9 shows only that the text arrives in the app, not that the prompt appears.
- iPhone 13, and signing for a real device: not testable here.
- Drag behaviour: covered by the other checker, not repeated.

## For Vince, by hand

Work on a copy: `Package.swift` says it is generated, and the app may rewrite it.
1. Open the copy of `My App.swiftpm` in Swift Playground and run it. The head should show and the neck should turn while the shoulders stay still.
2. Change any app setting there, then check that `Package.swift` still has the `additionalInfoPlistContentFilePath` and `resources` lines.

## Screenshots and files

Kept outside the repo, because this task allowed only the two reports in it. The folder is temporary and macOS may clear it: `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/tmp.idBqdB2oFv/`
- `all.png`: from left, playground, normal app, playground probe, normal app probe
- `r-pg.png`, `r-xc.png`, `r-pgp.png`, `r-xcp.png`: the same four, full size
- `xc/Plain.xcodeproj`: the working project file
- `xc-fail1.log`: the failed first build
