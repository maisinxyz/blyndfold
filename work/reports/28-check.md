# Task 28 check: notes to cards, and keeping a draft

**Result: FAIL.** The suite passes, but the rules method makes cards that teach wrong things, loses facts without listing them, and takes minutes on long text without full stops.

Checked at commit `11f2098`, branch `sets-logic`, Linux, Swift 6.1.3, debug build. Language rules: `PlainNoteLanguage` (the only one there is; no NaturalLanguage version is written).

## How to repeat
`LogicTests/Tests/LogicTests/ProbeTests.swift` (scratch file, do not commit). Put the notes in a file, each case under a line `=== name` (`\t` and `\r` are decoded), then in `LogicTests/`: `PROBE_INPUT=<file> PROBE_SEED=1 bt test --skip-build --filter probeCards`. Seed 1 unless said. In the output below, P = prompt, A = answer, X = wrong answers. There are no screens, so there are no screenshots; the printed cards are the evidence.

## Suite
- `bt build --build-tests` from a fresh scratch folder: 0 warnings.
- `bt test`: 565 tests passed, 1 skipped (`printCards`, off by default).

## Findings: wrong card taught

**W1. Minus, plus and ">" are lost** (a coder is on minus; all cases listed)
Expected: the sign stays, or the line is skipped. Actual:

| Input | Card |
| --- | --- |
| `Charge of an electron: - 1` | true/false "Charge of an electron: 1." = **true** |
| `Absolute zero: - 273 °C` | A "273 °C" |
| `Freezing point of nitrogen: - 210 °C` | A "210 °C" side |
| `Melting point of oxygen is - 219 °C` | A "219 °C" |
| `Lowest point:  – 430 m` | value shows as 430 m |
| `\| Electron \| - 1 \|`, `Electron<tab>- 1`, `Oxide<tab>- 2` | "1", "2" |
| `Q: What is 3 minus 5? A: - 2` | A "2" |
| `Absolute zero:` then `- 273 °C` on the next line | A "273 °C" |
| `-OH: hydroxyl group`, `-COOH: carboxyl group`, `-NH2: ...`, `-CHO: ...` | "OH", "COOH", "NH2", "CHO" |
| `-x: the additive inverse of x` | "X: the additive inverse of x." = **true** |
| `-.5: minus one half` / `-π: minus pi` / `-a: opposite of a` | ".5" / "Π" / "A" |
| `-ase: ending of enzyme names`, `-itis: ...` | "Ase", "Itis" |
| `+1: charge of a proton`, `+5: gain of five`, `+ve: ...` | "1: charge of a proton." = true, "5", "Ve" |
| `>100 °C: water is a gas` | P "100 °C" A "Water is a gas" |
| `>5: large` | P "5" A "Large" |

Kept correctly: `: -273`, `:-273`, `: −1` (U+2212, also spaced), `: –273`, `±5`, `: ± 39`, `2-`, `2+`, `Na+`, `Cl-`, `<0`, `≥18`, `−e`, `-√2`, `-$5`, table cell `-2`.

**W2. A "!" is cut off: factorials become wrong**
`Factorial of five: 5!` → flashcard "Factorial of five" = **"5"**. `Factorial of three: 3!` → "Factorial of three: 3." = **true**. `Five factorial is 5!` → "Five factorial is 5." = true. Expected: "5!".

