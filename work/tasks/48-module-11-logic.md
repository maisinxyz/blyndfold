# Task 48: the logic of module 11, the first run

Branch `module-11-logic`, from `next-base`. No screens: only `Logic/`, `Store/` and tests. The app does not change yet.

**Goal:** everything of the first run that needs no SwiftUI, so the screens stay thin: what comes when, all words, the warm-up played by the session engine, the walkthrough, the first five Biology questions, the banner, and the head data.

**Spec:** engineering-spec 3.7, 4.3 (HeadProfile, AppState, "The first five Biology cards ..."), 4.5 ("source's default, then head profile, then strictness"), 4.6, 7 (First run, Head data). ui-spec 4.18 to 4.22 and 4.1, 4.17. D-24, D-82, D-123, D-124, D-127, D-133 to D-137, D-142, D-146, D-151, D-152, D-158, D-175. **Pictures** (for the words only): 31 to 44, 54, 56 to 60.

## Parts, each on files of its own
**A. Warm-up** (`Logic/WarmUp*.swift`, engine only through `SessionSettings`)
- The six questions with ids, words left and right, hints per mode (AirPods and camera, manual; scenes 5 and 6 change every 2.3 s, starting on the first option), answered words "Right" / "Not that one", the next scene after 1.25 s.
- Played by the same `SessionEngine`. Differences are settings of the engine, not a second engine: no confirming, no practice, never a pause after silence (the hint is spoken again after every 8 s), fixed order of cards and options, nothing saved to Stats, places, difficulty, streak or `lastStudied`.
- Skip leaves the whole warm-up. Leaving the app and other pauses: as in a session. A judge must never be stuck.
- Results: right "6 of 6", average answer "1.8 sec". They count real answers. "Do it again" starts it anew.

**B. Head data** (`Logic/HeadProfile*.swift`, `Store/Store+HeadProfile.swift`, `head-profile.json`)
- `Move`, `HeadProfile`, a collector that takes the movements that counted (peak, length, mode), and the limits by the formulas of 3.7. Manual teaches nothing. AirPods and camera stay apart. A missing movement uses the default.
- Saved when the warm-up ends, nothing after Skip. A redo replaces only when it is finished, and only the mode it was done in [P]. A damaged file: as the other files.
- Not connected to a sensor: there is none before modules 14 and 15.

**C. Walkthrough and the order of the first run** (`Logic/FirstRun*.swift`, `Logic/Walkthrough*.swift`)
- Where the app opens: welcome at every launch, then warm-up, walkthrough or Study, from `AppState`. The app can be closed at any point: write down and test where it opens then [P].
- Nine steps: screen, title, text (by mode, and "Take a rest" while there is no game), what may be tapped, "1 of 9". Any other tap does nothing. Skip goes to Study from every step.
- Replay from Settings, and Redo the warm-up: a replay shows built-in example data and ends on Study without a round. Say where a redo ends [P]. The rows are in `SettingsRow` already.
- The example data for the screens behind: a new user (0 day streak, card 1 of 15, all sets new, only Premade sets), and example numbers for Stats in step 6 as in picture 59.

**D. The first round and the banner** (`Store/SessionKeeper*`, after item 1 of task 47 is merged)
- Cards 1 to 5 of the Biology starter set, in order, no practice. The round ends and counts as a round, but the place stays with `position` at card 6. Study then shows card 6 of 15, Continue goes on at question 6 of 15, and its score counts the 10 that are left. No saved format is changed.
- The user deleted or edited Biology before (a replay, a new version): never stuck, nothing lost.
- The banner shows once, only after this round. Skipped walkthrough: Biology is a normal set of 15 and the banner never shows.

**E. The time test:** the whole first run in manual mode with a fake clock and the length of the texts estimated. Budget per part as in 3.7. Over 180 s fails.

## Done means
- Every test passes, no warnings, no test dropped. All new numbers in settings structs, every choice marked [P] and listed.
- A reviewer who wrote none of it has read it, and its list is dealt with.
- `work/reports/48-module-11-logic.md`: what the screens must call, every [P], what needs Vince.
