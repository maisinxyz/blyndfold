# Task 34, cloud: fixes after the check and the review of the matcher

**From:** `work/reports/27-check-matcher.md` (C) and `27-review.md` (R). **May touch:** the files of task 33, and the comments in `Logic/SpeechPorts.swift`. Failing test first. This is the last round of fixes for the matcher: nothing that is not here.

**Fix**
1. C1: ½ after a digit is "and a half": 1½, 2¼, 3¾.
2. C2: a rank that the other side does not have counts as another number: "Elizabeth I" and "Elizabeth" are not "Elizabeth the second", and "Henry V" is not "Henry". First ranks stay loose as they are ("World War I" / "world war" stays a disagreement).
3. C3: nothing, nobody, nowhere, unable are "not".
4. C4: a sum, so a text with "=" or with a single letter before the sign: "-" with or without spaces before a digit is minus. "−" (U+2212) always is. "1939 - 1945" and "1939-1945" stay a range, and a dash between words stays a dash. "x - 5" and "x minus five" must match, "x plus five" must not. Subtraction and a negative number may not become different things on the two sides.
5. C5: sounds of thinking (um, uh, er and so on, not "like" or "well") inside a number or after "minus" do not break it. They stay on the screen, gray.
6. C6: add 6, 7, 9, 12, 16 and 20 to the written parts, if one line does it.
7. C7: "point five", "six point oh two", "three point fourteen", "the nineteen twenties", "the eighties" against 80s.
8. R3: units right after a number, a small list in the settings (kg, g, mg, km, m, cm, mm, s, ml and what they are called), so "10 kg" is "ten kilograms", both ways. Honest: make kg and the others nouns in `FakeWords`. No m/s².
9. R9: the choice about "second" and about roman letters each get their own named function, so `read` can be explained in a minute. R10: use `articles`.
10. A test for the break that nobody noticed: one heard word may not count for two key words.
11. `disagreements`: hypotonic / hypertonic, ATP / ADP, Austria / Australia, "It has no charge" / "it's neutral", 3/4 / "three over four". Take out what works now.

**Comments in `SpeechPorts.swift`,** short, for whoever writes the Mac side:
- R1: `finished` comes only after a text was heard. If speech to text gives up in silence, the listener starts it again itself.
- R2: who owns the sound session: one setting for play and record that stays on while flashcards are played, set in `AudioSession`. The listener only starts and stops its input. T-02 decides.
- R7: always set English, because one or two words are too few to guess from.

**Not fixed, for Vince:** look-alikes and opposites (R4), "not" in a hesitation (R5), the size of the matcher (R8), "CO2" against "carbon dioxide".
If a point costs more than about 10 lines, leave it, put the pairs in `disagreements` and say so.
**Done:** full run green, no warnings.

## Round 4, after the retest (`27-check-matcher.md`, Round 2). The last one
Limit the new rules, do not add new ones. The aim is fewer lines, not more.
1. Written parts: only when the top is smaller than the bottom, and take 12, 16 and 20 out again. So 7/7, 24/7, 20/20 and 9/12 are two numbers again.
2. Minus after a letter: small letters only, and never the s of "1920s". "World War I - 1914", "Henry V - 1509" and "X - 5" keep a dash. It also counts after ² and ³: "x² - 4".
3. "A second" is time, unless a thing follows. So "hang on a second" and "wait a second" are no number.
4. "Point" without a number before it is a decimal only as the first word of the answer.
5. "The symbol is V" / "the symbol V" goes to `disagreements`, with everything else that is left.