**W3. The same value in other writing is used as the "wrong" one**
Expected: -1 and −1, 100°C and 100 °C, 3.14 and 3,14, 1,000 and 1000, +1 and 1 count as the same. Actual:
- Seed 4, input `Ice point: 0 °C / Steam point: 100°C / Boiling point of water: 100 °C / Water boils at: 100 degrees Celsius`: "Steam point: 100 °C." = **false** (it is true).
- Seed 4, `Value of pi: 3.14 / Pi to two places: 3,14`: "Value of pi: 3,14." = **false**.
- Seed 4, `A kilometre: 1,000 m / One km: 1000 m`: "A kilometre: 1000 m." = **false**.
- Seed 4, `Zero kelvin: -273°C / Zero K in Celsius: −273 °C / Absolute zero: -273 °C`: "Zero kelvin: -273 °C." = **false**.
- Seed 4, `Charge of a proton: +1 / Charge of a positron: 1`: "Charge of a positron: +1." = **false**.
- Seed 1, `Charge of an electron: -1 / Charge of an antiproton: −1 / Charge of a chloride ion: –1 / Charge of a proton: +1`: multiple choice P "-1" A "electron", X **"antiproton", "chloride ion"** (all three are -1).
- Seed 1, the pi and km notes: X "Pi to two places" for "3.14", X "One km" for "1,000 m".

**W4. A sentence broken over two lines gives a card with half a sentence**
- `The function of the mitochondria is to make` / `energy for the cell.` → "The function of the mitochondria" = **"To make"**; second line listed as skipped.
- `Napoleon Bonaparte was a French general who` / `crowned himself emperor in the year 1804.` → = "A French general who".
- `The mitochondrion is the organelle that` / `produces most of the energy in a cell.` → = "The organelle that".
- `Photosynthesis is the process that turns light into` / `chemical energy inside plants.` / `Glucose: sugar` ... → multiple choice P "The process that turns light into".

Expected: the lines are joined, or nothing is made.

**W5. The wrong answer is also right, or a "false" statement is true (same meaning, other words)**
The plain language rules see letters only. NaturalLanguage may do better; that is not built and not tested.
- `Big: large in size / Large: big in size / Small: little in size / Little: small in size / ...` → P "Large in size" A Big, X **Large**; P "Little in size" A Small, X **Little**.
- `Start: to begin / Begin: to start / ...` → P "To begin" A Start, X **Begin**.
- `Automobile: a road vehicle with four wheels / Car: a motor vehicle with four wheels / Truck: a large vehicle for goods / Lorry: a big road vehicle that carries goods` → X **Car** for Automobile, X **Lorry** for Truck.
- `Q: Can humans breathe under water? A: Absolutely not.` + `Can sound travel in space? - Never` + other yes/no questions → P "Can sound travel in space?" A Never, X **"Absolutely not"**; P "Can humans breathe under water?" X "Never", "No, it is a star". With `Is glass a liquid? No` also X "Never".
- Seed 4: `Jellyfish: have no brain / Starfish: lack a brain / Sharks: have no bones` → "Jellyfish: have no bones." false (true for jellyfish).
- `A rhombus is a shape with four equal sides` with `A square is ...` → X "A square" is also right. `Orcas are dolphins...` offered as wrong for "Mammals that live in the sea".

**W6. "|" and three spaces are always read as table columns**
- `Absolute value: |x|` → "Absolute value: x." = **true**.
- `The shell command ls | wc counts files.` → P "Wc counts files" A "The shell command ls".
- `Conditional probability: P(A|B)` skipped; `Logical OR in C: a || b` and `Norm: ||v||` → "could not find the answer".
- `Napoleon was not   born in France` (3 spaces) → P "Born in France" A "Napoleon was not".
- `Nucleus :: holds  the   DNA..` → "Nucleus :: holds  the: DNA." = true.

**W7. Several facts on one line become one mixed card**
- `Cathode - negative, Anode - positive` → "Cathode" = "Negative, Anode - positive".
- `Paris is the capital of France, Rome is the capital of Italy.` → P "The capital of France, Rome is the capital of Italy" A Paris.
- `Mitosis: cell division; Meiosis: makes sex cells; Osmosis: water movement` → one card, A Mitosis, the rest as its meaning.
Expected: split, or skipped.

**W8. A formula is cut at its minus**
`x - 5 = 0` → multiple choice P **"5 = 0"** A "X". `F - ma = 0` → P "Ma = 0" A "F". `a - b = c` → "A: b = c." = true.

