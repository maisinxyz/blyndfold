# 13 Build and connect the card list on the Mac (module 3)

**Goal:** the list from the cloud builds, and Vince can open it on his iPhone to read all 75 questions.
**Covers:** engineering-spec 6 module 3. Points 1, 2 and 8 of "What the lead must check on the Mac" in `work/reports/module3-cloud.md`.
**May touch:** `Screens/CardListView.swift`, `Screens/ContentView.swift`, and `Logic/StarterSets.swift` only if it does not build.

1. `swift test` passes and the app builds without compiler warnings. Fix what does not build, with the smallest change.
2. A plain button on the test screen, "Read the questions", opens the list as a sheet with a clear way to close it. A stand-in, removed in module 5 [P]. The head does not move or shrink because of it.
3. While the list is open, nothing behind it answers.
4. Do not change any question. Vince decides on the fact check.

**Done when:** all tests pass, no warnings, and the report says what must be looked at on the Simulator.
