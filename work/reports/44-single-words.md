# Task 44: single words sound smooth

**Summary.** The Voice test page has a new section, One word: nine words and one you type, each with buttons A to E, one for each way to say it. **A study session sounds as before until Vince has chosen.** Nothing here was built in Xcode or heard by anyone: this ran on Linux. So nobody knows yet which way sounds best, or if D and E find the word well.

| Button | In the code | How the word is made | Cost |
|---|---|---|---|
| A | `today` | alone, as now | none |
| B | `calm` | alone, temperature 0.3: the voice varies less | a second copy of the voice in memory |
| C | `calmest` | alone, temperature 0: every take is probably the same | the same as B |
| D | `sentence` | Zoey says "The answer is: Iron.", the app plays only "Iron" | takes longer to make |
| E | `calmSentence` | D at 0.3 | both |

The ways are for texts of one to three words and at most 30 letters. All other texts stay as they are.

## The line to change
`Output/PhononVoice.swift`, in `PhononSettings`: `var shortWay = ShortWay.today`. Put the chosen case there. After that the other ways can be deleted. If it is not B, C or E, the calm copy in `PhononModel` can go too.

## Two things to know
- **Why a second copy (B, C, E).** Phonon can set the temperature, but cannot tell or restore its own. A guess would change every later text. So a second copy says the calm texts, and the first one never gets a temperature. It loads only with the button on the page, or at the start if the chosen way needs it, and stays until the app is closed.
- **Where D and E cut.** At the last pause of at least 0.2 s that comes 0.5 to 0.9 s after Zoey began, in the middle of the quiet. An answer of more than one spoken word (Cell wall, DNA) must have only one such pause. If the cut is not safe, the text is said alone and the page tells why, with what it measured. Texts with a mark between the words, such as "Left: Iron", are always said alone.

## Tests
- 480 of 480 logic tests pass, no warnings, after merging the newest `shorter-waits`. A stand-in replaced Apple's Accelerate and is not in the repo.
- With `today`, 300 random runs gave the same as the voice before this task. 660 random runs over B to E kept every promise of `Speaking`. The reviewer ran both before the last fixes and the merge.
- `PhononModel` and the page have no compile errors or warnings in Swift 5 and 6 mode, but against stand-ins for Phonon and SwiftUI. With them, the first copy never got a temperature and two calm texts never mixed.
- **Not run:** Xcode, the Simulator, an iPhone, real Zoey sound, the drag tests. Not known: memory of the second copy, the seconds D and E take, how the page looks.

## Review
No must fix. Fixed: a breath or "is Iron" could be played as the word, "Left: Iron" could lose "Left", "Stopped" showed while a word played, and "No safe cut" gave no reason. The rest is in `44-review.md`. The fixes were read by the lead, not reviewed again.

## What Vince must listen to
`work/vince-checks.md`, One word, about 10 minutes. Above all: which letter is smoothest for Iron, and if D or E ever loses the start of a word (Sulfur, Fat, Cell wall, DNA) or lets a bit of "is" through. Made-up sound cannot prove that this never happens.

**One question:** short questions and statements of up to three words, such as "Which is acidic?", also go into "The answer is: ...". Should it be answers only? It matters only if D or E is chosen.

## All [P]
- `calm` 0.3, `calmest` 0, `shortWords` 3, the lead-in "The answer is:". E has only one temperature.
- The cut, all guesses: `cutQuiet` 0.2, `cutBelow` 0.005, `leadInLasts` 0.5 to 0.9, `shortestWord` 0.2, `softestWord` 0.25.
- B, C and E are off on the page until the calm copy is loaded. In a session the first copy would say the text until then.
- Without a safe cut D becomes A, and E becomes B.
- Everything else on the page uses the way of a session, not the last letter tapped.
