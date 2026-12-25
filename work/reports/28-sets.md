# Task 28: making sets, folders and notes to cards

December 25, 2026. Branch `sets-logic`, with `brains-5-and-7` merged in. Nothing went to `main`.

## In short
- **Built:** the rules behind New set, Edit set, Paste notes and folders. There are no screens yet, so there is nothing to try on your iPhone.
- **Tests:** 588 tests pass on Linux, no warnings. One test only prints cards and is skipped. The app itself was **not** built: there is no Xcode here.
- **Checked:** one full check, one review and two retests of notes to cards. The last retest failed on one point, formulas such as "ma" turning into "Ma". That was fixed afterwards and has its own test. The lead read it and ran all tests again, but **the checker did not look again**.
- **Open mistakes:** a few kinds of notes can still give a wrong or unfair card. See "Open mistakes". Every card made from notes passes through New set first, so you see it before you study it.
- **For the Mac:** write the NaturalLanguage part, tune one number for it, run all tests, connect the screens, and time it on the iPhone 13. See "What the Mac must do".
- **7 questions for you** at the end. Nothing waits for them.

**The tricky parts in plain words**
- *A dash means many things.* It can be a minus, a bullet, a link between two words or the charge of an ion. The app looks at what touches the dash and what stands around it. If it cannot tell, it makes no card and lists the line.
- *Fair wrong answers.* "Sodium is a metal" also fits potassium. So a short meaning with "a" is only used on a flashcard, never to ask "which one is it?".
- *Half sentences.* When a line stops halfway and the rest stands below it, the app joins them. If it is not sure, it lists both lines.

## What was built
| Part | Files | What it does |
| --- | --- | --- |
| Draft | `Logic/Draft`, `DraftEditing`, `Store/Store+Drafts` | Three blank cards, add, delete, Undo, change the type, what is empty, half-filled or full, when Save works, kept as you type |
| Sets | `Store/Store+Sets`, `Logic/ProgressCleaning` | Save, edit, delete, bring back starter sets. Cards keep their id, so missed cards and open rounds survive |
| Folders | `Logic/Folder`, `SetList`, `FolderStats`, `Store/Store+Folders` | Make, rename, delete, move sets, order, numbers, own stats |
| Notes to facts | `Logic/NoteLines`, `NoteColumns`, `NoteMarkdown`, `NoteSigns`, `NoteWords`, `WrappedLines`, `LineShapes`, `SentenceReader`, `FactFinder`, `Fact` | Reads the notes and finds a term and its meaning |
| Facts to cards | `Logic/QuestionMaker`, `QuestionMakerSettings`, `WrongAnswers` | Makes the four card types with wrong answers from the same notes |
| Model or rules | `Logic/CardMaking`, `CardMaker`, `MadeCardCheck`, `PlainNoteLanguage` | Checks what a model returns, falls back to the rules, and a plain stand-in for NaturalLanguage |

**Existing app file changed:** only `Store/Store.swift` (folders, drafts, and version 2 of `sets.json`, which puts the starter sets in Premade sets).

**This run:** the merge, everything about signs, the points of the check and the review, and more speed. The first run built the rest.

## Tests
- All 588 pass, in about 16 seconds.
- 58 sample notes: lists, headings, tables, paragraphs, typing mistakes, seven other alphabets, formulas, 10,000 words, nothing usable.
- **Speed** in a debug build on Linux, best of three, about 10,000 words. Short "term: meaning" lines: 0.7 to 1.1 s measured by the coder, **2.0 s measured by the checker** with its own notes. The target is under 2 s, so this is on the edge. Paragraphs: about 1.1 s. One long line without full stops: 0.15 s at most, where 5,000 words took 14 s before.
- **Back during the wait** stops within 0.5 s in the slowest case.
- **Keeping the draft** at a key press takes 2 to 3 ms with 200 cards and long notes.
- **Not run:** Xcode, the Simulator, an iPhone, NaturalLanguage, Apple's on-device model. `LoudnessTests` ran with a small stand-in for Apple's Accelerate, so they do not count as run.

