# Module 3 in the cloud: cards and starter sets (task 12, 2026-12-23)

Branch `module-3-cards`, from `review/module-2`. No file that already existed was changed.

**State:** the types, the loader, the 75 cards and the tests are done and pass on Linux. The list screen is written but has **never been built or run**, because this machine has no SwiftUI. The module is not finished until the Mac checks below are done and Vince has read the 75 questions.

## What was built

| File | What it does |
| --- | --- |
| `Logic/Card.swift`, `Logic/StudySet.swift` | The two types, field for field as in 4.3. Nothing else from 4.3 |
| `Logic/StarterSets.swift` | `StarterSets.load(from:)` turns the file into `[StudySet]`, or gives one clear error: missing, or could not be read |
| `Resources/starter-sets.json` | Five sets of 15 cards, word for word from the appendix, with fixed ids |
| `Screens/CardListView.swift` | The plain list. Not connected to `ContentView`, as asked |
| `LogicTests/Tests/LogicTests/StarterSetsTests.swift` | 9 new test functions |

Covers: all five subjects have one in ui-spec 5.1 and the files exist: Biology contours, Chemistry halftone (Dots), Physics orbits, Geography waves, History cubes.

## What was tested, and how

| Check | Result |
| --- | --- |
| Logic tests, Swift 6.1.3 on Linux, clean build | 67 of 67 pass, no warnings. swift.org is blocked here, so Swift came from Ubuntu's package mirror, in a separate folder outside the repo |
| The file against the appendix | Same 75 cards, words and order. Checked by the Swift test and by separate scripts from the checker and the reviewer |
| Broken on purpose, in a copy | All required breaks were caught: a changed word, swapped cards, a double id, a missing or repeated answer, an empty question, "True" with a capital, a deleted or cut-off file, a loader that hides the error |
| Missing or broken file | Clear error, no crash |
| `CardListView` | **Not built, not run.** Only read by three agents, plus a syntax check that knows nothing about SwiftUI |

**Review:** five findings. Three were handled: the later app type `Result` (4.3) would have stopped the list from compiling, the rows had no outline, and the comment on the id test was misleading (a comment change only, see "Later"). Two are only noted: the technical cause of a broken file is kept in the error but not logged, and all five sets have the same `made` date.

**Checker:** pass on types, file, loader and tests. The list screen is "not testable here".

## [P] choices

1. The file is a plain list of `StudySet`, with no version number: it ships with the app and is never migrated.
2. Ids: Biology starts with B1 as in 4.3, then C1 Chemistry, D1 Physics, E1 Geography, F1 History. The end is the card's number, and the set itself is 0.
3. Every answer starts with a capital ("a virus" is "A virus"), as in the 4.3 examples. Questions are exactly as written.
4. True and false are stored as "true" and "false" (4.3). The list shows them with a capital.
5. `made` is 2026-12-23 for all five sets. "Newest first" is then a tie, so sorting must fall back to the order in the file.
6. `folder` is empty. The Premade sets folder (D-131) is not in this task.
7. Error texts: "The starter sets are missing." and "The starter sets could not be read."
8. The loader checks the shape of the file, not the content. A valid but empty list would load as no sets. The tests stop that before it ships.
9. List screen: the words "Right:" and "Wrong:" instead of icons, wrong answers in #E79A9E, system text styles instead of the sizes in ui-spec 3.3, a plain background without the Dots, a 1 point outline, 32 between sets, 16 inside a card, 6 between lines. It has no approved picture.
10. The fields of `Card` and `StudySet` come straight from 4.3, which is itself [P].

## What the lead must check on the Mac

1. `swift test` in `LogicTests/`.
2. Show `CardListView()` for a moment in place of `ContentView()` in `MyApp.swift`. It must build with no warnings.
3. All five sets show, numbered 1 to 15. This also proves that `AppFiles` finds the file in the real app, which could not be tested here.
4. Largest text size: everything wraps, nothing is cut off.
5. VoiceOver: each card is one stop that reads the type, question, right and wrong answers. The headings rotor jumps between sets.
6. With a wrong file name for a moment: the error shows, no crash.
7. Airplane mode, and a smaller and a larger iPhone.
8. Connect the list so Vince can read all 75.
9. Add the lines to `work/ai-log.md` and `work/progress.md`. The task did not allow this session to change them. For the log: coder, checker, reviewer and runner agents, with a cloud lead.

