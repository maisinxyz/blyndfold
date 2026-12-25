# Review of module 6, the logic of spoken flashcards (task 27)

2026-12-25, branch `module-6-logic` at db98404, against `brains-5-and-7`. My own list was made before I read the plan and task 33. Read everything, and ran small probes in a copy on Linux. Not run: the full suite (the checkers do that), Xcode, a microphone, Apple's NaturalLanguage. "Certain" was seen in the code or in a probe. "Likely" is what I know of Apple's frameworks and must be tried on the iPhone.
Paths are in `My App.swiftpm/Logic/` unless given.

**Verdict.** The engine part is good: no path with the voice and the microphone on together, no state that gets stuck, every flashcard cell of 4.4 is there, and nothing changed for the other three card types. The risk is where it meets Apple: findings 1 to 4. The matcher follows the four rules, but has grown past them.

## Findings, by weight

### 1. When Apple stops listening by itself, the 8 seconds are cut short. Certain in the engine, likely on the phone
- **Where:** `SessionEngineFlashcard.swift:82`, the comment on `finished` in `SpeechPorts.swift:15`.
- **Why:** Apple's speech to text can give up after a few seconds without speech. Reported as `finished`, that counts as a full silence. Probe: it ends after 2 s, the card is read again. It ends after 2 s again, the session is paused. The user got 4 seconds to think instead of 16 (3.3 step 5). Reported as `failed`, the card loses its microphone and shows the buttons.
- **Fix:** one promise in the protocol: "`finished` only after a text was reported. If speech to text gives up in silence, the listener starts it again itself, and it is not `failed`." The engine can stay. `listeningIsFinished` tests the silent case as if it were normal, so its comment must say it is only a safety net.

### 2. Opening and closing the microphone changes the sound route, and the protocol asks for the impossible. Likely
- **Where:** `SessionEngineFlashcard.swift:35-37`, `SpeechPorts.swift:21-23` and `37`, `Output/AudioSession.swift:15`.
- **Why:** Answer now starts and `listen()` follows in the same moment. The app's audio session is set to `.playback`, which cannot record, so the listener must change it while the sound plays. With the AirPods microphone, Bluetooth also changes to call quality and back, which takes time. So "may not cut that sound off" and "the voice may speak at once" cannot both be kept by the listener alone. The next `activate()` sets `.playback` again, right when the Right sound starts. The wrong options can also send the voice to the phone speaker, which 3.5 [S] forbids.
- **Fix:** no engine change before T-02. Say in the comment who owns the audio session: `AudioSession` gets one "play and record" setting that stays on for as long as flashcards are played, preferably with the iPhone microphone and AirPods in normal quality. The listener only starts and stops its input. If Answer now is still cut or heard as speech, the engine waits the length of that sound (`sounds.length(of:)` exists) before `listen()`.

### 3. Units are not understood. Certain with nouns, likely with Apple
- **Where:** `SpeechMatcher.swift:248-256`.
- **Why:** "10 kg" against "ten kilograms" is not quite, and the other way round. So are 5 km, 50 cm and "9.8 m/s²" said in words. The number is right, but the unit is a second key word, and 1 of 2 is under 60%. The tests cannot show it: `FakeWords` calls every word it does not know `other`, so "kg" is no key word there. Apple often calls such words nouns. This hits Physics and Chemistry more than any case in the tables of fractions or raised digits.
- **Fix:** a small list `units` in the settings (kg, g, km, m, cm, mm, s) used only right after a number, and five test pairs. In `FakeWords`, make unknown Latin words nouns, then look at what else turns red.

### 4. The word distances are guesses. **Needs Vince**, after a measurement
- **Where:** `FakeWords.swift:3-5`, `synonymDistance` in `SpeechMatcher.swift:6`.
- **Why:** 0.8 comes from the spec [P], and no distance in the tests was measured. Words used in the same sentences can be close, so opposites may be right. Rule 4 adds more: "meiosis" is right for Mitosis, and "hypertonic" for Hypotonic (probe). A study app that says Right to the opposite teaches a mistake. The coder did list such pairs openly under `disagreements`.
- **Fix:** on the Mac, print Apple's distance for the 32 pairs in `FakeWords.near` and 20 more opposites, before any screen is built. Then ask Vince. My proposal: no synonyms for a term, and a spelling distance of 1 for terms up to 10 letters ("ozmosis" stays right).