## Open mistakes
**Can teach something wrong**
1. Words that mean the same can stand against each other: Big and Large, Start and Begin. The plain stand-in sees letters, not meaning. NaturalLanguage should help; that is not tested.
2. One-word meanings: "Enzymes: proteins" can give "Antibodies: proteins" = false, which is true in real life. It looks just like a vocabulary list.
3. "Charge of an electron - 1" gives 1. After a colon or "is" the minus stays. See question 1.
4. "Arteries carry blood away and veins are thin" gives the term "Arteries carry blood away and veins". Rare.
5. A table without a line under its names, such as "Country | Capital", makes a card of those names.

**Loses a fact**
6. Of a table with three or more columns, only two are used. The rest is not listed.
7. A pasted sentence that goes on in the next line with a capital or a number often gives no card. Both lines are listed.
8. A gap of three spaces inside a sentence can mean that the line is skipped. It is listed.
9. When a model makes the cards, the ones that fail the check vanish without being listed. It also cannot give a card for Needs your help, and a made-up true or false statement passes. There is no model code yet, so this waits for T-10.

**Ugly**
10. In very mixed notes a wrong answer can be silly: "Area of a box: methyl group" = false.
11. Two facts joined by "and" in one sentence become one muddled card.

## 40 sample cards
From the sample notes, printed by the test tool and read by the lead. The lead did not write the code.

| # | Type | Card | Answer | Wrong answers | Weak? |
| --- | --- | --- | --- | --- | --- |
| 1 | Multiple choice | Water moving through a membrane | Osmosis | Mitosis, Hormone, Nucleus | |
| 2 | Flashcard | Mitosis | A cell splitting into two equal cells | | |
| 3 | True or false | Nucleus: the green part that catches sunlight. | false | | |
| 4 | Multiple choice | Saying the opposite of what you mean | Irony | Simile, Metaphor, Alliteration | |
| 5 | Multiple choice | One atom gives electrons to another | Ionic bond | Metal bond, Covalent bond, Neutron | |
| 6 | This or that | Electrons move freely between metal atoms | Metal bond | Ionic bond | "metal" gives it away |
| 7 | Multiple choice | Water turning into vapour | Evaporation | Condensation, Glacier, Rain | |
| 8 | True or false | Condensation: water turning into vapour. | false | | |
| 9 | Flashcard | Square | A shape with four equal sides | | A rhombus too; the notes say so |
| 10 | Multiple choice | The capital of France | Paris | The equator, Cleopatra, Volcanoes | Too easy: mixed notes |
| 11 | True or false | Volcanoes are an imaginary line around the middle of the Earth. | false | | |
| 12 | This or that | The last queen of ancient Egypt | Cleopatra | Volcanoes | Too easy: mixed notes |
| 13 | Multiple choice | Rule by the people | Democracy | Bilingual, Astronomy, An antonym | |
| 14 | True or false | Bilingual means rule by the people. | false | | |
| 15 | Multiple choice | The way plants make sugar from light | Photosynthesis | Glucose, Chlorophyll, Roots | |
| 16 | This or that | Tiny holes under a leaf | Stomata | Roots | |
| 17 | Multiple choice | How far north or south a place is | Latitude | Longitude, Altitude, Scale | |
| 18 | This or that | How high a place is above the sea | Altitude | Latitude | |
| 19 | Multiple choice | String instrument played with a bow | Violin | Harp, Trumpet, Flute | |
| 20 | Multiple choice | The upper house of Congress | Senate | Amendment, Veto, Jury | |
| 21 | Multiple choice | Fe | Iron | Oxygen, Carbon, Sodium | |
| 22 | This or that | Who painted the Mona Lisa? | Leonardo da Vinci | William Shakespeare | |
| 23 | Flashcard | How many bones does an adult have? | 206 | | |
| 24 | Multiple choice | How plnats make food | Photosinthesis | Resperation, Ecosystem, MITOSIS | Keeps the typing mistakes, on purpose |
| 25 | This or that | 1914 - 1918 | World War I | Moon landing | |
| 26 | Flashcard | 1989 | The Berlin Wall falls | | |
| 27 | True or false | Dr. Snow was an animal with hair, e.g. a dog or a whale. | false | | Silly: mixed notes |
| 28 | Multiple choice | Water | H2O | CO2, pH 7, Na+ | "pH 7" does not fit |
| 29 | This or that | Sodium ion | Na+ | Force | "Force" stands out |
| 30 | Multiple choice | Prices going up over time | Inflation | Budget, Loan, Tax | |
| 31 | Multiple choice | Движение воды через мембрану | Осмос | Митоз, Ядро, Фермент | |
| 32 | True or false | 心脏: 围绕地球转的天体. | false | | Ends with a Western full stop |
| 33 | Multiple choice | The dog | Der Hund | Der Käse, Die Katze, Die Straße | |
| 34 | Flashcard, Needs your help | Osmosis | (blank) | | Right: the notes stop at "Osmosis:" |
| 35 | Multiple choice | The king of France until 1792 | Louis XVI | Bastille, The Reign of Terror, Guillotine | Only one is a person |
| 36 | Multiple choice | A road vehicle with four wheels and an engine | Car | Subway, Sailboat, Helicopter | Good: "Automobile" is kept out |
| 37 | Multiple choice | Mammal | Whale | Eagle, Salmon, Frog | Good: "Dog" and "Bat" are kept out |
| 38 | Multiple choice | 4\*3\*2\*1 | Factorial of 4 | Factorial of five, x - 5, CH3 | "CH3" stands out |
| 39 | Multiple choice | Blue eyes | bb | Steam point, Unit of mass, Unit of speed | Too easy: mixed notes |
| 40 | True or false | Osmosis is the capital of France. | false | | Silly: mixed notes |