**Later:** once Vince approves the questions, an id stays with its question for good. Before module 7 saves progress, change `idsAreFixedAndUnique` to a fixed list of ids and questions, because now it only checks the position. A changed question must change in both `engineering-spec.md` and the JSON, or a test fails on purpose.

## The code in plain words, for Vince

- The app gets all the sets or one clear error, never half.
- One test reads the questions straight out of the spec and compares them with the app's file, so they cannot drift apart unnoticed. It fails if it does not find exactly 75.
- The list reads the file once, when it first appears, and keeps the sets or the error.
- `Swift.Result` is written in full because the app will later have its own type called `Result`.

# Fact check of all 75 questions

Nothing was changed in the file or the spec. **Vince decides on every change.**

Read from the appendix of `engineering-spec.md`. Checked from general knowledge, with no online search. Nothing was heard in the app voice, so notes on sound are a judgement. The right answer is in italics. Vince decides on every change.

## Fact check 1: Wrong or more than one right answer (3)

No marked answer is wrong. In these three, a wrong answer can be defended.

### Chemistry 11
- **As written:** **Multiple choice:** What is the number of protons in an atom called? *Atomic number*, mass number, isotope number, charge number
- **Problem:** "Charge number" can be defended. The charge number of a nucleus is its number of protons, which is the atomic number.
- **Suggested:** What is the number of protons in an atom called? *Atomic number*, mass number, neutron number, isotope number

### Geography 6
- **As written:** **This or that:** Which country is larger? *Russia*, China
- **Problem:** "Larger" does not say in what. Russia has more land, but China has far more people, so China can be defended.
- **Suggested:** Which country has more land? *Russia*, China

### History 12
- **As written:** **This or that:** What did Julius Caesar rule? *Rome*, Greece
- **Problem:** Greece was under Roman control in Caesar's time, so "Greece" can be defended. Rome is clearly the better answer, but the other is not false.
- **Suggested:** Which city did Julius Caesar rule from? *Rome*, Athens

## Fact check 2: Unclear (3)

### Biology 14
- **As written:** **True or false:** Plants breathe out only at night. *False*
- **Problem:** Plants do not breathe, and "breathe out" does not say which gas. Many students learn that plants give off carbon dioxide at night and oxygen by day, so a good student could nod for True. The point meant is that respiration goes on day and night.
- **Suggested:** Plants carry out respiration only at night. *False*

### Chemistry 8
- **As written:** **Multiple choice:** Which metal is liquid at room temperature? *Mercury*, lead, tin, zinc
- **Problem:** The wrong answer "lead" has two sounds. Read alone, the voice may say "leed", as in "lead the way". Not tested here.
- **Suggested:** Which metal is liquid at room temperature? *Mercury*, copper, tin, zinc

### Physics 15
- **As written:** **Multiple choice:** What is the unit of power? *Watt*, volt, newton, ohm
- **Problem:** The right answer "Watt" sounds just like "what?" when it is heard alone. A small "the" fixes it.
- **Suggested:** What is the unit of power? *The watt*, the volt, the newton, the ohm

## Fact check 3: Fine but could be better (11)

The marked answer is right and no other choice is a good answer. These can stay as they are.

### Biology 2
- **As written:** **True or false:** An adult human has 206 bones. *True*
- **Problem:** 206 is the usual number. Some healthy adults have a few more or fewer.
- **Suggested:** An adult human usually has 206 bones. *True*

### Biology 3
- **As written:** **Multiple choice:** Which part of the cell makes most of its energy? *Mitochondria*, nucleus, ribosome, cell wall
- **Problem:** Energy is not made, it is changed from one form to another. This also clashes with Physics 14 (energy cannot be created). "Its" is vague too. The answer is right. This is one of the five walkthrough cards.
- **Suggested:** Which part of a cell releases most of the energy from food? *Mitochondria*, nucleus, ribosome, cell wall

### Biology 9
- **As written:** **This or that:** Which makes its food from sunlight? *A plant*, a mushroom
- **Problem:** Food is not made from sunlight. It is made from carbon dioxide and water, using sunlight.
- **Suggested:** Which uses sunlight to make its food? *A plant*, a mushroom

