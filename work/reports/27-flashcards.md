# Task 27: the logic of module 6, spoken flashcards

December 25, 2026. Branch `module-6-logic`, with `brains-5-and-7` merged in. Nothing went to `main`.

## For Vince, in short
- **Built:** the rules of a flashcard in a session, and the part that decides if what you said is right. There is no screen and no microphone yet, so there is nothing to try on your iPhone.
- **Tests:** all 457 logic tests pass on Linux, with no warnings. The app itself was **not** built and Apple's speech and word lists were **not** tried: this machine has no Xcode.
- **Check:** the flashcard steps passed, except for one point that the Mac's microphone part must take care of. The matcher failed its check three times on different points. Those points are fixed or listed as open, and the last retest passed.
- **Open mistakes:** none in the flashcard steps. The matcher still has some, all with numbers, and most can only make a right answer Not quite. One goes the other way: a card with a capital letter, such as "N - 1", accepts "N plus one". The list is under "Check and review".
- **The Mac must still:** build the app, write the microphone part and the connection to Apple's word list, measure Apple's word distances, make the flashcard screen, and do test T-02 and T-15 with you. See "What the Mac must do".
- There are 10 questions for you below. Nothing waits for them.

**The tricky parts in plain words**
- *Never hearing itself.* The microphone closes before every text the voice reads. If the microphone reports something late, the engine sees that it belongs to an old card and drops it.
- *When you are done talking.* Every new word starts a clock of 1.5 seconds. When it runs out, the words are compared with the card. Only "um" counts as silence, never as wrong.
- *Loose on words, strict on numbers and "not".* 60% of the important words are enough. But 47 is never 46, and "it reacts" is never "it does not react".

## What was built
| Part | Files | What it does |
| --- | --- | --- |
| Agreements with the Mac | `Logic/SpeechPorts` (new) | What the engine asks from the microphone and from Apple's word list |
| Matching | `Logic/SpeechMatcher`, `SpokenNumbers` (new) | The four rules of 3.3. Every number and word list is in `SpeechMatcherSettings`, except the number words themselves |
| Flashcard steps | `Logic/SessionEngineFlashcard` (new) | Listening, right, not quite, quiet, a tap, no microphone, the permission box |
| Connection | `SessionEngine`, `-Question`, `-Answer`, `-Round`, `-StartAndEnd`, `-Settings`, `SessionState`, `SessionWords` | Small changes, so flashcards are asked, saved, practiced and continued like other cards |

The other three card types do exactly the same as before: 120,000 random steps gave the same result on both branches. Existing tests changed only where they said that flashcards are left out.

**This run (2026-12-25)**
- Merged `brains-5-and-7`. The way back to an answered question is gone from the flashcards too, and practice plays in both ears. Four tests of the old rule are deleted: `afterACorrectionTheSameQuestionComesBack`, `turnLeftWithNoWayBack`, `previousQuestionOntoAFlashcard`, `previousQuestionCorrectsAFlashcardAfterContinue`. While a flashcard listens, a turn left does nothing.
- The two known mistakes are fixed: "second" against the number 2, and "one thousandth" against "one".
- After one check and one review, more fixes to numbers, "not", minus, "um" and units (`work/tasks/34-matcher-round-3.md`), and retests.

## Check and review
Full reports: `27-check-states.md`, `27-check-matcher.md`, `27-review.md`.
- **States.** 20 situations times 44 events, and 1.2 million random events: the voice and the microphone were never on together, nothing got stuck, and each answer was saved once. One point failed: if the microphone reports "finished" before anything was heard, the 8 seconds are cut short. Now the agreement in `SpeechPorts` forbids that, and the Mac must keep to it. The engine did not change.
- **Matcher.** 197 pairs of card and answer, 540 card sides against themselves, and 2,561 small changes such as extra "um" and commas. 29 of the 197 do not give what a person would say. Nearly all of them follow the rule of the spec, such as look-alike words and opposites.
- **Open in the matcher**, left because each fix needs another special case (review, point 8). Card / said:
  - Accepted, but wrong: "N - 1" / "N plus one". Only with a capital letter and no "=".
  - Not quite, but right: "500,000" / "half a million". "1.5 million" / "one and a half million". "2 1/2 hours" / "two and a half hours" (2½ works). "The 100th day" / "the hundredth day". "20 second delay" / "twenty second delay". "7/16", "1/12", "1/20" and "3/2" said as parts. "5 - 3" / "five minus three" without "=". "X - 5" / "X minus five". "20/20" / "twenty twenty". "The symbol is V" / "the symbol V". "Wait a second, osmosis".
  - Apple probably writes most numbers as digits, and then most of these do work. So first look at the 30 real answers.
- **Known and left (low):** after a flashcard is changed into another type in the middle of a round, "Continue, question 2 of 2" can show the wrong total. It cannot happen before sets can be edited.

## What the Mac must do
**1. `Listening`: the microphone and speech to text.** The full promises are in the comments of `SpeechPorts.swift`.
| Part | What it must do | Waits for |
| --- | --- | --- |
| `access` | ready, notAsked or no | nothing |
| `askForAccess(whenDone:)` | The two iOS boxes, then exactly one call | nothing |
| `listen(whenHeard:whenDone:)` | All text so far, each time it changes. Exactly one end, never before `listen` returns | T-02: which microphone. T-15: is speech to text on a clean phone |
| `stop()` | The microphone is closed when it returns | T-02 |

Keep in mind, from the review:
- `finished` comes only after a text. If Apple gives up in silence, start it again.
- `AudioSession` is set to playback only, which cannot record. It needs one setting for play and record that stays on while flashcards are played. If Answer now is cut off or heard as speech, let the engine wait until that sound has ended.
- It must run on the device only. Nothing is saved or sent.