**What the reading shows:** none of the 40 teaches something wrong. The weak ones come from notes that mix subjects, where the wrong answers are too easy to spot. Notes about one topic give good cards.

## What the Mac must do
1. **NaturalLanguage:** write a type that follows `NoteLanguage` in `CardMaking.swift` (sentences and distance), then run the sample notes with it. "0! = 1", "No. 5 is ..." and "°C. The ..." depend on how sentences are cut.
2. **`sameBelow`** (0.3) was tuned on letters. Apple's distance has another scale, so set it again, with Big/Large as a test.
3. Run all tests, `LoudnessTests` too, and build the app.
4. Measure on the iPhone 13: 10,000 words of notes, and typing with 200 cards. The draft is written on the main thread at every key press. If typing stutters, write it a moment after the last key.
5. Connect the screens when modules 10 and 12 come.

## Built as [P]
Drafts, sets and folders: every choice is in `work/reports/28-plan.md`, parts A to C. New or changed in this run:
- Notes with "=" between words make cards, such as "der Hund = the dog". Arrows do not: those lines are listed.
- A meaning that starts with "a" or "an" and has fewer than 8 words is only used on a flashcard.
- A line that starts with a mark, a space and a number ("- 273") is unclear. It is listed, unless the lines around it show that the dash is a bullet.
- A table with column names: the first column is the term, the second the meaning, unless the names say otherwise. Three columns without names: listed.
- Symbols of one or two letters keep their letters: "kg", "bb", "ma". "Tt" and "TT" count as different answers, "Paris" and "paris" do not.
- "100 °C", "100°C" and "100 degrees Celsius" are the same answer. So are "+1" and "1", and "1,000" and "1000". "-1" and "1" are not.
- A false statement borrows only from a sentence built the same way.
- A term with more than 10 meanings is never a wrong answer, because comparing them all takes too long.
- All numbers are in `QuestionMakerSettings.swift` and `PlainNoteLanguageSettings`.

## Questions for Vince
1. **"Charge of an electron - 1": minus one, or just 1?** Now: 1, because "Moon landing - 1969" looks the same. The other choice is to put such cards under Needs your help, but then every "word - number" line lands there.
2. **Is "=" fine as a link?** The spec does not name it. Now: yes.
3. **Should arrows count too ("casa -> house")?** Now: no, because an arrow often means "leads to".
4. **Are more flashcards fine in exchange for fairer questions?** Now: yes, for short "a ..." meanings.
5. **One-word meanings ("Enzymes: proteins"): keep them in questions?** Now: yes, because vocabulary lists need it.
6. **The first row of a table without a line under it: ask the user?** Now: it becomes a card, unless the names are known, such as "Term | Meaning".
7. **Should columns that are not used be listed as skipped?** Now: no, because the row did give a card.

## Reports and tools
- `28-check.md` (full check), `28-review.md` (review), `28-check-2.md` and `28-check-3.md` (retests), `28-plan.md` (plan).
- swift.org is blocked by the network settings of this cloud environment. Swift 6.1.3 came from the official Docker image `swift:6.1.3-noble` instead.
- The merge brought two small conflicts in the tests: fields of the removed "previous question" rule, and two test helpers with the same name. Both are solved in the tests.