### Biology 11
- **As written:** **Multiple choice:** How many chromosomes are in most human cells? *46*, 23, 44, 48
- **Problem:** By count, most human cells are red blood cells, and those have no chromosomes when mature. 46 is still the only right choice here.
- **Suggested:** How many chromosomes are in the nucleus of a typical human body cell? *46*, 23, 44, 48

### Biology 12
- **As written:** **This or that:** Which carries your genes? *DNA*, fat
- **Problem:** "Genes" sounds like "jeans". The answers make it clear, but only afterwards.
- **Suggested:** Which carries your genetic information? *DNA*, fat

### Biology 13
- **As written:** **Multiple choice:** Which of these animals is warm-blooded? *A bird*, a fish, a frog, a snake
- **Problem:** A few fish, such as the opah, are warm-blooded. Asking about the whole group avoids this.
- **Suggested:** Which group of animals is warm-blooded? *Birds*, fish, frogs, snakes

### Chemistry 3
- **As written:** **This or that:** Which is an acid? *Lemon juice*, soap
- **Problem:** Lemon juice is a mixture that contains an acid. "Acidic" is exact.
- **Suggested:** Which is acidic? *Lemon juice*, soap

### Chemistry 7
- **As written:** **True or false:** A pH below 7 is acidic. *True*
- **Problem:** Strictly, the neutral point is pH 7 only at about 25 degrees Celsius. Fine at school level.
- **Suggested:** At room temperature, a pH below 7 is acidic. *True*

### Chemistry 13
- **As written:** **Multiple choice:** Which of these is water as a gas? *Steam*, ice, snow, frost
- **Problem:** In science steam is a gas, but in daily life it means the white cloud, which is tiny drops of liquid. The other choices are all solid, so the answer is still clear.
- **Suggested:** What forms when water boils? *Steam*, ice, snow, frost

### Chemistry 15
- **As written:** **Multiple choice:** What is the symbol for sodium? *N A*, S, S O, S D
- **Problem:** Good by ear. On the screen, "N A", "S O" and "S D" teach the wrong way to write a symbol. Sodium is written Na.
- **Suggested:** Keep the question. If the app can show one text and speak another, show "Na", "S", "So", "Sd" and let the voice spell the letters. The same choice applies to "G O" in Chemistry 10. If it cannot, keep it as it is.

### Physics 10
- **As written:** **True or false:** Force equals mass times acceleration. *True*
- **Problem:** True for the net force on an object whose mass does not change. One force alone can act with no acceleration, such as a push on a wall.
- **Suggested:** The net force on an object equals its mass times its acceleration. *True*

## Spelling

- Physics 11 has "colours" (British, Canadian). Chemistry 6 has "sulfur" (American, and the international science spelling). Biology 4 has "toward" and Geography 12 has "farther" (both more common in American English).
- This mix is normal in Canadian English. For American, change only Physics 11 to "colors". For British, change "toward" to "towards" and "farther" to "further", and "sulfur" can stay as the science spelling. No rule for this was found in the specs, so Vince picks one.

## Checked and left alone

- Biology 8: skin is the usual textbook answer. Some scientists argue about what counts as one organ, but none of the other choices is a better answer.
- History 3: Canada gained full independence in steps after 1867, but 1867 is the usual date and no other choice fits.
- Geography 15: the answer is right. Listen once to how the voice says "Brasília" and "São Paulo".
- Multiple choice with only two of the wrong answers: every question still works, whichever two are picked.

## All 75

