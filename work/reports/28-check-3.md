# Task 28, final retest

**Result: FAIL, on one new point (1).** The rest of the second fix round works.

Commit `85f5122`, Linux, `PlainNoteLanguage`, debug build. Build: no warning shown. Suite: 593 passed, twice.

## From 28-check-2.md
| Point | Now |
| --- | --- |
| N1 broken lines | Fixed: no half card. Lines that are not joined are listed |
| N2 "Lipids are contains..." | Fixed |
| N3 skipped facts | Fixed (tables, `O2-`, `0!`, `meiosis=4`, `No. 5`) |
| N4 speed | 10,000 words 2.01 to 2.03 s (was 2.3 to 2.7): just over the 2 s target on this machine |
| N5 "go" | Fixed, but see 1 |
| 100 °C / degrees Celsius; `1+` | Fixed: not offered against each other, no false "false" |
| 3 spaces; `====`; `- 1.` question; "Cells:" card; "5%", "$5", "isn" | Fixed |
| Model cards rejected vanish; "Sodium chloride by chemists"; "veins" = "Thin" | Still there |

Old inputs of 28-check.md and 28-review.md: nothing else came back except point 1.

## Still open
"Likely" means in ordinary student notes; it is my judgement, not measured.

**Teaches something wrong**
1. **New: two-letter formulas get a capital.** `F = ma` → "F" = "Ma"; `Force: ma` → multiple choice prompt "Ma"; `-a x -b = ab` → "Ab". Expected "ma", "ab" (the last round showed them right). `mg`, `lw`, `vt`, `kg`, `bb`, `pH` stay. Likely: medium (physics and maths).
2. Synonyms offered as wrong answers: Big/Large, Little/Small, Start/Begin (waits for the Mac or Vince). Likely: low to medium.
3. `Arteries carry blood away and veins are thin` → "Arteries carry blood away and veins" = "Thin". Likely: low.
4. `Country | Capital` without a ruled line makes a card "Country" = "Capital" (waits for the Mac or Vince). Likely: low to medium.

**Loses a fact**
5. A third table column is dropped and not listed (`| France | Paris | 68 million |` → only "France: Paris"). Meant that way. Likely: medium.
6. Pasted paragraphs where the next line starts with a capital or number are not joined; the lines are listed, e.g. "...invented by Alexander Graham" / "Bell. ...", "...in the late" / "18th century." Likely: medium.
7. A single line with 3 spaces (`Water boils at   100 °C` beside other notes) is skipped, listed. Likely: low.
8. With the model (not built): rejected cards and their facts are neither made nor listed.

**Ugly**
9. `Paris is the capital of France and Rome is the capital of Italy.` → one card with both as the meaning of Paris. Likely: low.
10. "Sodium chloride by chemists" as a term. Likely: low.

## Fresh notes (seeds 1, 4, 7)
The earlier sets and 6 new ones (astronomy, economics, literature, computing, wrapped geography, messy Spanish): apart from 1 and 6, no wrong card, every true/false mark right, no plain fact lost without being listed.

## Speed, 10,000 words, best of three
| Input | Time | Cancel returns after |
| --- | --- | --- |
| normal `term: meaning` lines | 2.01 s | 0.54 s |
| `X is Y.` lines / paragraphs | 1.13 / 1.15 s | 0.00 s |
| wrapped lines with "is" | 1.31 s | 0.36 s |
| one long line: plain, "is", "x:", "is is" | 0.04 to 0.15 s | 0.01 s |

## Not tested, or not testable here
Screens, ui-spec, Simulator, accessibility, permissions, airplane mode, AirPods motion, camera, vibration, stem presses: not testable here. NaturalLanguage and the on-device model: not written. Scratch file `ProbeTests.swift` is still in this clone; do not commit it.
