# Task 27, status (deleted at the end)
- Finished: `brains-5-and-7` merged, nothing left of the way back to an answered question, 455 tests pass on Linux.
- Running: the known matcher mistakes, `work/tasks/33-matcher-round-2.md`.
- Next: one full check and one review of matcher and flashcard states, fixes, retest, `27-flashcards.md`.
- How to run on Linux: swift.org is blocked here. Swift 6.1.3 comes from Ubuntu's own archive (package `swiftlang` of Ubuntu 26.04), in a separate root folder made with `debootstrap`. `Output/Loudness.swift` needs Apple's Accelerate, so the tests run in a copy outside the repo with a small stand-in for three functions of it, and with `-Xlinker --allow-shlib-undefined`.
