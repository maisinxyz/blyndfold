# Module 3, round 1 (checker)

Branch origin/module-3-cards, own copy. iPhone 18 Pro and 17e Simulators, iOS 27.3. DONE: all 8 pass. Nothing open.

## Where things stand
| No. | Check | Result |
| --- | --- | --- |
| 1 | Tests and warnings | pass |
| 2 | List content | pass |
| 3 | Done, swipe down, reopen | pass |
| 4 | Nothing behind the sheet answers | pass |
| 5 | Same places as module 2, four drags | pass |
| 6 | Largest text, both iPhones | pass |
| 7 | Accessibility labels | pass |
| 8 | Missing and broken file | pass |

## First pictures
module3-main.png, module3-list-top.png, module3-list-middle.png, module3-pages.png (every page of the list).

## 1. Tests and warnings: pass
73 of 73 in `swift test`. App build succeeded, no compiler warnings (only the Xcode tool note "Metadata extraction skipped, no AppIntents.framework dependency found").

## 2. List content: pass
Steps: open "Read the questions", swipe up page by page to the end (26 pages, module3-pages.png).
Expected: five sets of 15, every question and answer as in starter-sets.json, title and Done usable.
Actual: the elements on screen are five headers and 75 cards, in order, with text equal to the JSON. OCR of the pages agrees (only miss: the small line "2. True or false" of Biology 2, which is visible in module3-list-top.png). Done was hittable on every page, "Questions" readable. The JSON equals the appendix (swift test).

## 3. Done and swipe down: pass
Done closes; swipe down on the list at the top closes (slow and fast); scrolled, a swipe down on the list scrolls and one on the title bar closes; a small pull stays open; reopen works and starts at the top; the sheet survives Home and return; 5 open and close cycles; a double tap on the button leaves one sheet; a drag afterwards reads "Next".

## 4. Nothing behind answers: pass
Steps: choose "This or that", open the list, scroll, drag left, right, up and down where the head is, tap and drag where the switch is, Done.
Expected: no new label, same card type. Actual: as expected. A drag down from the head's place with the list at the top closes the sheet and reads nothing.
Two fingers (can be done in the Simulator): finger on the head, second finger taps "Read the questions", first finger lifts with the list open. Nothing is read, the next drag reads "Next". Control with the second finger on an empty spot: the first finger is read.
Confirmed with log lines added to a throwaway copy of the app (not to the repo): head began, button, list open, head ended, and no movement after it.
Test tool note: the second finger's tap on the button arrives about 0.07 s after the first finger lands, whatever delay was asked for. So "held still for a while, then the list opens" could not be made, only "list opens right away". That explains an earlier run that read nothing where I expected "Next".

## 5. Places and drags: pass
Module 2 and module 3 builds on the same Simulator (module3-vs-module2.png): the words, head, head area and switch have identical frames, and the only pixels that differ are in the rows of the new button (2321 to 2471 of 2622).
Drags on module 3: left ("Previous"), right ("Next"), right in True or false (turns, no answer), lean left, lean right: pass. Down ("Repeat"): failed once with load average 14 to 16 (screen showed "Yes", head at rest), passed on repeat. That reading code is from module 2.

## 6. Largest text: pass
iPhone 18 Pro and iPhone 17e (the smallest installed, 390 by 844), largest accessibility size. The list wraps, nothing is cut off, Done and the title stay usable. 17e: every page to the last card looked at (module3-largest-17e-pages.png, 90 pages). The button does not cover the switch (17e: switch ends at 671 points, button starts at 719; 18 Pro: 693 and 748).
Cosmetic, not a fail: on the 17e, Chemistry 8 wraps so that "?" stands alone on its own line. Long words are hyphenated ("photosyn-thesis", "chromo-somes"). The switch's own words do not grow (system control, module 2).

## 7. Accessibility labels: pass
The app's own accessibility tree (read by a few lines added to a throwaway copy, the same objects VoiceOver reads): "Read the questions" and "Done" are buttons; Biology, Chemistry, Physics, Geography, History and Questions are headers; 75 card elements, one per card, such as "Card 1, This or that / Which is usually bigger? / Right: A bacterium / Wrong: A virus"; no separate "Right:" or "Wrong:" stops.
Not testable here: VoiceOver spoken aloud and the rotor by hand.

## 8. Missing and broken file: pass
Steps: in the installed app, delete or overwrite starter-sets.json, open the list, Done, open again (module3-errors.png, left to right).
Expected: a clear error, no crash. Actual: deleted: "The starter sets are missing."; not JSON, cut off at 3000 bytes, and a set with fields missing: "The starter sets could not be read."; no crash, Done works.
Also seen: a file that is valid but empty ([]) gives a blank list with no message. The shipped file is covered by the tests, so this cannot happen by itself; noted, not a fail.

## Other checks
- Reduce Motion on (17e): open, close with Done and by swipe, reopen, drag afterwards: pass (same steps as number 3).
- Going back and pausing: covered in number 3 (small pull, Home and return, repeated open and close).
- No permission: the app asks for none. No network: no network code in the app. Airplane mode itself is not testable here.
- "Vince has read the 75 questions" (module 3 done-when) is still his to do.

## Differences from ui-spec.md
The list has no approved picture and is a stand-in [P], so these are listed, not failed.
1. System text styles, not the sizes and spacing of 3.3 (set name is a system title, not 44/800).
2. Plain #0A0A0B, no Dots background (3.2).
3. The sheet is the system sheet, not the style of 3.10 (#1C1D22, top corners 30, line on top).
4. "Read the questions" and "Done" are system buttons, not the quiet button of 3.7 (#131417, #33353C outline, 52 high, 17/600).
Matching: side margin 24, 8 between rows, row corner 20, #131417 rows with #2B2C30 outline, wrong answers #E79A9E with the word "Wrong:".

## Not testable here
AirPods motion, camera, vibration, stem presses, VoiceOver spoken aloud, airplane mode, a real finger on the iPhone.
