# Round 4: commit c83a741

**PASS** for what was asked (Linux, FakeWords only): all four "point five" answers from Round 3 are now right.
197 pairs (29 mismatches) and 75 pairs (5) unchanged; variant runs 0 of 2561 changed; self match 540, 0 failures; at most 46 ms for 320 words; full suite 457 pass, no warning besides the linker's.
Small edge, not counted as a fail: "2 armies" / "the point two armies" and "10 degrees" / "that point ten degrees" are now refused (read as 0.2 and 0.10); "at that point ..." is fine.

---

# Round 3: commit 0c494e5

**FAIL, on one point:** a filler before "point five" now refuses a right answer. Linux with FakeWords only.

- **Mistake, new:** "0.5" / "so well point five", "yeah point five", "like, point five, okay", "I think it's point five": expected right, actual wrong. Spec rule 1 drops such words; "point" only counts as the very first word ("um" is fine). The listed "it's point five" is this mistake, not a disagreement.
- **Round 2 rows:** all fixed (slash numbers, dash after I, V, A, 's and 1920s, "a second", "at that point", "x² - 4"), except those now in `disagreements`.
- **Worse than ed5328b, price accepted by task 34:** "7/16", "1/12", "1/20" said as fractions; "3/2" / "three halves" and "5/4" / "five quarters" (top not smaller); "N - 1" / "N minus one" refused and "N plus one" **accepted** (capital letter, so no sum).
- **Worse, small, not in the task:** "2s - 3" / "two s minus three" refused (every "s" after a digit is taken for a plural).
- **Old, seen now:** "x⁴ - 1" / "x to the fourth minus one" refused (only ² and ³); "10/10" / "ten ten" refused (read as a year, like 20/20).
- **`disagreements`:** the task accepts all the new entries (point five: see above). "The symbol is V" / "the symbol V" does not follow from the spec's rules; it is accepted only as "everything else that is left". Older entries that refuse the very same number ("half a million", "one and a half million", "two and a half hours", "the hundredth day", "twenty second delay", "c six h twelve o six") are really mistakes against the numbers rule; task 34 does not name them as a price.

**Counts**
- 197 pairs: 29 mismatches (was 28). Worse: 1, "7/16" / "seven sixteenths".
- 75 pairs: 5 mismatches (was 21), none worse: "100 m" / "a hundred", "20/20 vision" / "twenty twenty vision", both "symbol V" pairs, "wait a second, osmosis".
- 18 edge pairs: 10 as expected, 8 not (all above).
- Properties: self match 540 sides, 0 failures; variant runs 3 of 2561 changed (the fillers before "point five"); heard words and odd input as before; at most 43 ms for 320 words.
- Full suite: 457 pass, no warning besides the linker's.

---

# Round 2: commit ed5328b

**FAIL.** All findings of round 1 are fixed, but the fixes broke things that worked before. Linux with FakeWords only, so no screenshots. Rows are "card" / heard, called as `match(heard, with: card)`.

**Round 1 findings:** ½ after a digit, ranks, nothing/nobody/unable, minus after a letter or with "=", "um" in numbers, fractions 5/6 to 7/16, point and oh, "nineteen twenties", "the eighties": fixed. "5 - 3" without "=" is now a disagreement (task 34). "∞" and < > unchanged (light).

**What is left, by weight** (W = worked before this commit)

| # | Card / heard | Expected | Actual |
|---|---|---|---|
| 1 W | "7/7" / "one"; "12/12" / "one" | wrong | **right** |
| 1 W | "24/7" / "twenty four seven", "24 7"; "7/7" / "seven seven"; "6/6 vision" / "six six vision"; "9/12" / "nine twelve"; "20/20 vision" / "20 20 vision" | right | wrong |
| 2 W | "World War I - 1914 to 1918" / without the dash; "Henry V - 1509" / "Henry V 1509"; "The 1920s-30s" or "1920's-30's" / "the 1920s and 30s"; "Plan A - 3 steps", "Newton's - 3 laws" | right | wrong (dash read as minus) |
| 3 W | "Mitochondria" / "hang on a second, it's mitochondria"; "Osmosis" / "osmosis, give me a second"; "The capital of Brazil" / "give me a second, the capital of Brazil" | right | wrong ("second" counts as rank 2) |
| 4 W | "10 degrees" / "at that point ten degrees", "point ten degrees"; "2 armies" / "at that point two armies"; "50 percent" / "at this point fifty percent"; "The freezing point, 32 degrees" / "freezing point thirty two degrees" | right | wrong (read as 0.10, 0.32) |
| 5 | "x² - 4" (no "=") / "x squared plus four" | wrong | **right** |
| 5 | "x² - 4" / "x squared minus four" | right | wrong |
| 6 | "The symbol is V" / "the symbol V"; "The unit symbol V" / "it is V"; "20/20 vision" / "twenty twenty vision"; "Osmosis" / "wait a second, osmosis" | right | wrong |

Causes: 1: `writtenParts` now has 6, 7, 9, 12, 16, 20 (task item C6). 2: one letter before " - " counts as a sum, also the I of World War I, and the s of "1920s". 4: "point" may now start a number and take "ten" or "thirty two".

**Counts**
- The 197 pairs: 28 mismatches (was 40). **None changed for the worse**; 12 got better. No mistakes left among them.
- 75 new pairs: 54 as expected, 21 not (20 mistakes, 1 disagreement: "100 m" / "a hundred"). 15 of the 21 passed before this commit, the other 6 did not. Extra probes found the other rows marked W.
- Properties: self match 540 sides, 0 failures; 2561 variant runs, 0 changes (was 33); no crash on odd input; speed at most 44 ms for 320 words (was 37).
- Full suite: 457 pass, no warning besides the linker's. The unnoticed break is now noticed (`oneHeardWordCountsForOneKeyWord`).

Probes: `ProbeFour`, `ProbeFive` in `<scratch>/matcher-r2`, run as below with that folder.

---

# Round 1
## 27 check: matcher (SpeechMatcher.swift, SpokenNumbers.swift), commit db98404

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
