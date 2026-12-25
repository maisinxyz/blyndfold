# Task 28 retest

**Result: FAIL.** Most points are fixed. Sentences broken over two lines still make wrong cards.

Commit `c72714b`, Linux, Swift 6.1.3, debug build, `PlainNoteLanguage`. Same probe as before (`ProbeTests.swift`, do not commit).

**Suite:** built with no warning shown. 591 tests. The first full run had 1 failure: `tenThousandWordsAreFast`, case `"Term#: meaning number # of the list here"` x 1,250 (over 2 s). The next 3 full runs passed, and the test alone passed 3 times. See N4.

## Old points

| Point | Now |
| --- | --- |
| W1 signs; review A1 | Fixed. `- 1` stays "- 1". `Charge of an electron - 1` gives "1" (decided). `- 273 °C` below a label: help card, line listed |
| W2 factorial; A8a | Fixed |
| W3 same value; A3 | Fixed, two left: "100 degrees Celsius" is offered against "100 °C"; `1+` still differs from `1` and `+1` (seed 4: "Charge of a positron: 1+." = false) |
| W4 broken line; A4 | **Changed, still there** (N1). Small-letter next lines now join |
| W5 same meaning; A2 | Yes/no and "a ..." cases fixed. Big/Large, Little/Small, Start/Begin remain (Mac or Vince) |
| W6 pipes and gaps | Pipes and A4 gaps fixed. Still: `Never mix acid with   water` → "Never mix acid with" = "Water" |
| W7 several facts; W8 formulas; A5, A6 | Fixed (split, or listed as skipped) |
| W9 header without ruled line | Still there (Mac or Vince) |
| A7 half a thought | Fixed, except "Arteries carry blood away and veins" = "Thin" (the review calls it unsolvable by rules) |
| L1 "=" | Fixed. Arrows listed (decided). `casa-house` still listed |
| L2 first line vanishes; B10 | Fixed (listed) |
| L3 third column | Fixed where the column names are known; see N3 |
| L4 numbered questions; C11c | Fixed. Still: `- 1. What...?` / `- Paris` gives a help card, answer listed |
| L5 sign answers; A8b, A8c, A8d | Fixed |
| B9 chapter-like lines | Fixed, except `Enzyme: a catalyst` / `====` / `Lipid: fat`: the first line is nowhere (no card, not listed) |
| C11d pointing words; C12 genotypes | Fixed |
| M1 model check | Fixed, except "5" accepted for "5%" and "$5", "isn" for "isn't" |
| M2 model true/false; E16 | Waits for T-10 (E16 not probed) |
| M3 model cards vanish | Still there |
| Ugly | "3.14..", "Don't forget", "[1]" fixed. "Sodium chloride by chemists" and the "Cells:" help card remain |
| S1, D13 long line | Fixed: 10,000 words 0.16 s, cancel about 0.01 s |
| S2 slow cancel | Still there, and worse (N4) |
| E18 keep a draft | 200 cards, 10,000 words: keepDraft 2.0 ms, screen calls 4.5 ms |
| D14, E15, E17 | D14 only through the suite; E15, E17 not looked at |

## New findings, ranked

**N1. Wrong card: a broken line whose next line starts with a capital or a number is not joined**
Expected: joined, or nothing made and both lines listed. Actual (the second line is listed, the card is still made):
- `The Battle of Hastings was fought in the year` / `1066 between the Normans and the English.` → "The Battle of Hastings" = "Fought in the year".
- `The telephone was invented by Alexander Graham` / `Bell. The radio was developed by Guglielmo` / `Marconi. The first computer was designed by` / `Charles Babbage.` → "The telephone was invented by Alexander Graham." = true; "Developed by Guglielmo" = The radio; "The first computer" = **"Designed by"**.
- `...The steam engine was improved by James` / `Watt. ...` → "The steam engine was improved by James."

**N2. Broken sentences in false statements**
A meaning from a "term: meaning" or other verb is put behind "is/are/was": "Lipids are contains the DNA.", "Force is has size and direction.", "Paris is makes sex cells.", "Napoleon was holds the DNA." All are marked false, rightly, but the grammar gives it away. Input for the first: `Enzymes are biological catalysts.` / `Lipids are stores of energy.` / `Nucleus: contains the DNA` / `Ribosome: builds proteins in the cell`.

**N3. Good plain facts now skipped (all listed)**
- `| Organ | Function | Location |` table and `| Country | Capital | Population |` table: 0 cards. The first gave 4 good cards before.
- `O2- = oxide ion` (while `Na+ = sodium ion` works), `0! = 1`, `- 0! = 1`, `meiosis=4 different cells`.
- `No. 5 is the atomic number of boron.` (made a card before).

**N4. Normal notes are slower**
`term: meaning` lines, best of three: 5,000 words 1.21 to 1.27 s (before 0.67); 10,000 words 2.3 to 2.7 s (before 1.59; the target is under 2 s). Lines with "is" and no full stops, 10,000 words: 2.1 s (before 1.02). Cancel at 10,000 words returns after 0.9 to 1.4 s (before 0.74). This is likely why the speed test failed once.

**N5. Small:** `Red: stop. Green: go.` → multiple choice with the prompt "go" in a small letter.

## Speed that is fine (10,000 words)
Long lines without full stops ("is", "x:", repeated "is") 0.04 to 0.16 s, cancel 0.01 s or less. Paragraphs 1.31 s, `X is Y.` lines 1.32 s, tables 1.11 s, questions 1.08 s. One 50,000-character word 0.07 s. Whitespace 0.02 s.

## Fresh notes
About 25 new sets (biology, chemistry, physics, geography, history, French, German, maths, dash and number lists, wrapped, messy, questions). Seeds 1 to 3 gave the same output with the probe's random source, so seed 4 was run too. Apart from N1 to N3: no wrong card seen, every true/false mark at seed 4 was right, and no plain fact line was lost without being listed. Lines that start with numbers or dashes (years, rivers, "3 types of rock: ...") came out right.

## Not tested, or not testable here
Screens, ui-spec, Simulator, Reduce Motion, large text, VoiceOver, permissions, airplane mode, AirPods motion, camera, vibration, stem presses: not testable here (no screens, Linux). NaturalLanguage and the on-device model: not written. No screenshots.
