# 39 Reading the rest: Screens, App and the four Output files

2026-12-25, branch `read-rest-5-7` from `brains-5-and-7` (c864d49). Only read: no build, no Simulator, no iPhone, no sound. All paths are inside `My App.swiftpm`.

## Verdict
Nothing must be fixed. One thing should be, and it was already in `22-review.md`. The buttons behind the pause page: the code is right and the test tool misled.

## Must
None found.

## Should
1. **VoiceOver talks over the question after a page.** `Screens/SessionPageView.swift:16`, and Skip in `Screens/QuestionView.swift:38`.
   - **Effect:** a blind student presses Keep going, The whole set, Study again or Study missed. VoiceOver reads the next thing on the screen while the app's voice reads the question. The start buttons (`StartView.swift:23`) have the trait against this, these do not.
   - **Smallest fix:** on the page buttons `.accessibilityAddTraits(button.action == .exit ? [] : .startsMediaSession)`, on Skip `.accessibilityAddTraits(.startsMediaSession)`.
   - **Not solved by it:** line 19 moves VoiceOver to the title "You missed 3 last time" just when the voice says the same. Only the iPhone shows how bad that is (already in `vince-checks.md`).

## Small
| # | Where | Effect on the user | Smallest fix |
| --- | --- | --- | --- |
| 2 | `Screens/HeadView.swift:57` | The hint says "Drag", but with VoiceOver on a plain drag does nothing: you must double tap, hold, then drag. The answer buttons do work | "Double tap and hold, then drag to turn, nod or lean the head." VoiceOver is the only reader of this hint |
| 3 | `Screens/HeadPanel.swift:21`, `HeadView.swift:56` | Said almost twice: "Drag the head", then "Head, drag to ..." | `.accessibilityHidden(model.read == nil)` on the words. Run the drag tests after it, they find these words |
| 4 | `Screens/QuestionView.swift:16` | "A file could not be saved" stands above the question. If the page scrolls (large text), the next question scrolls past it | Put `.id("top")` on the page's content in `PlainPage`, or leave it for module 8 |
| 5 | `Screens/QuestionView.swift:60`, `:68` | Largest text on a 390 wide iPhone: "photosynthesis" is, by calculation, wider than the line and breaks in the middle of the word. Nothing is lost | None now. Look at it in the Simulator check |
| 6 | `Output/PhononVoice.swift:161` | If the model really hangs, it is asked again for every text: 4 s of silence each time, then Apple's voice. Phonon does one text at a time, so it stays stuck until the app is closed | None now. If the log ever shows it: use Apple until the next start after two in a row |
| 7 | `Output/PiecePlayer.swift:70`, `SoundPlayer.swift:47` | Starting the sound happens on the main thread. After 30 s of pause, Keep going starts two engines, so the screen can stop for a moment. How long is not measured | Measure on the iPhone 13 first |
| 8 | `Output/PhononModel.swift:17` | `load()` itself does not stop a second load. Nobody can cause it today: it is called once at the start, and its button shows only when nothing loads | `guard !isBusy, !isLoaded else { return }` |
| 9 | Test pages: `VoiceTestView.swift:71` and `:96`, `SoundCheckView.swift:83` | The spinner has no name. The text field is probably lower than 44 points. VoiceOver talks over the sounds, and "Wrong" is there three times, told apart only by the section title | None: both pages go away |

## Question 2: buttons behind the pause page
**The code is right, the tool misled.** `ContentView.swift:31` hides the whole question view while a page is up, and line 30 stops touches.
- `module1-round3.md`, point 7, already found this: the UI test tool also listed a test element that was marked hidden, so it "cannot judge this". A walk through the app's own tree, which VoiceOver reads, did not list it. `module2-round1.md` saw the same with Head.
- Back, Pause, Skip and "Drag the head" have no accessibility setting that could bring them back. Only Head has one of its own (`HeadView.swift:58`, `accessibilityHidden(false)` once loaded), so that line cannot explain the other four.
- `34-mac-check.md` does not name its tool, so this is the likely answer, not proof. **Change nothing.** Proof: point 9 of the voice in `vince-checks.md`, or walk the app's own tree again in a scratch copy.
- If VoiceOver on the iPhone does read them: put `.accessibilityElement(children: .contain)` before line 31. If it reads only Head: take line 58 out of `HeadView` and use `.accessibilityHidden(!loaded || model.state.page != nil)` in `HeadPanel` instead, with `loaded` passed up.

## Question 3: the four Output files
| Looked for | Found |
| --- | --- |
| Main thread stalls | Copying, preparing and loading the model run away from it. Per piece of sound there is only a small copy. Left: starting the engines, small 7 |
| Deleted folder still in use | Not by a voice that reads: `phonon` is set only after everything worked, and only a failed load deletes. If a model loads but fails at `setVoice` (`PhononModel.swift:76`), Phonon frees it on its own queue while line 62 deletes. iOS keeps open files readable, so I expect no harm. That part of Phonon is closed, so not proven |
| Second load at the same time | Not possible today, small 8. The second try waits for the first to fail |
| Timers after the engine was made again | None. A new text cancels the rest timer (`PhononVoice.swift:89`), the end of a text cancels the give-up timer (`:168`), and `SoundPlayer` cancels its timer whenever it lets go of the engine (`:63`). A cancelled timer checks again before it acts. Late news about an old engine is ignored, because both players compare the engine |
| Retry after other headphones | The old engine is gone before the retry starts, and it happens once |

## What is right
- Every button has words. The only pictures without a name of their own are decoration and hidden.
- Right, Wrong, Reading and Current are words with a sign, today in the month has a box, bold and "Today". Colour is never alone.
- All pages scroll and no text has a fixed height. Where text stays on one line (top row, month, words above the head) it shrinks, and the first two show it large when held.
- Buttons ask for at least 44 points; the Mac check measured rows of 44.
- Reduce Motion: scrolling jumps, the head goes back without a wobble, only fades are left. The sheets are iOS's own.
- `App/`: nothing found.

## Not checked
Everything that needs a run: real sizes at the largest text, VoiceOver, how long the engines take, the real Phonon. I did not read `Logic/` and `Store/` for mistakes, only where the screens use them.
