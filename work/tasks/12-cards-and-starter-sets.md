# 12 Cards and starter sets (module 3), for a cloud session

**Goal:** the card and set types, and the five starter sets as one file that loads.
**Covers:** engineering-spec 6 module 3, 3.3 card types, 3.9 (five starter sets), 4.3 `CardKind`, `Card`, `StudySet`, 7, 9 folder layout, the appendix. D-83, D-131, D-174.
**Branch:** start from `review/module-2` and work on a new branch, `module-3-cards`. Never push to `main`.
**May touch:** new files in `My App.swiftpm/Logic/`, `My App.swiftpm/Resources/`, `My App.swiftpm/Screens/`, `LogicTests/`, and `work/reports/module3-cloud.md`. Do not change files that already exist, except `LogicTests/Package.swift` if the tests need it. `CardKind` already exists: use it.

1. `Card` and `StudySet` as in 4.3. Nothing else from 4.3 yet.
2. `Resources/starter-sets.json`: all 75 cards from the appendix, word for word, in the same order, with fixed ids that never change. No flashcards. Biology 1 to 5 keep their order. Covers: use the names in `ui-kit/covers` if they fit the five subjects, else say so.
3. One loader that turns the file's data into `[StudySet]`, with a clear error for a missing or broken file. No crash. The app finds the file only through `AppFiles`.
4. `Screens/CardListView.swift`: a plain list of every set, question, right answer and wrong answers, so Vince can read all 75. Dark, larger text works, VoiceOver reads each card. Do not connect it to `ContentView`: the lead does that after module 2.
5. Tests: five sets of 15, every id is unique, multiple choice has three wrong answers, this or that has one, true or false is True or False, no empty text, no answer twice in one card, a broken file gives the error, and the file matches the appendix.
6. Fact check: read all 75 as a careful teacher. List every question that is wrong, unclear, or has more than one right answer, with a suggested wording. Do not change the wording yourself: Vince decides.

**Limits:** no third-party packages, no network calls in the app. Linux has no Xcode, SwiftUI or Simulator, so the list screen cannot be built there: say so and never call it tested. If Swift is there or easy to install, run the logic tests, else say they were not run.

**Done when:** pushed to `module-3-cards`, with `work/reports/module3-cloud.md`: what was built, what was tested and how, the fact check list, and what the lead must check on the Mac.
