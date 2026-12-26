# Task 49.3: pause, exit card, whole set or missed, Set finished, start page (module 8)

**Goal.** Pictures 16, 17, 28, 67, 68. Read `49-common.md` first. ui-spec 4.9, 4.10, 4.11, 4.26, 3.10, 3.11, 6 (Set finished). engineering-spec 3.4, 3.5, 4.4. Drawings `AskExit.html`, `AskPause.html`, `Scope.html`, `Results.html`, `ResultsAll.html`. D-65, D-72, D-108, D-121, D-130, D-149.

**Files (only yours).** New `Screens/ExitCard.swift`, `PausePage.swift`, `ScopeSheet.swift`, `FinishedPage.swift`, `ResultRing.swift`. `Screens/ContentView.swift`, `StartView.swift`, `SessionPageView.swift`, `App/SessionModel.swift`, `Logic/SessionWords.swift` and its tests. New `Logic/ResultRing...` for the angles of the ring and which part is picked, with tests.

- `ContentView` picks the page. The question stays under it: blurred and dark behind the exit card, so the head does not load again. Each page moves as its section says.
- Exit card: Exit is 56 high (text, the drawing has 54). Other words after the last answer and for picked cards exist in `SessionWords`.
- Pause: cover on the top 557, status bar hidden, the bar of pieces, Keep going 62 high. Exit goes straight to Study.
- Whole set or missed: a sheet over the dimmed start page. No Back button on it: a swipe down or a tap on the dimmed part closes it, and VoiceOver's escape does too. For one card "Only the 1 I missed".
- Set finished: card, ring with gaps, tiles, two facts, the buttons. Tiles pick a part of the ring (0.25 s, others 28%), a tile with 0 does nothing. The ring draws in 0.8 s with the percentage counting ([P]), at once with Reduce Motion. Best run from `score`, streak from `StudyDays` through the store. "1 day" for one. Zero or one kind of answer only: a full ring without a gap.
- `SessionModel`: the cover of the set being played (nil for picked cards: a plain fallback, [P]), the streak, and whether vibration is on for the buttons. "tabs" makes `store` and `keeper` readable and adds `start(_ request: RoundRequest)`: use the same names.
- Start page: plain, with the shared look, every set, Test flashcards and the test pages.
- `SessionPageView` stays only for "Did you mean ...?" until module 14.

**Done means.** Tests pass, types check, 49-common holds, every [P] is listed.
