# Task 49: abbreviations and odd texts for the voice

**Goal:** the rules of `Logic/Spelling.swift` right for more texts, with a long table as tests. Start: "Known to be wrong" in `work/reports/41-say-letters.md`.
**Spec:** engineering-spec 3.4 (reading), D-43. "dee en ay" is Vince's choice and stays, as do the letter names. No pictures.
**Files:** `Logic/Spelling*.swift`, `SpellingTests.swift`, a new table of texts in the tests, `Logic/TrickyWords.swift` only if a text there changes. Not `Output/`.

- First a table of at least 400 texts a student could have on a card (biology, chemistry, physics, geography, history, computers, languages, maths, sentences in capitals, odd signs, other alphabets), each with what the voice must be given and why. Judge each by how a teacher reads it aloud. Then the rules.
- Better where it decides nothing for Vince: words in capitals (RED, SUN, MYTH, DON'T, X-RAY, "WE GO TO WAR"), abbreviations with a vowel (ASCII is a word, IUPAC and UCLA are not), rows such as "HTML CSS" and "DNA RNA ATP", IV drip against Henry IV, XX and XY as chromosomes. General rules before word lists. Lists stay short and in `SpellingSettings`.
- Units and formulas stay as written unless it is certain. What is a matter of taste is left as today and listed as a question.
- In doubt a text stays as written. Never slow: a text of 1,000 words in a few ms.

**Done:** every test passes, `work/reports/49-spelling.md` with what changed, every [P], what is still wrong, and what Vince should listen to.
