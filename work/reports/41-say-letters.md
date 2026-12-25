# Task 41: Zoey says abbreviations letter by letter

**Summary.** The app now gives Phonon "dee en ay" for DNA, the spelling Vince chose. One function does it, `Logic/Spelling.swift`, and only `PhononVoice` uses it. Apple's voice, the screen, VoiceOver and the speech matcher keep "DNA". The Voice test page has a new section, Tricky words, with 45 texts. **Not built in Xcode and not heard by anyone:** this ran on Linux.

## The rules, in order (all [P])
| Rule | Text | What Zoey is given |
| --- | --- | --- |
| 2 to 5 capitals are spelled, also with punctuation or a hyphen | DNA, (DNA) DNA-based | dee en ay, (dee en ay) dee en ay-based |
| Plural s, and up to 2 small letters before | DNAs, mRNA, mtDNA | dee en ays, em ar en ay, em tee dee en ay |
| Short list that is always spelled | pH, pKa, USSR, ADHD, NADPH, JPEG | pee aitch, pee kay ay, you ess ess ar ... |
| 4 or 5 capitals with a vowel may be a word | HEART, PERU, CERN | as written |
| Short list of 24 words | NASA, NATO, AIDS, NOT, TRUE, RAM | as written |
| Only I, V and X is a roman numeral | World War II, Louis XVI | as written |
| Doubled letters are a genotype | TT, AABB (Bb has only one capital) | as written |
| A digit, +, = or a raised sign touches it | CO2, H2O, Na+, K2 | as written |
| Shouting: capital words in a row, one unlisted with 4 or more letters, or three unlisted | CELL WALL, WHAT IS DNA? | as written |
| ... but few and short is no shouting, and commas or new lines make a list | DNA RNA; DNA, RNA, ATP | spelled |
| Everything else | Vitamin C, NaCl, 5 mL, km/h, U.S., iPhone, São Paulo, example.com | as written |

Also [P]: the letter names, CO and OH are spelled but NO is not, US, WHO and IT are spelled, the section stands last on the page.

## Known to be wrong
- **Spelled, but a word:** 2 or 3 capitals not on the list (RED, SUN, TWO, IT IS), words without A, E, I, O, U (MYTH), DON'T, X-RAY, some short shouted sentences ("WE GO TO WAR"). XL and LIV as numbers.
- **Left, but an abbreviation:** ASCII, IUPAC, UCLA, COOH, IV (drip), XX (chromosomes), AB+, NO (nitric oxide), "HTML CSS", three in a row without commas ("DNA RNA ATP").
- **Not sure:** 16 GB and 5 MW are said as letters.

Better needs a dictionary. In the starter sets only DNA changes.

## Tests
- 427 of 427 logic tests pass (Swift 6.1.3 in Docker), 10 of them new. The new tests failed first. `Loudness.swift` ran with a stand-in for Apple's Accelerate, which is not in the repo.
- The reviewer read the code and tried 640 odd texts on the first version: about 480 right, 45 doubtful, 115 wrong. The main causes were fixed: capital words such as HEART, short words such as HE and IS, and lists on separate lines. The lead ran the same texts again on the final version and read the 93 results that changed: mostly fixes. Some abbreviations with a vowel are now left as written (ASCII, IUPAC, COOH, ACTG), as listed above. The full list was not judged again.
- A short text stays short: `shortText` counts the letters as written. Tested.
- `longestWait` (4 seconds): by calculation the longest short text needs about 1.4 seconds. Not measured.

## Not run
- No Xcode build, so the changed page and `PhononVoice` in the real app are not compiled. The page was read by the coder, the reviewer and the lead.
- No Simulator, no VoiceOver, no larger text, no screenshots.
- No sound. How Phonon reads the letter names, "ay's", or anything left as written is unknown.

## For Vince
Build it, then listen to the list: `work/vince-checks.md`, "Tricky words (task 41)". Most important: all 26 letters, then what is left as written. A wrong letter is one word to change in the table at the top of `Logic/Spelling.swift`.
