# Task 27, status (deleted at the end)
- Finished: `brains-5-and-7` merged, nothing left of the way back to an answered question, 455 tests pass on Linux.
- Finished: the known matcher mistakes (task 33).
- Running: check of the states, check of the matcher, review of both. Reports `27-check-states.md`, `27-check-matcher.md`, `27-review.md`.
- Next: fixes, retest, `27-flashcards.md`.
- How to run on Linux: swift.org is blocked here. Swift 6.1.3 comes from Ubuntu's own archive (package `swiftlang` of Ubuntu 26.04), in a separate root folder made with `debootstrap`. `Output/Loudness.swift` needs Apple's Accelerate, so the tests run in a copy outside the repo with a small stand-in for three functions of it, and with `-Xlinker --allow-shlib-undefined`.