**2. `WordKnowledge`: Apple's word list** (`NLTagger` for the words, `NLEmbedding` for the distance). Always set English. It waits for nothing. Then:
- Run the pairs of `SpeechMatcherTests` through the real one. This says more than any new test on Linux. All distances here are guesses.
- Print the distance of the pairs in `FakeWords` and of 20 opposites, such as hot and cold, and of kilogram and gram.

**3. Connect:** give `speech: (listener, matcher)` to `SessionEngine` in `App/SessionModel.swift`. Without it a flashcard shows Knew it and Missed it. The words of the screen are ready: `flashcardLine`, `flashcardStatus`, `flashcardButtons`, `shownSide`, `heard`. The question screen now shows `card.prompt` for every card. For a flashcard that can be the answer, so it must show `shownSide`. Do this before a set with flashcards goes in.

**4. Try on the iPhone 13, with Vince**
- Five short terms and five long meanings, said slowly. Is an answer cut in half after 1.5 seconds?
- Is Answer now heard completely, and never as speech? Does the voice stay in the AirPods?
- Say nothing: read again after 8 seconds, then a pause.
- Head down while listening. A tap before and after speaking. Skip. A call. One AirPod out.
- Microphone refused in iOS: Knew it and Missed it.
- World War I and Henry V: this needs Apple to call "war" and "Henry" nouns.
- Write down 30 real answers as Apple writes them. After that, the matcher can probably lose about 55 lines (review, point 8).

## Test flashcards (proposed)
In `LogicTests/.../TestFlashcards.swift`, not in `starter-sets.json`.
| Term | Meaning |
| --- | --- |
| Osmosis | Water moving through a thin membrane |
| Mitochondria | The parts of a cell that release energy from food |
| Photosynthesis | How plants use sunlight to make sugar |
| DNA | The molecule that carries genetic information |
| Ion | An atom with an electric charge |
| Prokaryote | A cell without a nucleus |
| Inert | Does not react with other substances |
| H2O | Water |
| Boiling point of water | 100 degrees Celsius |
| Chromosomes in a human body cell | 46 |
| Newton's second law | Force equals mass times acceleration |
| World War II | The war from 1939 to 1945 |
| Brasília | The capital of Brazil |

## Questions for Vince
Each one says what is built now.
1. **Words that look alike.** "Meiosis" counts as right for Mitosis, and "RNA" for DNA, because the spec allows 2 wrong letters (1 in short terms). Built as the spec says. Proposal: 1 letter for terms up to 10 letters. "Ozmosis" stays right.
2. **Opposites.** Apple may call hot and cold near in meaning, and then "a cold gas" is right for "a hot gas". Decide after the Mac has measured it. Proposal: no near words for a term, only for a meaning.
3. **"I'm not sure, osmosis"** is Not quite, because of the word "not". Proposal: leave out a few whole phrases first: "I'm not sure", "no wait", "isn't it".
4. **"Carbon dioxide" for a card that says CO2**, and "water" for H2O, are Not quite. Is that right, or should a short list of formulas count?
5. **A tap after you started to speak** ends listening and checks what you said so far. If it was wrong, the card also turns. A tap before speaking counts as skipped, as the spec says.
6. **The camera is off while a flashcard listens.** The spec says the 8 seconds do not run without an input. Built: they do run for flashcards, because the microphone is the input there.
7. **An extra number is Not quite.** For "a war that ended in 1945", the answer "from 1939 to 1945" is Not quite. A loose "one" is allowed.
8. **The microphone breaks** during a card: that card goes on with Knew it and Missed it, without a pause. If a call takes the microphone, the session pauses.
9. **The iOS question for the microphone** comes before the first flashcard is read. After your answer that card starts from the beginning.

10. **Picture 51 shows an answer as Right that the rule calls Not quite.** The card says "Water moving through a thin membrane, to the side with more dissolved in it", and the user says "water going through a membrane". That is under 60% of the important words. Built as the rule says. Lower the 60%, or change the words in the picture?

## Everything marked [P]
- **Engine:** 1.5 s of quiet, 15 s at most, 3 s to look at the card, questions 5, 6, 8 and 9, and after a right answer the voice reads the other side before the next card.
- **"Second"** is time after a number, "per" or "a", a rank before a thing, else it may be both.
- **Parts:** "half" and "two thirds" are one number. 1/2 is read as a part only for 2 to 10, 100 and 1000 under the line, and only when the top is smaller, so 24/7 is two numbers.
- **Minus:** "-" is minus only in a sum: with "=", or after one small letter as in "x - 5". Else it can be a range or a name. A side effect: a year range in a text with "=" is read as minus.
- **Kings and wars:** I and V are numbers only right after a noun. V must be heard, I may be left out.
- **"Point five"** is 0.5 at the start of an answer, also after words like "yeah" or "I think it's".
- **Units:** kg, g, mg, km, m, cm, mm, s and ml, only after a number.
- **"I think it's"** alone is silence. The word lists for "um", "I think" and "not".
- **Known limits** that are accepted as the rule gives them: the list `disagreements` in `SpeechMatcherTests`.

## How the tests ran
Swift 6.1.3 on Linux. swift.org is blocked on this machine, so Swift came from Ubuntu's own package archive. `Output/Loudness.swift` needs Apple's Accelerate, so the tests ran in a copy of the repo with a small stand-in for three functions of it. On the Mac, plain `swift test` in `LogicTests/` is enough. **Not run:** Xcode, the Simulator, the iPhone, a real microphone, speech to text, NaturalLanguage.
