# 27 check: matcher (SpeechMatcher.swift, SpokenNumbers.swift), commit db98404

**FAIL.** Wrong numbers and wrong negations are accepted, and plainly right numbers are refused.

Linux only, with FakeWords (plus some honest extra words in a scratch copy). Not tried on Apple's NaturalLanguage, real speech, the app or a Simulator, so no screenshots. Card sides are written as "card" / heard. Each row: call `match(heard, with: card)` as term and as meaning (same result unless said).

## What works
- Full suite in a clean copy: 455 tests pass, no warning seen besides the linker's.
- The two known mistakes are fixed, both directions, term and meaning, also with words Apple does not know: "2 seconds" / "one second", "per second" / "per 2", "2" / "second", "one thousandth" / "one", "half" / "two", "two thirds" / "two", "three quarters" / "three", "a hundredth" / "a hundred" are all refused. Open gap: finding 2.

## Heavy mistakes
| # | Card / heard | Expected | Actual |
|---|---|---|---|
| 1 | "1½ hours" / "five and a half hours", "5.5 hours", "11 halves hours" | wrong | **right** |
| 1 | "2½" / "10.5" | wrong | **right** |
| 1 | "1½ hours" / "one and a half hours"; "2½" / "two and a half" | right | wrong |
| 2 | "Elizabeth I" / "Elizabeth the second"; "Charles I" / "Charles the second"; "World War I" / "world war second"; "Elizabeth" / "Elizabeth the second" | wrong | **right** |
| 3 | "It reacts with nothing" / "it reacts with everything"; "Nothing can escape a black hole" / "something can escape a black hole"; "Nobody knows" / "somebody knows"; "It is unable to react" / "it is able to react" | wrong | **right** |
| 4 | "x - 5" (also "x-5") / "x plus five"; "10 - 4 = 6" / "ten plus four equals six"; "y = 2x - 3" / "y equals two x plus three" | wrong | **right** |
| 4 | the same cards / said with "minus"; "10 − 4" / "ten minus four"; "5 - 3 = 2" | right | wrong |
| 5 | "46" / "forty um six"; "1945" / "nineteen um forty five"; "3.5" / "three um point five"; "1066" / "ten um sixty um six" | right | wrong |
| 6 | "5/6" / "five sixths"; "7/16" / "seven sixteenths"; "1/6" / "one sixth" (also 1/7, 1/9, 1/12, 1/20) | right | wrong |
| 7 | "3.14" / "three point fourteen"; "0.5" / "point five"; "6.02" and "3.05" / "... point oh ..." ; "The 1920s" / "the nineteen twenties" | right | wrong |

Causes, as far as seen:
1. `prepared` turns ½ into "1⁄2" without a space, so "1½" is read as "11 half". The card still matches itself, which hides it.
2. A "second" that is not followed by a thing is not a number, so "no other number" never sees it. A single roman I or V on the card is no key word either.
3. `nots` has no "nothing", "nobody", "nowhere", "unable".
4. A minus with a space after it is dropped on the card, while spoken "minus five" becomes -5.
5. Fillers are removed after numbers are read (spec rule 1 drops them first). This caused 30 of the 33 changes in property 2; the other 3 are "um" after "minus", which turns refused into right.
6. `writtenParts` lists only 2, 3, 4, 5, 8, 10, 100, 1000, so 5/6 is read as the two numbers 5 and 6 ("5/6" / "5 6" is right).
7. `SpokenNumber` takes only single digits after "point" (no "fourteen", no "oh"), needs a number before "point", and does not know plural tens.

Known from before and listed in `disagreements` or nearby tests, still refused: "half a million", "the sixties", "one and a half million". Also refused: "the 80s" / "the eighties".

## Light
- A card side that is only signs ("∞", "//") never matches itself.
- "x > 5" / "x < 5" and "5 < 7" / "7 < 5" are right: < and > are not read (speech rarely writes them).

## Disagreements (rule followed, a person would differ): 29 of the new pairs
- Accepted: ATP/ADP, mRNA/tRNA, "The Cold War"/"the gold war", "The Nile"/"the mile", Austria/Australia, Niger/Nigeria, Iraq/Iran, "23 pairs of chromosomes"/"23 chromosomes", "eat only plants"/"only meat", "9.8 m/s²"/"nine point eight", "distance divided by time" reversed, "pH below 7"/"above seven", hydrogen and oxygen counts swapped.
- Refused: Joule/"jewel", Watt/"what", NaCl/"sodium chloride", "Mount Everest"/"Everest", "St. Petersburg"/"saint petersburg", "-40 degrees"/"negative forty" and "forty below zero", "3/4"/"three over four" and "out of four", "1/2"/"one over two", "2/3"/"two over three", "About 8 billion people"/"eight billion", "The 1920s"/"the twenties", "It has no charge"/"it's neutral", two cards where "one" or "an" was left out or changed.

FAKE (only the fake words): none of the 40 mismatches. The fake cuts "I 'm" differently from how it may be cut on the phone; not judged.

## Properties
1. Self match: 540 different sides (starter sets with prompts, answers, wrong answers; test cards; probe texts), term and meaning: 0 failures. Signs-only cards fail (above).
2. 2561 runs with case, punctuation, curly apostrophes, spaces, extra fillers: case, punctuation and apostrophes never changed a result. 33 changes, all from "um" inside a number or after "minus" (finding 5).
3. Heard words shown in order: no difference found on 197 pairs.
4. No crash on odd input ("1/0", "0/0", "1/", "//", 400 digits, "1e999", "- - -5", Arabic digits). "9/11", "24/7" and full dates match themselves.
5. Speed (Linux debug build, best of three): 40 words at most 11 ms, 80 at most 18 ms, 320 at most 37 ms. No runaway growth.

## Deliberate breaks: 9 of 10 noticed
Noticed: share 0.6 to 0.5; "second" after a number no longer a unit (1 issue only); plain 2 also a rank; loose "one" rule removed (1 issue only); extra numbers allowed; spelling number guard removed; part word alone; "a third"; "not" checked one way only.
**Not noticed:** removing `!matching.contains($0)` for exact words, so one heard word may count for two key words.

## Counts
197 new pairs, expected results written before the run: 157 as expected, 40 not (11 mistakes, 29 disagreements, 0 fake). Findings 1, 3 and 5 came from extra probes and property runs, not from the 197 pairs.

## Run again
Probes (`Probe*.swift`) are in the scratch folder `matcher-src/LogicTests/Tests/LogicTests/`:
`REPO=<scratch>/matcher-src <scratch>/test.sh matcher --filter "ProbePairs|ProbeTwo|ProbeThree"`
<scratch> = /tmp/claude-0/-home-user-blyndfold/55903e3e-f574-50a5-876e-75913b7dc9ba/scratchpad

Not testable here: AirPods motion, camera, vibration, stem presses, the microphone and Apple's word kinds and distances.
