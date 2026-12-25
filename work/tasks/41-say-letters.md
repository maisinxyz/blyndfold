# Task 41: Zoey says abbreviations letter by letter

**Why.** Phonon reads "DNA" as a word. On his iPhone Vince chose the spelling "dee en ay". `D N A`, `D.N.A.` and `D-N-A` were not chosen.
**Read:** engineering-spec 3.9 and 4.1, `Output/PhononVoice.swift`, `SessionVoice.swift`, `Speaker.swift`, `Screens/VoiceTestView.swift`, `Logic/VoiceTestCard.swift`. How Phonon itself normalizes text is inside its compiled core, so it cannot be read here. Never change `Phonon/`.
**May touch:** new files in `Logic/` and `LogicTests/`, `Output/PhononVoice.swift`, `Screens/VoiceTestView.swift`, `PhononVoiceTests.swift`. No spec, no `Phonon/`, no file in `work/`.

## A. One pure function in Logic (failing tests first)
Text in, text for Phonon out. One table with the names of the 26 letters, one place, easy to change. Suggested: ay, bee, see, dee, ee, eff, jee, aitch, eye, jay, kay, ell, em, en, oh, pee, cue, ar, ess, tee, you, vee, double you, ex, why, zee (American, as Zoey is).

**Spelled**
- A run of 2 to 5 capitals: DNA, RNA, ATP, USA. Punctuation beside it stays: `DNA,` `(DNA)` `DNA?` `DNA's`. Hyphens split: `X-ray` stays, `DNA-based` is spelled in its first part.
- Plural s: `DNAs` becomes "dee en ays". Say in the report what you give for each letter name that ends in an s sound or odd (`SOSs` is not worth a rule).
- One or a few small letters before the capitals are said as letters too: mRNA, tRNA, rRNA, mtDNA. `pH` is spelled, from a short list of such forms.
- Only letters a to z in ASCII. No doubt, no change.

**Left exactly as written** (each one tested)
- Words said as words: a short list (NASA, NATO, AIDS, UNESCO, UNICEF, OPEC, LASER, RADAR, SCUBA, SONAR ...). Under 25 entries, no dictionary.
- Roman numerals: World War II, Louis XVI, Henry VIII, Chapter IV. But CD, DC, MD, MC, DVD and the like must be spelled if they are abbreviations. Find a small rule, such as only I, V and X, and say what it gets wrong (IV as a drip, XL).
- Shouting: the whole text in capitals with more than one word, or several capital words in a row. But "DNA RNA", "USA" alone and "DNA" alone are answers in a set and must be spelled. Think about "DNA OR RNA" and "TRUE". Choose a small rule and test its edges.
- Single letters: a, I, "Vitamin C", "N, A", "Plan B".
- Genotypes: Bb, TT, BB, bb, Tt. A doubled capital (AA, BB, TT) is left.
- Formulas: CO2, H2O, NaCl, Na+, K+, O2, C6H12O6, and capitals with a digit, sub- or superscript digit, + or = touching them. CO, NO, OH and HCl: decide, list it.
- Units: kg, mL, km/h, kWh, Hz, MHz, dB, kJ. mL and the like must not be taken for mRNA.
- Dotted forms: U.S., e.g., D.N.A. Phonon may handle them, nobody knows here.
- Words of other languages, words with accents, mixed case (iPhone, McDonald, eBay, YouTube), web addresses.

Where the right sound cannot be known, leave the text. Decide small cases yourself, mark each [P] and list it.

## B. Only for Phonon
- `PhononVoice` gives the new text to its maker, nothing else changes. Apple's voice, the screen, VoiceOver and the speech matcher keep the original.
- `shortText` keeps counting the letters of the original text. Test it: a text that is short as written and long as spelled still comes as one piece.
- `longestWait` also depends on short texts: the spelled text is longer to write, not to say. Check that this still holds and say so.

## C. Voice test page: a section "Tricky words"
- About 40 texts, each a button that plays it with `read(.init(text:), with: phonon)`: the same `PhononVoice` as a session.
- All 26 letters in a few groups, in a form that really goes through the function (so groups of 2 to 5 capitals, none of them an exception, a roman numeral or a doubled letter). Test that.
- The starter set texts with unusual words, as written in the sets: DNA, mitochondria, photosynthesis, São Paulo, Brasília, K2, and so on. Plus pH, mRNA, DNAs and one of each "left as written" kind, since Vince must hear how Phonon reads those.
- The list is data in one Logic file, without SwiftUI, tested (no doubles, all letters in it). Say in a comment that it goes away with the page, as `VoiceTestCard` does.
- Each button shows the text itself. Use the page's own building blocks (`PlainButton`, `heading`, `note`), and the same media trait and disabled rule as Speak.

**Done:** all logic tests pass on Linux. The page cannot be compiled here: read it twice. Nothing can be heard here, so nobody claims a word sounds right.