| Set | No. | Question | Verdict |
| --- | --- | --- | --- |
| Biology | 1 | Which is usually bigger? | OK |
| Biology | 2 | An adult human has 206 bones. | See above: Fine but could be better |
| Biology | 3 | Which part of the cell makes most of its energy? | See above: Fine but could be better |
| Biology | 4 | Arteries carry blood toward the heart. | OK |
| Biology | 5 | Which gas do plants take in for photosynthesis? | OK |
| Biology | 6 | Which blood cells fight infection? | OK |
| Biology | 7 | Spiders are insects. | OK |
| Biology | 8 | What is the largest organ of the human body? | OK |
| Biology | 9 | Which makes its food from sunlight? | See above: Fine but could be better |
| Biology | 10 | Red blood cells carry oxygen. | OK |
| Biology | 11 | How many chromosomes are in most human cells? | See above: Fine but could be better |
| Biology | 12 | Which carries your genes? | See above: Fine but could be better |
| Biology | 13 | Which of these animals is warm-blooded? | See above: Fine but could be better |
| Biology | 14 | Plants breathe out only at night. | See above: Unclear |
| Biology | 15 | Which organ pumps blood? | OK |
| Chemistry | 1 | Water is made of hydrogen and oxygen. | OK |
| Chemistry | 2 | What is the lightest element? | OK |
| Chemistry | 3 | Which is an acid? | See above: Fine but could be better |
| Chemistry | 4 | Electrons have a positive charge. | OK |
| Chemistry | 5 | Which gas makes up most of the air? | OK |
| Chemistry | 6 | Which is a metal? | OK |
| Chemistry | 7 | A pH below 7 is acidic. | See above: Fine but could be better |
| Chemistry | 8 | Which metal is liquid at room temperature? | See above: Unclear |
| Chemistry | 9 | What is table salt? | OK |
| Chemistry | 10 | The symbol for gold is G O. | OK |
| Chemistry | 11 | What is the number of protons in an atom called? | See above: Wrong or more than one right answer |
| Chemistry | 12 | What charge does a proton have? | OK |
| Chemistry | 13 | Which of these is water as a gas? | See above: Fine but could be better |
| Chemistry | 14 | Helium is a noble gas. | OK |
| Chemistry | 15 | What is the symbol for sodium? | See above: Fine but could be better |
| Physics | 1 | Light travels faster than sound. | OK |
| Physics | 2 | What is the unit of force? | OK |
| Physics | 3 | What is the energy of movement called? | OK |
| Physics | 4 | Sound can travel through empty space. | OK |
| Physics | 5 | What is the unit of electrical resistance? | OK |
| Physics | 6 | Which one has a direction? | OK |
| Physics | 7 | In a vacuum, heavy objects fall faster than light ones. | OK |
| Physics | 8 | Who wrote the three laws of motion? | OK |
| Physics | 9 | What do opposite magnetic poles do? | OK |
| Physics | 10 | Force equals mass times acceleration. | See above: Fine but could be better |
| Physics | 11 | What splits white light into colours? | OK |
| Physics | 12 | Which bends light as it passes through? | OK |
| Physics | 13 | What do two positive charges do to each other? | OK |
| Physics | 14 | Energy can be created from nothing. | OK |
| Physics | 15 | What is the unit of power? | See above: Unclear |
| Geography | 1 | The Pacific is the largest ocean. | OK |
| Geography | 2 | What is the capital of Canada? | OK |
| Geography | 3 | What is the capital of Japan? | OK |
| Geography | 4 | Sydney is the capital of Australia. | OK |
| Geography | 5 | What is the highest mountain above sea level? | OK |
| Geography | 6 | Which country is larger? | See above: Wrong or more than one right answer |
| Geography | 7 | Africa is a country. | OK |
| Geography | 8 | What is the smallest country in the world? | OK |
| Geography | 9 | Where is the Amazon River? | OK |
| Geography | 10 | Canada has the longest coastline of any country. | OK |
| Geography | 11 | Which continent is Kenya in? | OK |
| Geography | 12 | Which is farther north? | OK |
| Geography | 13 | Which continent is India in? | OK |
| Geography | 14 | The equator passes through Brazil. | OK |
| Geography | 15 | What is the capital of Brazil? | OK |
| History | 1 | The First World War began in 1914. | OK |
| History | 2 | Who walked on the Moon first? | OK |
| History | 3 | When did Canada become a country? | OK |
| History | 4 | The Titanic sank in 1950. | OK |
| History | 5 | Who was the first president of the United States? | OK |
| History | 6 | Which was invented first? | OK |
| History | 7 | The Berlin Wall fell in 1989. | OK |
| History | 8 | When did the French Revolution begin? | OK |
| History | 9 | Who built the pyramids at Giza? | OK |
| History | 10 | Napoleon was born in England. | OK |
| History | 11 | Which ship carried the Pilgrims to America in 1620? | OK |
| History | 12 | What did Julius Caesar rule? | See above: Wrong or more than one right answer |
| History | 13 | Where did the Vikings come from? | OK |
| History | 14 | The Second World War ended in 1945. | OK |
| History | 15 | Which country was the Magna Carta written in? | OK |

Total: 75 read, 58 OK, 3 wrong or more than one right answer, 3 unclear, 11 fine but could be better.
