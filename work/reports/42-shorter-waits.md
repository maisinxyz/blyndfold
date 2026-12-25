# Task 42: shorter waits between spoken texts

2026-12-25, cloud run on Linux, branch `shorter-waits` (from `brains-5-and-7`, with `say-letters` merged in). One coder and one reviewer, one at a time.

## In short
The app now makes the first option while the question still plays, and the second answer of This or that while the first one plays. The quiet that Zoey leaves around her words is cut, and a set pause takes its place: 0.5 s after the question, 0.3 s between the two answers. The review found nothing that must be fixed. **The app was not built, nothing was heard, and no real wait was measured: there is no Xcode or iPhone here.**

## Where the wait came from
1. A text was only made after the one before had been heard, and a short one is made as a whole before it plays.
2. The made sound has quiet at its start and end.
3. The way to the ear. This part stays, and is longest with Bluetooth.

## What was changed
- **Made ahead** (`PhononVoice`, `Speaking.prepare`): one text, once the current one is all made. After a stop, skip, pause, repeat, turn, other text, other voice or other speed it is thrown away and its making ends.
- **Quiet edges** (`QuietEdges`, new): only 0.05 s stays next to the speech. Pauses inside a text stay.
- **The pause:** the time already gone since the last word is taken off, so a late option does not wait longer still.
- **Voice test page:** "Read it as in a session" plays a card in a row and shows the measured waits.
- A prepared text gets the same spelling as a spoken one ("dee en ay"): one line of code asks for both.
- Multiple choice still reads one option and waits. Apple's voice keeps its own timing.

## Tests
- **452 of 452 logic tests pass**, no warnings, Swift 6.1.3 in Docker, with a stand-in for Apple's Accelerate that is not in the repo. It was 417, and `say-letters` brought 10.
- They cover the order, nothing prepared heard after a stop, making that ends, the pause on the fake clock at all three speeds, and random orders of events. The reviewer ran 1,500 longer random runs: every text reported exactly once.
- Two mistakes on the test page from the review are fixed (`42-review.md`). The reviewer did not read those fixes again; the lead did.

**Not run:** Xcode, the real Phonon, the Simulator, an iPhone, Swift Playground. `VoiceTestView` was only checked for syntax. The double tap on its new button has no test.

## Numbers to tune, all [P]
| Number | Now | When to change it |
| --- | --- | --- |
| `SessionSettings.questionToOption` | 0.5 s | The first option comes too soon or too late. A guess: nobody measured the old wait |
| `SessionSettings.betweenOptions` | 0.3 s | The same for This or that. With AirPods the real wait is probably longer: then lower it |
| `PhononSettings.quietBelow` | 0.002 | **Lower** if soft first or last sounds are missing. **Higher** if you hear a longer wait than the page shows. A guess, not measured on Zoey |
| `PhononSettings.keptQuiet` | 0.05 s | Higher if soft sounds are cut |

Also [P]:
- The first answer of This or that uses `questionToOption` too.
- A text that is all quiet counts as failed, so Apple reads it.
- The prepared text goes when the player rests after 30 s.

## Known limits
- The page uses the same guess for "quiet" as the cutting, so it cannot show that the guess is wrong. The ear decides.
- No head start and no set pause for that one option: after other headphones connect during the question, when Apple read the question, or when the speed changed.
- Answer now can come a little sooner after the last word, because the quiet after it is cut.

## What Vince must do
Build it, then `work/vince-checks.md`, "Shorter waits (task 42)". Most important: does the first option come after about half of the old wait, are the two answers clearly apart, and is no soft sound missing. Send the numbers from the page, once on the speaker and once with AirPods. After his yes, 0.5 and 0.3 go into engineering-spec 3.4.

The tricky part in plain words: while Zoey reads the question, the app already makes the option and keeps it ready. When the question was heard, it adds only the silence that is still missing.