### 5. "Not" in a hesitation makes a right answer wrong. **Needs Vince**
- **Where:** `SpeechMatcher.swift:101`. "I'm not sure, gravity" is not quite. So are "no wait, osmosis" and "It's osmosis, isn't it?".
- **Why:** it follows the spec to the letter, but people talk like that, and it counts as missed.
- **Fix:** a short list in the settings of whole phrases to drop first: "I'm not sure", "no wait", "isn't it". It costs about 4 lines.

### 6. 1.5 s without new text is not 1.5 s of quiet. Likely
- **Where:** `SessionEngineFlashcard.swift:56-65`, `SpeechPorts.swift:33`.
- **Why:** Apple sends text late and in bursts. A long word or a slow phone can look like quiet, and the answer is then matched half. Probe: one word, then 1.5 s, gives Wrong.
- **Fix:** test with five long meanings on the iPhone 13. If it cuts people off, raise `quietTime`, or let the listener also report "still hearing a voice".

### 7. `WordKnowledge` leaves out what the Mac must know
- **Where:** `SpeechPorts.swift:71-78`.
- **Why:** NLTagger guesses the language from the text, and one or two words are too few. The comment must say: set English, always. "Works for every script" is not needed: section 11 leaves other languages out. NLEmbedding can be missing on a device; the answer is then nil for every pair, which the matcher handles, but nobody would notice.
- **Fix:** three lines of comment, and a Mac test that runs the pairs of `SpeechMatcherTests` through the real NaturalLanguage. That test is worth more than any new pair on Linux.

### 8. The matcher is too big for four rules
`SpeechMatcher` and `SpokenNumbers` are 392 lines. I switched parts off in the copy to see what depends on them. Most failing pairs were written for that part. What could go, about 55 lines, with their test pairs:

| Part | Where | Lines saved | What is lost |
| --- | --- | --- | --- |
| Fractions as one number | `SpokenNumbers` 85-92, 100-108. `SpeechMatcher` 37-38, 179-183, 252-253 | about 27 | "One thousandth" accepts "one" again (task 33 asked for this) |
| Raised digits | `SpeechMatcher` 29, 237-246 | 12 | 10⁵ and 105 are the same |
| Years in words, "nineteen oh five", 300 000 with spaces | `SpokenNumbers` 34-37, 49-51, 63-66 | about 15 | Nothing, if Apple writes 1945 |

Keep `joined` ("D N A", "non-metal"), the roman numbers and "second": without them common terms fail. **Do not cut now.** Record 30 real answers on the iPhone first (T-15), then remove what Apple already writes in digits. Until then, no more special cases except finding 3.

### 9. What Vince could not explain in one minute
- `SpeechMatcher.read` (lines 172-211): one loop does endings, "a third", "second", roman letters and "not". The field `rank` needs four lines of comment. **Fix:** move the choice about "second" and the roman letters into one named function each. Same lines, readable names.
- `SpokenNumber.init`: 78 lines with six variables that change. It shrinks if finding 8 is done.
- `heard()` in the engine: "a word that turned into um". Fine with one spoken example in the module report.

### 10. Small
- `SpeechMatcher.swift:180` has its own ["a", "an"] next to `articles` in the settings. All tunable numbers are in the settings. The number words in `SpokenNumbers` are language, not settings: fine.
- `Screens/ContentView.swift` shows no card, no Knew it and no Missed it, while `SessionRound` now lets flashcards through. No set has flashcards yet, so nobody sees it. Do not add the test flashcards on the Mac before the plain screen has them.

## Missing tests
1. Unit pairs (finding 3), and the word tests with unknown words as nouns.
2. "Point five" for 0.5: now not quite, while "zero point five" is right.
3. Hypotonic and hypertonic in `disagreements`.

## Built without a rule in the spec: list as [P] for Vince
- A tap after the first word ends listening and counts what was heard. If that is wrong, the card also turns.
- "I think it's" alone is silence, not an answer.
- Microphone cut off by iOS: pause. Microphone broken: the buttons, for this card only.
- The box for the microphone comes before the first flashcard is read, and that card then starts from the beginning.

## Checked and fine
- Every `say` comes after `hush()` or `closeMicrophone()`, and late reports are dropped by number. The fake fails a test if both are on.
- Permission box: pausing, leaving and coming back while it is open. It cannot loop.
- Pause, resume, mode switch, last card, practice, finale, and the 15 s limit after "um".
- Other card types: `settle` is only moved out of `pick`, in the same order. The one new call is `stop()` on a closed microphone.
- Nothing is left of the way back to an answered question. Old field names appear only in the test that reads an old file.
