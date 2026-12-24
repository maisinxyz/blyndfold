# Task 27, cloud: the rules of module 6, spoken flashcards

**Goal.** Flashcards in a session and the matching of speech, as pure tested Swift. The Mac adds the microphone and the screen after Vince has passed module 5.
**Branch:** `module-6-logic`, from `brains-5-and-7`. **Report:** `work/reports/27-flashcards.md`.
**Read:** CLAUDE.md, engineering-spec 3.2, 3.3 (Flashcards, speech, no microphone), 3.4, 3.5, 4.2 to 4.4, 7, 11. The flashcard parts of ui-spec 4. `work/decisions.md`. The code in `Logic/SessionEngine*`: look for `MODULE 6`.

1. **`SpeechMatcher`**, exactly the rules of 3.3. Stems, word kinds and near synonyms come from Apple's NaturalLanguage, so they sit behind a protocol. Test it with a fake that holds real words, and with 60 or more pairs of card and spoken answer that a person would call right or not: short terms, spelling, numbers as digits and as words, "not", filler words, plurals, long meanings, empty text, other scripts.
2. **The flashcard states** in the engine, every flashcard cell of 4.4 and the steps in 3.3: which side is shown, listening, right, not quite, quiet, flipping, skipped, no microphone with Knew it and Missed it. Listening is a protocol like `Speaking`, with the same kind of promises in its comments (exactly one end, late reports are ignored, stop works at once). The voice and the microphone never run at the same time.
3. `SessionRound` lets flashcards through. Saving, score, difficulty, practice, Previous question, pause and resume work with them. The other three card types behave exactly as before: all existing tests stay green, unchanged unless they say that flashcards are left out.
4. The small set of test flashcards the module asks for, as a test fixture, and proposed as a list in the report. Not in `starter-sets.json`.
5. In the report: the exact protocols the Mac must fill, with what to test on the iPhone, and which of T-02 and T-15 each part waits for. Do not build on those tests.

## Rules for a cloud task
- Linux: no Xcode, SwiftUI, Simulator or Apple-only frameworks. What was not run is called not run. Swift 6.1.3 worked last time.
- `Logic/` and `Store/` have no SwiftUI, sensors or Apple-only frameworks. Something only Apple has goes behind a small protocol with a fake in the tests, and the report says what the Mac must write.
- Every tunable number in a settings struct. Failing test first. No third-party packages.
- Existing files: only the smallest needed change, named in the report. Never the specs, `CLAUDE.md`, `Package.swift`, `Screens/`, `App/`, `Output/` or `work/decisions.md`.
- On the Mac, task 25 now changes `SessionEngineAnswer`, `SessionEngineStartAndEnd`, `SessionState`, `SessionWords`, `SoundPlayer` and `StartView`. Do not fix the points of `work/reports/22-review.md` too.
- Unclear in the spec: the smallest safe choice, marked [P], in the report under "Questions for Vince", in short plain words with what is built now. Change nothing marked [S].
