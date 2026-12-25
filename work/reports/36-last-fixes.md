# Task 36: the last fixes for modules 5 and 7 and the voice

2026-12-24, cloud run on Linux, branch `last-fixes-5-7` (from `brains-5-and-7`). Not merged. One coder and one reviewer, one at a time.

## In short
The four fixes for the voice and the sounds are in. The lost Skip taps were not a mistake: no tap is lost. For VoiceOver and the build warning nothing was changed, because neither can be proven here. The review found nothing that must be fixed (`36-review.md`). **The app was not built: there is no Xcode here.**

## Each point
| Point | Result |
| --- | --- |
| 1. A load that fails | **Fixed**, not tested. The app deletes only Phonon's own folder and loads once more with a new copy. Choosing the voice is part of that second try: from the review, read by the lead only |
| 2. The time limit of the voice | **Fixed**, tested. It counts from the end of the sound that still waits, plus 4 s, also when all is made. Two named timers, and the reading loop is its own function |
| 3. Other headphones | **Fixed**, tested with stand-ins. Zoey reads that text again once, then Apple's voice |
| 4. The sounds' engine | **Fixed**, not tested. It rests 30 s after the last sound, as the voice does |
| 5a. 15 taps on Skip, 9 counted | **No mistake, nothing changed.** Skipped cards come back as practice after 3 to 5 cards (3.4), and skipping practice does not count again. A new test plays Chemistry 200 times: every tap goes on exactly one card. 144 times it ended just as on the Mac: 9 skipped, question 10. The test is of the engine, not of a real finger |
| 5b. VoiceOver behind the pause page | **No cause found, nothing changed.** `ContentView` hides the question in the normal way. What to try is below |
| 6. Warning about `Assets.xcassets` | **Nothing changed.** Likely cause: the target takes the whole folder (`path: "."`), and `appIcon` adds the same file again. Likely fix: `exclude: ["Phonon", "Assets.xcassets"]` in `Package.swift`. It could lose the icon in Swift Playground, so try it in a copy, in both programs |

## Tests
- **417 logic tests pass** on Linux with Swift 6.1.3, no warnings. It was 409 before. Apple's Accelerate was replaced by a small stand-in in a copy, not committed.
- The reviewer broke the code in 12 ways. 11 made a test fail, the other one changes nothing you can notice.
- `PhononModel`, `PhononVoice` and `SessionVoice` were also checked for compile errors in Swift 5 and 6 mode, with stand-ins for Apple's parts and Phonon.

**Not run:** Xcode, the real Phonon, the Simulator, an iPhone, Swift Playground, the drag tests. No automatic test covers `PhononModel` and `SoundPlayer`.

## Built as [P]
- The 4 s now count from the end of the waiting sound.
- Zoey tries again once per text after other headphones.
- The sounds rest after the same 30 s as the voice.
- Any failed load gets a new copy, also one that failed for too little memory. That try is as slow as a first load.

## What the Mac must still do, when Vince allows it
1. Build for the iPhone, and look for warnings in the four changed `Output` files. Run `swift test` with the real Accelerate, and the drag tests in the muted copy.
2. VoiceOver point: pause, then step through the page with Accessibility Inspector. Expected: only "Paused", the question number, Keep going and Exit. If the question's buttons are read, try one at a time: take `.accessibilityHidden(!loaded)` off `HeadView`, or put `.accessibilityElement(children: .contain)` right before `.accessibilityHidden` in `ContentView`. Same for the exit card.
3. What the Mac check left out: Reset stats, "The whole set" on the missed sheet, the voice test page, whether Phonon really loads, largest text, Reduce Motion, button labels, iPad.
4. The `Assets.xcassets` fix, in a copy.

## What Vince must still do
Nothing now. After the Mac check: `work/vince-checks.md`, modules 5, 7 and the voice. New there: skipping fast, and points 6 to 9 of the voice. `module5-7-report.md` explains what was built.

## Questions for Vince
None of them blocks anything.
1. May the Mac be used once for the build and the checks above? Without it modules 5 and 7 cannot reach your test.
2. When you connect other headphones, Zoey begins that text again from the start. Is that what you want?
