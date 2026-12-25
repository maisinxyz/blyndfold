# Task 34: Mac check of modules 5 and 7 and the voice

2026-12-24, branch `check-5-7-mac` (from `brains-5-and-7`, bd9a9e1). iPhone 16e Simulator (390 x 844), iOS 27.3, muted copy of the app (all three volume lines checked by grep before runs).

## Verdict: not passed yet. The check was cut short (usage limit)

What ran passed, except the points under "Failed or open".

## Passed
| Check | Steps | Result |
| --- | --- | --- |
| Logic tests | `swift test` in `LogicTests/` | 399 tests pass, no warnings |
| Build | `xcodebuild` for the Simulator, arm64 | succeeds, one warning, see below |
| Drag tests | all 28 of `work/ui-tests`, parts of 3 or 4 | 28 pass |
| Start right after launch | close, open, tap Biology at once | question 1 at once, no hang |
| Biology, whole round | right, wrong, skip to the end | Set finished: 67%, 10 of 15 right, 2 wrong, 3 skipped. Matches what was tapped. "Study 5 missed" |
| Practice | missed questions in that round | came back, "Question 7 of 15" stayed, score and Numbers not changed by them |
| Wrong answer | tap False on question 2 | only the picked answer is marked "Wrong" |
| Pause, Keep going | Pause at question 4 | pause page, then question 4 again |
| Exit card, Keep studying | Back | card with the right words, same question after |
| Leave the app | Home, come back, Keep going | was paused, goes on |
| Force quit, Continue | terminate, launch, tap Biology | "Continue, question 5 of 15", opens question 5 |
| First and last option | drag right 3 times, left 4 times | stays at the last and the first option, question number never goes down |
| Missed sheet, only missed | Done, Biology, "Only the 5 I missed" | "You missed 5 last time", then 5 questions, 80% |
| Study missed, Study again | from Set finished | 1 question, then "100%", then 15 questions, then Exit shows "Continue, question 1 of 15" |
| Numbers | open after the rounds | Biology 21 questions (15+5+1), 15 right, 3 wrong, 3 skipped. Chemistry 9 skipped. Today 3 minutes, streak 1 day. All match |

## Failed or open
1. **Build warning** (done means: no warnings): "Skipping duplicate build file in Compile Sources build phase: .../Assets.xcassets". Known since the icon (ai-log, 2026-12-23), still there. The other line, "Metadata extraction skipped, no AppIntents.framework", is Xcode's own.
2. **Skip taps possibly lost, not explained.** Steps: tap Chemistry, then tap Skip 15 times, one straight after the other (test tool), wait 1 s. Expected: Set finished. Actual: "Chemistry, question 10 of 15", only 9 skipped (Numbers agrees: 9). Not investigated: it could be the app ignoring a Skip or the test tool's taps not landing. Someone should repeat it by hand and watch the number.
3. **VoiceOver may reach buttons behind a page, not confirmed.** With the pause page or the exit card up, the accessibility tree still lists Back, Pause, Skip, "Drag the head" and Head, although `ContentView` hides the question view. Expected: only the page's words and buttons. VoiceOver itself is not testable here; Vince can swipe through the pause page on the iPhone.

## Screens against ui-spec
The screens are the plain ones; module 8 and 9 build the pictures, so none matches and no overlay was made. Seen differences, normal text, against 4.6 and 4.9 to 4.11 and 4.26:
- Question: text buttons Back, Pause, Skip in a top row; no logo, no mode switch, Skip not at the bottom; rows 44 high instead of panels; marks as words; a hint line and the head (manual mode).
- Exit card and Pause: full plain pages, no card, cover, blur or bar; status bar shown on Pause.
- Set finished: plain text, no back arrow, ring, tiles, best run, streak or "See answers".
- Whole set or missed: a full page with a "Back" button, not a sheet over Study with swipe down.

## Not run
- "The whole set" from the missed sheet.
- Reset stats (Cancel and confirm).
- Voice test page; whether Phonon really loaded and which voice read (only that nothing hung).
- Largest text, Reduce Motion, accessibility audit of button labels, VoiceOver.
- iPad Simulator.
- Airplane mode / no network. No permission: nothing in the app asks for one yet.

## Not testable here
Hearing the voice and sounds, AirPods motion and ears, camera, vibration, stem presses.
