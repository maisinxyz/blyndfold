# Task 37: check of parts C and F

Commit `4c39d75`, branch `all-logic`, Linux, plain language stand-in. Whole suite: **753 pass, 0 warnings**, `printCards` skipped. Probes ran in a copy. No screens in scope, so no screenshots.

**Part C (symbols): FAIL.** **Part F (changes since c01d2b0): FAIL on one low point (7), the rest passes.**

## Part C: what works
About 110 notes and 9 sets through `RulesCardMaker`. A symbol **standing alone** keeps its letters on both sides, with ":", "=", " - ", "is", "means", tables, bullets, Q&A, semicolons, true/false, wrong answers and This or that: ma, mg, vt, lw, mv, kg, g, m, s, mL, km, Pa, Hz, kPa, bb, Bb, BB, tt, Tt, TT, pH, pKa, dB, eV, mRNA, tRNA, x, y, i, an, it, ox, pi. The failure of `28-check-3.md` ("F = ma") is fixed. Bb/bb and TT/Tt give separate cards and are never duplicates. Ordinary words still get their capital. "mol", "sin", "cos" become "Mol", "Sin", "Cos": as the two-letter rule says.

## Failures
Steps: paste the note, make cards. "New" means new since c01d2b0.

| # | Note | Expected | Actual | Where | Matters | New / known |
| - | ---- | -------- | ------ | ----- | ------- | ----------- |
| 1 | `Test cross: bb x Bb`; also `bb x Bb is called a test cross` | answer "bb x Bb" | "**Bb** x Bb": another cross, teaches wrong genetics | `Logic/Fact.swift:81` | **high** | not new, not listed |
| 2 | `Unit of mass: kg (kilogram)`, same for `m (metre)`, `s (second)` | "kg (kilogram)" | "Kg (kilogram)", "M (metre)", "S (second)", also in questions and This or that | same | medium | not new, not listed |
| 3 | `momentum: kg m/s`; `Dose: mg of drug per kg`; `Unit of length: cm, mm`; `lw and wh`; `ab over 2`; `x and y`; `m s-1: unit of speed` | first symbol unchanged | "Kg m/s", "Mg of drug per kg" (Mg is magnesium), "Cm, mm", "Lw and wh", "Ab over 2", "X and y", "M s-1" | same | medium | not new, not listed |
| 4 | `Bb: carrier of the allele`, blank line, `bb:` (also `TT: tall` / `tt:`) | a card to fill for "bb", or the line listed | the line vanishes: no card, not listed | `Logic/FactFinder.swift:182` (compares without capitals) | low | not new, not listed |
| 5 | six genotype cards `bb: blue eyes` ... `TT: ...`, 200 seeds | Bb and BB can be wrong answers for bb | never: only Tt, tt, TT are offered, so the question is too easy | `Logic/WrongAnswers.swift:71` (distance ignores capitals) | low | not new, not listed |
| 6 | `The mass is 5 g. The time is 3 s. Speed is distance over time.` | three sentences | not cut after "s.": card "The mass is 3 s. Speed is distance over time." | `Logic/PlainNoteLanguage.swift:80` (stand-in only) | low | not new, close to known "two facts in one card" |

One cause for 1 to 3: a short first word is kept only when it is the whole text or no letter or number follows.

## Part F
| Check | Result |
| ----- | ------ |
| Continue after delete (top, some, all), blank card, change of type, edit, set deleted; flashcards (no microphone) and practice on top; 833 continued runs | pass: "question N of M" matched the screen, no old text, no place left |
| Set changes while the round is played, 1,404 runs | pass |
| Difficulty and missed mark counted once, both of the above | pass |
| Third hard card after a delete, 17,290 places; unchanged round keeps its order; set order stays | pass |
| `sets.json` not opened, then good run: places, missed, difficulty, folders, drafts, sessions | pass. Reset stats afterwards clears as it should |
| Flashcard round over midnight: straight, left before, left after | pass: counts for the 24th only |
| "1 card", "1 set", "0 cards" | pass |

| # | Steps | Expected | Actual | Where | Matters | New / known |
| - | ----- | -------- | ------ | ----- | ------- | ----------- |
| 7 | Delete the starter set History. Run where `sets.json` cannot be opened (History shows again): start History, answer, leave. Next run opens the file | set on Study as before | `currentSet` is the deleted History | `Store/SessionKeeper.swift:73` | low (no Study screen yet) | not new, not listed |

## Not run or not testable
Xcode build, Simulator, iPhone, screens and ui-spec, VoiceOver, Reduce Motion, large text, permissions, airplane mode, NaturalLanguage, on-device model, real microphone and speech: not run. AirPods motion, camera, vibration, stem presses: not testable here. Reset stats in the middle of a round and flipping were not probed by me (suite only).

## Retest (`cd03581`)
Fresh copy, old Part C probes and finding 7 again, new probes. Whole suite once: **757 pass, 0 warnings**, `printCards` skipped.

| # | Result |
| - | ------ |
| 1 "bb x Bb" | pass |
| 2 "kg (kilogram)", "m (metre)", "s (second)" | pass |
| 3 all the notes listed there | pass. Same kind of error remains in R1 |
| 4 "bb:", "tt:" next to "Bb:", "TT:" | pass: a card to fill. Side effect in R2 |
| 7 `currentSet` after a run without `sets.json` | pass. A normal run and one after starting over still set it |
| 5, 6 | left on purpose, unchanged |
| Rest of Part C; "a + b", "a (acceleration)", "in (inch)", "as", "no", "is"; ordinary sentences in term, meaning, question, true/false | pass |

**Retest: 1, 2, 3, 4 and 7 pass. Three new or remaining points (R1 to R3): FAIL on these.**

| # | Note | Expected | Actual | Where | Matters | New / known |
| - | ---- | -------- | ------ | ----- | ------- | ----------- |
| R1 | `current: i r`; `Voltage: i x R`; `Product: a x b` | "i r", "i x R", "a x b" | "I r", "I x R", "A x b": "i" and "a" are taken for words | `Logic/Fact.swift:84`, `NoteWords.swift:31` | medium (physics, maths) | not new; "a x b" is near the known limit "a and b" |
| R2 | `Ox: a castrated bull`, blank line, `ox:`. Same with `Go:`/`go:`, `pH:`/`ph:`, `Pi is ... diameter.`/`pi:`, `Ox:`/`an ox:` | no blank card, the term is explained | a second, blank card to fill ("ox", "go", "ph", "pi", "An ox") | `Logic/FactFinder.swift:183` | low (the user can delete it) | new since `4c39d75` |
| R3 | `ox bow lake: a curved lake`; also `Peak: mt Everest`, `Person: dr Smith`, `Church: st Paul's`, `Art style: op art`, `Phrase: oh my` | capital, as for other words | stays small: "ox", "mt", "dr", "st", "op", "oh" are not in the list | `Logic/NoteWords.swift:31` | low (only when typed small) | new since `4c39d75` |

Not failures, for the lead: "x-axis" and "p-value" become "X-axis", "P-value" (as before). The [P] "short foreign words stay small" reaches further than "la casa": "im Kern der Zelle" and "в ядре клетки" now start small, so notes in such a language lose many capitals. `he (helium): a noble gas` gives no card and is listed.
