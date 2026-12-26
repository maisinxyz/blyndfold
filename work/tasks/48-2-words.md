# Task 48.2: Apple's word list, the test flashcards and the plain flashcard screen (module 6)

**Goal.** A flashcard can be studied on the plain screens, by speaking or with Knew it and Missed it.

**Read.** engineering-spec 3.3, 3.11, module 6. ui-spec 4.25 for the words only: the looks come in module 8. `work/reports/27-flashcards.md`, "What the Mac must do" 2 and 3, and "Test flashcards". `Logic/SpeechPorts`, `SpeechMatcher`, `SessionEngineFlashcard`, `SessionWords`, `App/SessionModel`, `Screens/QuestionView`, `StartView`, `PlainPage`. D-161, D-162, D-164.

**Files.** New `Inputs/AppleWords.swift`, `Logic/TestFlashcards.swift`, `Logic/KeeperSwitch.swift`, `Screens/PlainFlashcardView.swift`, `Screens/WordDistanceView.swift`. Change `App/SessionModel.swift`, `Screens/QuestionView.swift`, `Screens/StartView.swift`, and the tests that use the old `TestFlashcards`. Another helper writes `Inputs/SpeechListener.swift` (`final class SpeechListener: Listening`, `init()`) and in `AudioSession` a static `recordsToo: Bool` (play and record while true) at the same time: use these names, do not write them.

- `AppleWords: WordKnowledge`: `NLTokenizer` or `NLTagger` for the words, lemma and kind, always English. "3.5" and "1,000" stay one word. Names are nouns. `NLEmbedding.wordEmbedding(for: .english)`: ask `contains` for both words first. The embedding loads once.
- `TestFlashcards` moves from the tests to `Logic/` with fixed ids, the same cards. It is never in the user's sets: not in `Store`, not in `starter-sets.json`.
- A round of test flashcards saves nothing: no session, no streak, no missed cards. `KeeperSwitch` is a `SessionKeeping` that hands on to the real one, or drops everything while a test round is played, and gives a fitting `nextRound` for the test cards. With tests.
- `SessionModel`: gives `speech` to the engine. Sets `AudioSession.recordsToo` before a round that holds a flashcard, and back after it. A button "Test flashcards" on `StartView`, marked as a shortcut like the others. The line "Flashcards are left out for now" goes.
- `PlainFlashcardView` in `QuestionView` when the card is a flashcard: `flashcardLine`, `shownSide` (never `card.prompt`: that can be the answer), a tap on the card calls `engine.tapCard()`, `heard` with matching words bold, `flashcardStatus`, `flashcardButtons`. No head. Larger text, VoiceOver labels that never give the hidden side away.
- `WordDistanceView`: a plain page, shortcut, that prints the distance of the pairs in `FakeWords`, 20 opposites such as hot and cold, and kilogram and gram, and the words, stem and kind of a few test texts, so Vince or the Mac can copy them. Pairs live in the page.

**Done means.** All tests pass. App files pass `swiftc -parse` and were read line by line for compile errors. The other card types do exactly the same as before. Every [P] is listed.