**W9. A header row without a ruled line becomes a fact**
`Country | Capital` / `France | Paris` / ... → card "Country" = "Capital", and "Country" is offered as a wrong answer.

## Findings: good fact lost

**L1. Vocabulary lists with "=" or arrows give nothing** (0 cards, every line skipped): `casa=house`, `casa = house`, `- casa = house`, `la casa = the house`, `der Hund = the dog, hound`, `casa → house`, `casa->house`, `mesa => table`, `casa-house`. Also bare `F = ma`, `x = -5` (skipped). The task names "=" lists as part of this check.

**L2. A first line vanishes: no card, not listed, and not a heading**
- `Osmosis:` / `Diffusion:` / `Enzyme:` / `Ribosome:` → three help cards; **Osmosis is nowhere**.
- `Mitochondria` / `- powerhouse of the cell` / ... → Mitochondria is nowhere.
- `Osmosis` / `The movement of water through a membrane.` → Osmosis is nowhere.
- `The Great Wall of China is` / `not visible from space with the naked eye.` → first line nowhere.
- `Ellipsis: ...` / `Semicolon: ;` → Ellipsis is nowhere.

**L3. Third table column is dropped without being listed**: `| Term | Symbol | Definition |` / `| Sodium | Na | a soft metal |` → "Sodium: Na"; "a soft metal" is nowhere (a code comment says this is meant).

**L4. Numbered question with its answer below**: `1) What is the powerhouse of the cell?` / `Mitochondria` / `2) What makes proteins?` / `Ribosomes` → two cards "could not find the answer", both answers skipped. Without numbers it works.

**L5. An answer that is only a sign counts as missing**: `Dollar: $`, `Percent: %`, `Degree: °`, `Semicolon: ;`, `Decimal point: .` → help card with blank answer. `💧: water` skipped.

## Findings: the check of model answers (no model is built yet)

**M1. `MadeCardCheck` accepts answers that changed or lost their meaning.** Passed: "273 °C" for `- 273 °C`; "5" for `x = − 5`, `-.5`, `±5`; "10" for `10^3`; "10 m" for `10 m/s`; "Na" for `Na+`; "Cl" for `Cl-`; "Ca2" for `Ca2+`; "000" for `1 000`. Also accepted as four different answers: "-5", "5", "-5.0", "+5"; and "5m" against "5 m". Rejected correctly: 273 for `-273`, `−273`, `–273`; 5 for `=-5`, `(-5)`, `$-5`; 3 or 14 for `3.14`; `3,14`, `1,000`, `0.5`, `m²`, `kg/m³`, `10^-3` pieces.
**M2.** True/false cards are not checked against the notes at all ("Cats are reptiles." = true passes). The code says so; spec 3.8 asks to reject answers not in the notes.
**M3.** If one model card passes, rejected cards and the facts they stood for are neither made by the rules nor listed (3 facts in the notes, 1 card out).

## Findings: ugly
- A meaning ending in a decimal keeps its full stop: `Pi is about 3.14.` → "Pi is about 3.14..", `The version is 2.0.` → P "2.0.".
- `Don't forget: the test is on Monday!` → card with A "Don't forget".
- `[1] Ribosome: makes protein [2]` keeps the citation marks in term and meaning.
- `Table salt is called sodium chloride by chemists.` → answer option "Sodium chloride by chemists".
- `Cells:` above `Unit 4: Ecology` → a help card asking to fill in "Cells".

## Findings: slow

**S1 (serious). One long line: time grows about 5 times per doubling, and cancelling does nothing.** Input: one line, no full stops, no line breaks. Best of three:

| Input | 625 | 1,250 | 2,500 | 5,000 | 10,000 |
| --- | --- | --- | --- | --- | --- |
| words with "is" about every 10th | 0.17 s | 0.58 s | 2.7 s | **14.2 s** | **over 55 s** |
| words with "x:" about every 10th | | | 3.6 s | **15.7 s** | over 55 s |
| "is " repeated (words = count) | | | 4.6 s | 23.8 s | over 55 s |

