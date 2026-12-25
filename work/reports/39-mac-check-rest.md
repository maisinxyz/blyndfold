# Task 39: the rest of the Mac check of modules 5 and 7 and the voice

2026-12-25, branch `check-rest-5-7` (from `brains-5-and-7`, c864d49). iPhone 16e Simulator (390 x 844), iOS 27.3, muted copy of the app (all three volume lines checked by grep before the install).

## Verdict: not passed. Stopped early, Vince wants local work to stop

No mistake was found in what ran, but almost all of the list was not run.

## What ran
| Check | Steps | Expected | Actual | Result |
| --- | --- | --- | --- | --- |
| Build | `xcodebuild`, Simulator, arm64, with the voice model and PhononCore | succeeds, no warnings | succeeds. No Swift warnings. "Skipping duplicate build file ... Assets.xcassets" is still there, and Xcode's own AppIntents line | **Fail** on "no warnings" (known since 34 and 36) |
| 1, part: a session started at once | delete and install the app, launch, tap Biology straight away, skip to a multiple choice card, watch 25 s | the session goes on | question 1 came, two skips, "Mitochondria" showed Reading, then Current, then Reading again, "Down and let go: pick" appeared | Pass |
| App log after the first of these runs | `log show`, subsystem Blyndfold | no errors | no lines | Pass (that run only) |

The first of two runs of the session check stayed on a "This or that" card for 40 s, where nothing on screen changes while reading, so it showed nothing either way.

**Seen, not confirmed:** right after a fresh install the test tool could not act for several seconds after the tap on Biology (question page reported after about 18 s, which includes the tool's own waiting). It may be the first load keeping the app busy, or only the tool. Not timed properly. Worth a look: tap a set at once after a fresh install and watch.

## Not run
- 1, rest: whether Phonon loads on a fresh install and what the voice test page status says; which voice read; the kill at 1, 2 and 4 s; the half copy made by hand; saved sets and progress after that.
- 2: voice test page, its looks and buttons.
- 3: Reset stats, Cancel and confirm.
- 4: "The whole set" on the missed sheet.
- 5: VoiceOver reach behind the pause page and exit card. **Still open: it is not known whether Back, Pause, Skip and Head can be reached.**
- 6: button labels, largest text size, Reduce Motion.
- 7: iPad Simulator.

## Not testable here
Hearing the voice and sounds, AirPods motion and stem presses, camera, vibration.

## Cleanup
My Simulator (blynd39), app copy, build output and temporary UI tests are deleted. Nothing else on the Mac was changed.
