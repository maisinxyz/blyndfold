# Task 25: fixes from the review, and a plain page with the numbers

**Goal.** Fix what `work/reports/22-review.md` found and give module 7 its plain page, so Vince can test modules 5 and 7. Work in your own worktree, never in `brains`: Vince builds from that folder meanwhile.

## Fixes (failing test first where `Logic/` allows it)
1. **Skip during the finale** also stops the vibration (review 2).
2. **Exit card after the last answer** says "Your answers are saved." (review 3).
3. **Manual mode** says only "You missed 3 last time." (review 4, both specs are changed already). Other modes keep the whole text. For one missed card likewise.
4. **A nod before the first option** is no movement that counts, so no "Yes" shows (review 5). "Previous" waits for module 8.
5. **The sound engine** stops after a session (review 6): `stop()` drops the engine. Never `setActive(false)` (D-90). Check that a sound right after a stop still plays whole, as far as that can be measured without hearing it.
6. **"Whole set or missed" keeps the screen on** (review 7, 3.6 [S]).

## The page "Numbers" (engineering-spec section 6, module 7: "Plain screens show the numbers")
- Opened from a button on `StartView`, plain look as the others. Module 9 replaces it.
- Minutes today, daily streak, best streak if the logic has it, days studied this month, this month as a grid that starts on the phone's first day of the week with matching day letters, top sets for week, month, year and all time.
- **Reset stats** with the words of ui-spec "Reset stats" ("Start over?"), asked first, and a way out. Afterwards the numbers and the start buttons show the new state at once.
- All calculations exist in `StudyDays`, `Stats` and `Store.resetStats()`. The page calculates nothing itself. Pass the phone's calendar.
- VoiceOver: the grid reads as day and minutes, not as loose numbers. Larger text works.

## Rules
- **Nothing may be heard on Vince's Mac.** Simulator runs only with a temporary muted copy (Apple voice, `SoundPlayer` and Phonon at volume 0), checked before each run.
- Vince may be building in Xcode: before each build, test or Simulator run, wait until no other `xcodebuild` or Xcode build runs. One at a time. About 22 GB is free: delete your build data afterwards.
- `-packageAuthorizationProvider netrc` on every `xcodebuild`, so the Mac does not ask for the GitHub login. The voice model is not in a new worktree. The app builds without it, that is fine.
- Leave the voice test files alone, except for muting in the temporary copy.

## Done means
All logic tests pass, builds for iPhone and Simulator without new warnings, the page was looked at in the muted Simulator at normal and largest text size, with a week starting on Sunday and on Monday, and after a reset. Add to `work/vince-checks.md` the iPhone checks for modules 5 and 7, in short plain words, including the "Suspected" list and what Skip in the finale should feel like. Report what changed, new [P], and what is unsure.
