# Task 27: the lead's plan

Every choice here that the specs do not make is [P] and goes in the report. The protocols are in `Logic/SpeechPorts.swift`. Do not change them without the lead.

## Part A: matching (`Logic/SpeechMatcher.swift`, new)
`struct SpeechMatcher: SpeechMatching`, made with `any WordKnowledge` and a `SpeechMatcherSettings` struct with every number and word list. Rules: engineering-spec 3.3, "How speech is matched". What the spec leaves open:
- Filler words go only from the heard text, and only when the card side does not have them. Never drop "not".
- 60% is the share of the different key words of the card side that are heard. Exactly 60% is right. The distance must be under 0.8, not equal to it.
- Numbers: digits and words are the same (12 and twelve, 1,000, 3.5, 21, ordinals, years as "nineteen forty five"). Every number of the card must be heard. Another number heard makes it not quite, except a loose "one", as in "the one that". No synonym and no spelling distance for numbers.
- "Not" must be in both or in neither. "isn't", "cannot" and the like count as "not", with straight and curly apostrophes.
- Spelling distance for a term: the whole heard answer, after fillers, articles and lead-ins ("I think it's") are gone, against the whole term, without spaces. Never against single words of a longer sentence: "in" is one letter from "ion". It cannot overrule numbers or "not".
- Case and Latin accents make no difference. Marks of other scripts do.
- Blank text is never right.

Tests: `SpeechMatcherTests.swift`, `FakeWords.swift` (a `WordKnowledge` with real words, honest stems, kinds and distances), at least 60 pairs with the result a person would give. Where the rule of the spec and a person disagree (look-alike terms such as mitosis and meiosis, opposites that are close in word meaning), keep the rule, put them in a separate named list and report them. Also `TestFlashcards.swift`: about 12 test flashcards, varied, used by the pairs. Not in `starter-sets.json`.

## Part B: the engine (`Logic/SessionEngine*`, `SessionState`, `SessionWords`)
- **The init gets one new last argument with a default,** so `App/SessionModel.swift` still compiles: `speech: (listener: any Listening, matcher: any SpeechMatching)? = nil`. nil means no microphone.
- **State.** New phase `listening`. New `flashcard: FlashcardState?`, nil for other cards: `termFirst`, `isFlipped`, `canListen`, `heard: [HeardWord]`, `result: Result?`, and `showsTerm`. `answers` stays empty and `picked` nil.
- **Reading.** Reads the side that shows first and turns the card back to it. 1 s, Answer now, listening. The microphone is closed before every text, sound of the voice or pause: `hush()` does it. Old listener reports are dropped with a number, like `textNumber`.
- **Listening.** 8 s of nothing: read once more, then pause. Once something was said (`saysSomething`), it ends 1.5 s after the text last changed, or 15 s after the microphone opened, whichever is first. Then stop the listener and match the last text. Only "um" is silence, never wrong. The 8 s run also when `inputIsLive` is false, because the microphone is the input and head tracking can stop then (T-02).
- **`seconds`** runs from when listening opened to when the last words were heard.
- **Right.** Right sound and vibration, the card shows the other side at once. After the usual feedback time (or the whole finale) the voice reads that side, and after the feedback time again the next card comes.
- **Not quite.** Wrong sound and buzz, nothing turns, wrong is saved, next card after 3 s.
- **`tapCard()`** in question or listening, with a microphone: closes it, turns the card, saves skipped, no sound, next card after 3 s. In feedback: stops the voice, turns the card, and the 3 s start again. Also when words were heard already.
- **Skip** and two presses: next card at once, as for other cards.
- **Ends reported by the listener.** `finished`: match, or as silence when nothing was said. `cutOff`: pause with `voiceCut` until the real cause comes. `failed`: this card goes on with the buttons, without a second Answer now.
- **Permission.** When a flashcard comes up and access is `notAsked`: state `permissionBox`, `askForAccess`, then the card from the start. Ask once for each engine, so it can never loop. Leaving or pausing meanwhile is safe. Careful: `waitForBox()` does nothing in `idle` and remembers `askingScope`, so set the phase to `question` first.
- **No microphone.** Read, 1 s, Answer now, phase `window`, the usual 8 s. `answerMyself(knewIt: Bool)` counts in question and window, and does the same as right or not quite. `tapCard()` turns the card, saves nothing, and starts the 8 s again.
- **Mode switch** while listening: listening opens again with a new 8 s.
- **Round.** A flashcard can be asked when both sides hold more than spaces. The entry of a flashcard has no shown answers.
- **Words** (ui-spec 4.25): the line above the card, "Listening", "Right", "Not quite", the two buttons. `hint` stays empty for flashcards, and `keepsScreenOn` is true while listening.

Tests: every flashcard cell of the tables in 4.4, in new files. `FakeListener` and a `FakeMatcher` go in a new file; the bench must fail a test when the voice and the microphone are on at the same time. Existing tests change only where they say that flashcards are left out.

## Part C, after A and B
Engine, real matcher, real card picker and real store together: a mixed set with flashcards, saved, closed, opened, corrected, practiced.
