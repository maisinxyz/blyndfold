# Check: the flashcard states of the session engine (task 27, points 2 and 3, and task 30)

2026-12-25, commit 9f5b423, Linux, tests run in a private copy. SpeechMatcher not checked. No screens, so no screenshots.

**Verdict: FAIL on one point (finding 1, 3.3 step 5).** Everything else that can run here passed.

## Findings, by weight

### 1. Medium, FAIL: if the listener reports `finished` with nothing heard, the 8 seconds are cut short
- Steps (engine with `FakeListener`): flashcard, let it be read, 1 s, listening. After 0.5 s end listening with `.finished`. Let it be read again, 1 s. End with `.finished` again at once.
- Expected (engineering-spec 3.3 step 5, 4.4 "8 s of nothing"): quiet for 8 s, read once more; quiet again, pause.
- Actual: read again after 0.5 s, then paused at once. The user had about half a second of listening, not 16 s.
- Real only if the Mac listener reports this. `SpeechPorts.swift` allows it, and Apple's speech to text giving up in silence is likely (not verified). `listeningIsFinished` treats it as normal. Also found by `27-review.md` (its finding 1). After my checks the working tree got an uncommitted comment in `SpeechPorts.swift` that forbids a silent `finished`. It is not part of 9f5b423; the engine is unchanged by it, and the Mac listener would have to keep that promise.

### 2. Low: "Continue, question N of M" is wrong after a flashcard changes its type
- Steps: round true or false, flashcard, true or false. Skip the first, exit. Change the flashcard to true or false. Read `startWords`, then start that place with the real `CardPicker`.
- Expected: the words name what Continue opens. Actual: words "Continue, question 2 of 2", engine "question 2 of 3".
- Cause: `startWords` counts the unrepaired queue, where the old flashcard entry has no shown answers. Not reachable until sets can be edited.

### 3. Low, tests: one break makes the suite hang instead of fail
With "a tap before speaking saves nothing", `aMixedSetFromStartToFinish` and `practiceNeverChangesTheScore` report failures, then the run does not end (stopped by me after 10 min once, by a 150 s limit the second time). A step limit in their play loops would fix it.

## For the lead (not counted as fails)
- While listening, the 8 s run even when `inputIsLive` is false. The 4.4 row "Chosen input is not live yet, such as camera off: the 8 s do not run" says otherwise. The plan chose this [P] because of T-02, which covers head tracking under the AirPods microphone, not a camera that is off. CLAUDE.md says to ask when code and spec differ.
- The app passes no `speech` to the engine and `QuestionView` has no flashcard screen: no Knew it, Missed it or card tap, and it shows `card.prompt` also when the definition is read (that shows the word to be said). No starter set has flashcards, so it is not reachable now. It must be done with the Mac screen task.

## What passed
- All 455 tests, clean build, 0 warnings.
- Flashcard cells of both 4.4 tables and steps 1 to 6 of 3.3 (step 5 except finding 1): existing tests read against the spec, plus probes.
- Grid: 20 states (every flashcard spot, no microphone, listening failed, permission box, paused, exit card, finished, whole set or missed) x 44 events (tap, skip, stem 1 to 3, every pause cause, resume, exit, mode switch, input lost, box, voice cut, late reports, finished, cutOff, failed, head and finger movements), then time run on. 880 cases: never voice and microphone together, never two timers, never stuck, saves equal records.
- Random runs, fixed seeds, 4000 rounds of 150 events, about 6 s each, once even and once with fewer pauses: no double record, nothing running after exit, no sound while the microphone is open (second run; Answer now comes before it opens), practice flashcards reached.
- Probes: repeat, low-confidence head down, last card wrong then tap, pause and resume, exit card, permission box (back, stem, headphones lost, exit, answered while paused), refused access, listening failed, finale of 2.5 s before the answer is read, practice of a flashcard.
- Save and Continue, practice and finale: existing tests (`WholeFlashcardSetTests` with real picker and store) pass.
- Other three card types: the same 1500 seeded scripts (120,000 steps: sounds, texts, phase, timers, saves, hint) on `origin/brains-5-and-7` and on 9f5b423 give identical traces.
- Removed way back: no `goBack`, `usedPrevious`, `isCorrecting`, `corrected` or `practiceEar` in app code. They remain only in the test that opens an old file. "Previous" remains only as the label for the option before.

## Deliberate breaks: 12 of 12 noticed
Microphone not closed by `hush`; late listener reports accepted; quiet time ignored (these three crash the test run, after listed failures); tap before speaking saves nothing (hangs, finding 3); Not quite turns the card; feedback tap does not restart the 3 s; box asked again; `cutOff` treated as finished; 8 s waiting for a live input while listening; mode switch keeps the old listening; repeat keeps the card turned; failed listening keeps `canListen`.

## Not testable here
Build for iPhone or Simulator, any screen (ui-spec 4.25, Reduce Motion, large text, VoiceOver), real microphone and speech to text, the real permission box (also leaving the app while it is open), airplane mode, audio route changes (T-02), T-15, AirPods motion, camera, vibration, stem presses (only the engine's `stemPress` calls were run).