Cancel after a tenth of the time: it ran to the end each time (8.6 s and 12.1 s later at 5,000). Expected: under 2 s at 10,000 words (the lead's plan), and cancellable. The same words without "is" and ":" take 0.34 s, so the cost is in trying every link place.

**S2. Cancel is slow on normal notes.** "term: meaning" lines, 10,000 words: cancel returns after 0.74 s; 20,000 words: 1.5 s. Probably the line-joining step before the first cancel check.

## Speed that passed (best of three, seconds at 2,500 / 5,000 / 10,000 / 20,000 words)
All linear.
- `term: meaning` lines: 0.32 / 0.67 / 1.59 / 2.65
- `X is Y.` lines: 0.19 / 0.52 / 1.20 / 2.47
- paragraphs: 0.32 / 0.64 / 1.25 / 2.28
- no stops, no breaks, no "is" or ":": 0.09 / 0.18 / 0.34 / 0.67
- lines with "is", no stops (joined as wrapped), at 1,250 to 10,000: 0.13 / 0.26 / 0.52 / 1.02
- tables: 0.16 / 0.33 / 0.70 / 1.37; questions: 0.21 / 0.55 / 0.66 / 1.39
- only ": - " or "-" (up to 20,000): at most 0.012; "a: " repeated: 0.15; whitespace only: 0.011
- one word of 50,000 characters: 0.09

## Keeping a draft at each key press (best of three, debug)
| Cards, words of notes | keepDraft | halfFilled | canSave | needs-help | all screen calls | notesToUse (only on Make cards) |
| --- | --- | --- | --- | --- | --- | --- |
| 3, 0 | 0.6 ms | 0.05 | 0.02 | 0.00 | 0.11 | 0.02 |
| 50, 2,500 | 1.1 | 0.8 | 0.02 | 0.02 | 1.7 | 7.7 |
| 100, 5,000 | 2.1 | 1.8 | 0.02 | 0.05 | 3.6 | 16 |
| 200, 10,000 | **2.7** | 2.3 | 0.02 | 0.06 | 4.7 | 20 |
| 400, 20,000 | 4.6 | 4.5 | 0.02 | 0.13 | 9.2 | 41 |

Pass. A new-set draft, this machine's disk; the phone is not measured.

## What passed
- Suite and warnings (above). Draft speed. `CardMaker`: a failing, empty or made-up model falls back to the rules; cancelling ends in `CancellationError`.
- Signs kept in the cases listed under W1; units °C, m/s, %, $, 10^3, 10^-3, kg/m³, m², mol·L⁻¹ stay whole in the rules' cards.
- Decimals `3.14`, `3,14`, `0.5`, `.5`, thousands `1,000`, `12 000`, `6,371`, times and dates (`10:30`, `1914 - 1918`, `14.07.1789`), `F = ma` after a colon.
- Negative sentences with "not", "never", "no" keep the word; "isn't", "can't", "does not" sentences are skipped and listed.
- Arabic, Chinese, Russian, Hindi, Greek, Japanese and Thai "term: meaning" cards are whole. "X is Y" is only read in English; such lines in other languages are listed.
- `Dr.`, `U.S.`, `E. coli`, `St.`, `e.g.`, `No. 5`; Windows and old Mac line ends; empty and blank notes (nothing made); markdown tables with a ruled line; numbered "term: meaning" lists; synonym pairs with identical meanings are not offered against each other.

## Not tested, or not testable here
- No screens for New set or Paste notes exist: ui-spec 4.4 and 4.5 could not be matched, so no list of differences. Reduce Motion, large text, VoiceOver, permissions, airplane mode on a phone, going back on screen: not testable here. Simulator, Xcode build, AirPods motion, camera, vibration, stem presses: not testable here.
- NaturalLanguage and the on-device model: not written.
- Draft reopening, broken files and typed cards merged with made cards: covered only by the suite, not probed again.
