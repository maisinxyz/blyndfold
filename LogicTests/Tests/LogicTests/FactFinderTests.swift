import Foundation
import Testing
@testable import Logic

/// Cuts after an end mark and a space. Good enough for the notes in these tests.
private struct SimpleLanguage: NoteLanguage {
    func sentences(in line: String) -> [String] {
        var sentences = [""]
        for word in line.split(separator: " ") {
            sentences[sentences.count - 1] += sentences.last == "" ? String(word) : " \(word)"
            if let last = word.last, ".!?".contains(last), word.count > 2 { sentences.append("") }
        }
        return sentences.filter { !$0.isEmpty }
    }
    func distance(_ a: String, _ b: String) -> Double { 2 }
}

struct FactFinderTests {
    private func find(_ notes: String) throws -> FoundFacts { try FactFinder(language: SimpleLanguage()).find(in: notes) }
    /// Every fact as "term | link | meaning".
    private func facts(_ notes: String) throws -> [String] {
        try find(notes).facts.map { fact in
            switch fact.link {
            case .label: "\(fact.term) | : | \(fact.meaning)"
            case .verb(let verb): "\(fact.term) | \(verb) | \(fact.meaning)"
            case .called(let verb): "\(fact.meaning) | \(verb) | \(fact.term)"
            case .question: "\(fact.meaning) | ? | \(fact.term)"
            }
        }
    }
    private func open(_ notes: String) throws -> [String] { try find(notes).open.map(\.known) }
    private func skipped(_ notes: String) throws -> [String] { try find(notes).skipped }

    // MARK: A term and its meaning

    @Test(arguments: [
        ("Osmosis: movement of water through a membrane", "Osmosis | : | movement of water through a membrane"),
        ("Osmosis:movement of water", "Osmosis | : | movement of water"),
        ("Osmosis : movement of water.", "Osmosis | : | movement of water"),
        ("Osmosis - movement of water", "Osmosis | : | movement of water"),
        ("Osmosis – movement of water", "Osmosis | : | movement of water"),
        ("Osmosis — movement of water", "Osmosis | : | movement of water"),
        ("Osmosis -- movement of water", "Osmosis | : | movement of water"),
        ("osmosis- movement of water", "osmosis | : | movement of water"),
        ("Mitochondria are the powerhouse of the cell.", "Mitochondria | are | the powerhouse of the cell"),
        ("Napoleon was born in Corsica", "Napoleon | was | born in Corsica"),
        ("The colonies were ruled by Britain.", "The colonies | were | ruled by Britain"),
        ("Photosynthesis means making food from light", "Photosynthesis | means | making food from light"),
        ("The study of life is called biology.", "The study of life | is called | biology"),
        ("Water that is frozen is called ice.", "Water that is frozen | is called | ice"),
        ("The first world war (1914 - 1918) was a global war", "The first world war (1914 - 1918) | was | a global war"),
        ("Treaty of Versailles: signed in the U.S.", "Treaty of Versailles | : | signed in the U.S."),
        ("DNA\tcarries genetic information", "DNA | : | carries genetic information"),
        ("DNA     carries genetic information", "DNA | : | carries genetic information"),
        ("细胞：生命的基本单位。", "细胞 | : | 生命的基本单位"),
        ("Клетка - основная единица жизни", "Клетка | : | основная единица жизни"),
        ("IT: information technology", "IT | : | information technology"),
        ("July 4, 1776: Declaration of Independence", "July 4, 1776 | : | Declaration of Independence"),
        ("I: Imperialism", "I | : | Imperialism"),
        ("¿Cómo estás? - How are you?", "¿Cómo estás? | ? | How are you?"),
        ("Placebo means that a fake drug works", "Placebo | means that | a fake drug works"),
        ("Push factor: reason to leave (e.g. war or hunger)", "Push factor | : | reason to leave (e.g. war or hunger)"),
        ("The rule is that energy never gets lost", "The rule | is that | energy never gets lost"),
        ("Respiration:   getting energy from food", "Respiration | : | getting energy from food"),
        ("Respiration:: getting energy from food", "Respiration | : | getting energy from food"),
        ("Respiration:- getting energy from food", "Respiration | : | getting energy from food"),
        ("Respiration:-getting energy from food", "Respiration | : | getting energy from food"),
        ("Respiration   -   getting energy from food", "Respiration | : | getting energy from food"),
        ("Respiration -    getting energy from food -", "Respiration | : | getting energy from food"),
        ("Na+: ion of sodium", "Na+ | : | ion of sodium"),
        ("Cl-: ion of chlorine", "Cl- | : | ion of chlorine"),
        ("C++ - made after C", "C++ | : | made after C"),
        ("Coldest night: -5", "Coldest night | : | -5"),
        ("Enzyme ending: -ase", "Enzyme ending | : | -ase"),
        ("1914 - the war begins", "1914 | : | the war begins"),
        ("Note: Enzymes are proteins that speed up reactions", "Enzymes | are | proteins that speed up reactions"),
    ])
    func oneFact(_ note: String, _ fact: String) throws {
        #expect(try facts(note) == [fact])
        #expect(try skipped(note).isEmpty)
        #expect(try open(note).isEmpty)
    }

    @Test(arguments: ["- ", "* ", "• ", "•", "1. ", "12) ", "(3) ", "a) ", "> ", "- [ ] ", "- [x] ", "  - ", "→ ", "-", "\t1.\t"])
    func bulletsAndNumbersAreTakenOff(_ mark: String) throws {
        #expect(try facts(mark + "Osmosis: movement of water") == ["Osmosis | : | movement of water"])
    }

    @Test func aGenusIsNoListLetter() throws {
        #expect(try facts("E. coli is a bacterium in the gut") == ["E. coli | is | a bacterium in the gut"])
    }

    @Test(arguments: ["**Osmosis**: movement of water", "**Osmosis:** movement of water", "*Osmosis* - movement of water",
                      "__Osmosis__: movement of `water`", "_Osmosis_: ==movement== of water", "[Osmosis](https://a.org): movement of water"])
    func markdownIsTakenOff(_ note: String) throws {
        #expect(try facts(note) == ["Osmosis | : | movement of water"])
    }

    @Test func aParagraphGivesAFactForEverySentenceThatFits() throws {
        let notes = "Cells are the basic unit of life. They were found in 1665. The nucleus is the control center of the cell."
        #expect(try facts(notes) == ["Cells | are | the basic unit of life", "The nucleus | is | the control center of the cell"])
        #expect(try skipped(notes) == ["They were found in 1665."])
    }

    @Test func aSentenceThatWasWrappedIsOneSentence() throws {
        let notes = "Osmosis is the slow movement of water from a high concentration outside to\na low concentration.\nDiffusion is the spreading of particles"
        #expect(try facts(notes) == ["Osmosis | is | the slow movement of water from a high concentration outside to a low concentration",
                                     "Diffusion | is | the spreading of particles"])
    }

    @Test func aWrappedPageIsOneParagraph() throws {
        let notes = """
            Plants
            Chlorophyll is the green pigment that absorbs light. The Calvin
            cycle is the second stage of photosynthesis. Without light the
            process is much slower. Stomata are small openings that let
            carbon dioxide in.
            """
        #expect(try facts(notes) == ["Chlorophyll | is | the green pigment that absorbs light", "The Calvin cycle | is | the second stage of photosynthesis",
                                     "Stomata | are | small openings that let carbon dioxide in"])
        #expect(try skipped(notes) == ["Without light the process is much slower."])
    }

    @Test func aListWithoutBulletsIsNotAParagraph() throws {
        let notes = "Osmosis is the movement of water across a membrane.\nDiffusion is when particles move from high to low\nactive transport needs energy\nask the teacher"
        #expect(try facts(notes).last == "Diffusion | is | when particles move from high to low")
        #expect(try skipped(notes) == ["active transport needs energy", "ask the teacher"])
    }

    @Test func longLinesOfAListStayApart() throws {
        let notes = "osmosis - the movement of water from a high concentration to a low one\ndiffusion - the spreading of particles"
        #expect(try facts(notes).count == 2)
    }

    @Test func theSameFactTwiceIsOneFact() throws {
        #expect(try facts("Osmosis: movement of water\n- osmosis - Movement of water.\nOsmosis is the movement of water").count == 1)
        #expect(try facts("Bank: side of a river\nBank: place for money").count == 2)
    }

    // MARK: Not a fact

    @Test(arguments: [
        "It is the control center of the cell", "This is called osmosis", "That was a long time ago", "They are small",
        "There are four chambers in the heart", "When it rains the ground is wet", "The well-known scientist studied cells",
        "Class starts at 10:30 today", "The score 3:1 surprised us", "See https://example.org/cells", "Video: https://example.org/cells",
        "He ran 5 - 3 miles", "Mitochondria, which are found in cells, are small", "Homework is due on Friday", "Homework: read page 34",
        "Source: Wikipedia", "Vocabulary about\u{0020}plants and how they grow in very dry places",
    ])
    func linesThatDoNotFitAreListed(_ note: String) throws {
        #expect(try facts(note).isEmpty)
        #expect(try skipped(note) == [note])
    }

    @Test func aVeryLongSentenceIsSkipped() throws {
        let long = "Osmosis is " + Array(repeating: "water", count: 60).joined(separator: " ")
        #expect(try facts(long).isEmpty)
        #expect(try skipped(long) == [long])
    }

    @Test func blankLinesHeadingsAndRulesAreNeitherMadeNorListed() throws {
        let notes = "# Biology: cells\n\nChapter 3: Cells\n---\nThe cell\nOsmosis: movement of water\n\n***\nBiology - Unit 4\nTitle\n=====\n"
        let found = try find(notes)
        #expect(found.facts.map(\.term) == ["Osmosis"])
        #expect(found.skipped.isEmpty)
        #expect(found.open.isEmpty)
    }

    @Test func skippedLinesAreTheOriginalsInOrder() throws {
        #expect(try skipped("- eggs\nOsmosis: movement of water\n* **milk**") == ["- eggs", "* **milk**"])
    }

    @Test(arguments: ["", " \n\n ", "---", "???", "\u{200B}"])
    func nothingInTheNotes(_ notes: String) throws {
        let found = try find(notes)
        #expect(found.facts.isEmpty && found.open.isEmpty && found.skipped.isEmpty)
    }

    // MARK: Tables

    @Test func aMarkdownTable() throws {
        let notes = "| Term | Meaning |\n|:---|---:|\n| Osmosis | movement of water |\n| Diffusion | spreading of particles |\n| Mitosis | |"
        #expect(try facts(notes) == ["Osmosis | : | movement of water", "Diffusion | : | spreading of particles"])
        #expect(try open(notes) == ["Mitosis"])
        #expect(try skipped(notes).isEmpty)
    }

    @Test func aTableWithoutARuleLine() throws {
        #expect(try facts("Term\tDefinition\nOsmosis\tmovement of water") == ["Osmosis | : | movement of water"])
        #expect(try facts("France | Paris") == ["France | : | Paris"])
    }

    @Test func linesBetweenTheRowsTakeNoRowAway() throws {
        let grid = "+---+---+\n| Sort | Job |\n+---+---+\n| Vein | brings blood |\n+---+---+\n| Artery | takes blood |\n+---+---+"
        #expect(try facts(grid) == ["Vein | : | brings blood", "Artery | : | takes blood"])
        #expect(try facts("France | Paris\n---\nItaly | Rome").count == 2)
    }

    // MARK: Questions

    @Test(arguments: [
        "What is the capital of France? Paris", "Q: What is the capital of France? A: Paris", "Q: What is the capital of France?\nA: Paris",
        "What is the capital of France?\nParis", "1. What is the capital of France?\n   - Paris", "Q1. What is the capital of France?\n\nA1. Paris.",
        "What is the capital of France? | Paris", "**Question:** What is the capital of France?\n**Answer:** Paris",
        "What is the capital of France? - Paris",
    ])
    func aQuestionWithItsAnswer(_ notes: String) throws {
        #expect(try facts(notes) == ["What is the capital of France? | ? | Paris"])
        #expect(try skipped(notes).isEmpty)
        #expect(try open(notes).isEmpty)
    }

    @Test func questionsAndAnswersInTurns() throws {
        #expect(try facts("What is H2O?\nWater\nWhat is NaCl?\nSalt") == ["What is H2O? | ? | Water", "What is NaCl? | ? | Salt"])
    }

    @Test(arguments: ["What is osmosis?", "Q: What is osmosis?", "What is osmosis?\n\nDiffusion: spreading of particles",
                      "What is osmosis?\nDiffusion: spreading of particles", "- What is osmosis?\n- Diffusion is the spreading of particles",
                      "Q: What is osmosis?\nA:", "What is osmosis?\nWhat is H2O? Water"])
    func aQuestionWithoutAnAnswerNeedsHelp(_ notes: String) throws {
        #expect(try open(notes) == ["What is osmosis?"])
    }

    // MARK: A term with nothing behind it

    @Test(arguments: ["Osmosis:", "Osmosis -", "Osmosis: ?", "Osmosis: ____", "- Osmosis:", "**Osmosis:**",
                      "Mitosis: division of a cell\nOsmosis:\nDiffusion: spreading of particles",
                      "- Osmosis:\n- Diffusion: spreading of particles", "Osmosis:\n\nDiffusion: spreading of particles"])
    func aTermAloneNeedsHelp(_ notes: String) throws {
        #expect(try open(notes) == ["Osmosis"])
        #expect(try skipped(notes).isEmpty)
    }

    @Test func theOriginalLineIsKept() throws {
        #expect(try find("- **Osmosis**:").open.map(\.line) == ["- **Osmosis**:"])
        #expect(try find("- **Osmosis**: movement of water").facts.map(\.line) == ["- **Osmosis**: movement of water"])
    }

    @Test(arguments: ["Organelles:\n- Nucleus: control center\n- Ribosome: makes protein", "Organelles:\nNucleus: control center\nRibosome: makes protein",
                      "- Organelles:\n  - Nucleus: control center\n  - Ribosome: makes protein", "Organelles:\n\n- Nucleus: control center\n- Ribosome: makes protein"])
    func aLabelBeforeAListIsAHeading(_ notes: String) throws {
        #expect(try facts(notes) == ["Nucleus | : | control center", "Ribosome | : | makes protein"])
        #expect(try open(notes).isEmpty)
        #expect(try skipped(notes).isEmpty)
    }

    @Test(arguments: ["Osmosis:\nmovement of water", "Osmosis:\n- movement of water", "Osmosis:\n  movement of water"])
    func theMeaningCanStandOnTheNextLine(_ notes: String) throws {
        #expect(try facts(notes + "\nDiffusion: spreading of particles") == ["Osmosis | : | movement of water", "Diffusion | : | spreading of particles"])
    }

    @Test func aTermThatIsExplainedElsewhereNeedsNoHelp() throws {
        #expect(try open("Osmosis:\n\nOsmosis: movement of water").isEmpty)
    }

    // MARK: Signs in front of numbers

    /// A lost sign teaches a wrong answer. A sign with a space behind it stays as it is typed.
    @Test(arguments: [
        ("Absolute zero: -273 °C", "Absolute zero | : | -273 °C"), ("Absolute zero:−273 °C", "Absolute zero | : | −273 °C"),
        ("Absolute zero: –273 °C", "Absolute zero | : | –273 °C"), ("Absolute zero: —273 °C", "Absolute zero | : | —273 °C"),
        ("Absolute zero: - 273 °C", "Absolute zero | : | - 273 °C"), ("Absolute zero: − 273 °C", "Absolute zero | : | − 273 °C"),
        ("Absolute zero is - 273 °C", "Absolute zero | is | - 273 °C"), ("Absolute zero is – 273 °C", "Absolute zero | is | – 273 °C"),
        ("Loss: - €5 million", "Loss | : | - €5 million"), ("Loss:-$5", "Loss | : | -$5"), ("Slope: -.5", "Slope | : | -.5"),
        ("Charge of an electron - -1", "Charge of an electron | : | -1"), ("Charge of an electron- -1", "Charge of an electron | : | -1"),
        ("Charge of an electron - - 1", "Charge of an electron | : | - 1"), ("X – −5", "X | : | −5"),
        ("Charge of a proton: +1", "Charge of a proton | : | +1"), ("Error: ± 5 mm", "Error | : | ± 5 mm"),
        ("pH of an acid is < 7", "pH of an acid | is | < 7"), ("Pi: ≈3.14", "Pi | : | ≈3.14"), ("Earth's age: ~4.5 billion", "Earth's age | : | ~4.5 billion"),
        ("| Electron | - 1 |", "Electron | : | - 1"), ("Electron\t- 1", "Electron | : | - 1"), ("| Oxide | 2 - |", "Oxide | : | 2 -"),
        ("What is its charge? - -1", "What is its charge? | ? | -1"), ("Q: What is its charge?\nA: - 1", "What is its charge? | ? | - 1"),
        ("What is its charge?\n-1", "What is its charge? | ? | -1"), ("What is its charge?\n- -1", "What is its charge? | ? | -1"),
        ("What is its charge?\n+1", "What is its charge? | ? | +1"), ("pH of a base:\n>7", "pH of a base | : | >7"),
        ("- -5 is the coldest temperature", "-5 | is | the coldest temperature"), ("-5 is the coldest temperature", "-5 | is | the coldest temperature"),
        ("- - 5 is the coldest temperature", "- 5 | is | the coldest temperature"), ("-$5: a small loss", "-$5 | : | a small loss"),
        ("-.5: a slope", "-.5 | : | a slope"), ("+1 is the charge of a proton", "+1 | is | the charge of a proton"), ("* -5: freezer", "-5 | : | freezer"),
        ("Temperature range: -10 to 5", "Temperature range | : | -10 to 5"), ("Temperature range: - 10 to 5", "Temperature range | : | - 10 to 5"),
        ("-10 - 5: temperature range", "-10 - 5 | : | temperature range"), ("World War I: 1914 - 1918", "World War I | : | 1914 - 1918"),
        ("-10 - -5: temperature range", "-10 - -5 | : | temperature range"), ("The slope is - x", "The slope | is | - x"),
        ("The solution is x = - 5", "The solution | is | x = - 5"),
        // The charge of an ion stands behind it.
        ("Cl- is the chloride ion", "Cl- | is | the chloride ion"), ("Cl- - chloride ion", "Cl- | : | chloride ion"),
        ("SO4 2- is the sulfate ion", "SO4 2- | is | the sulfate ion"), ("Na+: sodium ion", "Na+ | : | sodium ion"),
        ("Ca2+ is the calcium ion", "Ca2+ | is | the calcium ion"), ("Chloride: Cl-", "Chloride | : | Cl-"), ("| Chloride | Cl - |", "Chloride | : | Cl -"),
        ("The ending of an enzyme is called -ase", "The ending of an enzyme | is called | -ase"), ("- -ase: ending of an enzyme", "-ase | : | ending of an enzyme"),
    ])
    func signsStay(_ note: String, _ fact: String) throws {
        #expect(try facts(note) == [fact])
    }

    /// Is it a bullet or a minus, a link or the charge of an ion? No card can say, so none is made.
    @Test(arguments: ["- 5 is the coldest temperature", "– 5 °C: temperature of the freezer", "+ 1 is the charge of a proton", "> 7: pH of a base",
                      "Absolute zero :- 273 °C", "Cl- chloride ion", "OH- hydroxide"])
    func unclearSignsAreListed(_ note: String) throws {
        #expect(try facts(note) == [])
        #expect(try skipped(note) == [note])
    }

    @Test(arguments: ["What is the charge of an electron?", "Charge of an electron:"])
    func anUnclearAnswerNeedsHelp(_ line: String) throws {
        let found = try find(line + "\n- 1")
        #expect(found.facts.isEmpty)
        #expect(found.open.map(\.line) == [line])
        #expect(found.skipped == ["- 1"])
    }

    /// Other lines with the same bullet, a year or a list number show that the dash is no minus.
    @Test(arguments: [("- Osmosis moves water\n- 5 is the number of oceans", "5 | is | the number of oceans"), ("- 1914: start of the war", "1914 | : | start of the war"),
                      ("When did the war end?\n- 1945", "When did the war end? | ? | 1945"), ("- 1. Osmosis: movement of water", "Osmosis | : | movement of water")])
    func aBulletBeforeANumber(_ note: String, _ fact: String) throws {
        #expect(try facts(note) == [fact])
    }

    // MARK: From the review and the check of task 28

    @Test(arguments: [
        ("Factorial of 4: 4*3*2*1", ["Factorial of 4 | : | 4*3*2*1"]), ("Area: l*w*h", ["Area | : | l*w*h"]), ("Power: 5**2", ["Power | : | 5**2"]),
        ("Bold: a **very** nice *old* thing", ["Bold | : | a very nice old thing"]), ("Permutations of n things: n!", ["Permutations of n things | : | n!"]),
        ("Five factorial is 5!", ["Five factorial | is | 5!"]),
        // Wide gaps in a sentence, and tables.
        ("Osmosis is the movement   of water", ["Osmosis | is | the movement of water"]), ("The movement of   water is called osmosis", ["The movement of water | is called | osmosis"]),
        ("Napoleon was not   born in France", ["Napoleon | was | not born in France"]),
        ("1 | Osmosis | movement of water", ["Osmosis | : | movement of water"]),
        ("Word | Type | Meaning\nubiquitous | adj | found everywhere", ["ubiquitous | : | found everywhere"]),
        ("| No. | Meaning | Word |\n|---|---|---|\n| 1 | water moving | Osmosis |", ["Osmosis | : | water moving"]),
        ("Absolute value: |x|", ["Absolute value | : | |x|"]), ("Conditional probability: P(A|B)", ["Conditional probability | : | P(A|B)"]),
        ("Osmosis|water moving\nDiffusion|particles spreading", ["Osmosis | : | water moving", "Diffusion | : | particles spreading"]),
        // Marks that touch the text.
        ("-ase: ending of enzymes", ["-ase | : | ending of enzymes"]), ("-OH: hydroxyl group\n-COOH: carboxyl group", ["-OH | : | hydroxyl group", "-COOH | : | carboxyl group"]),
        ("-x: opposite of x", ["-x | : | opposite of x"]), ("+ve: positive charge", ["+ve | : | positive charge"]),
        ("-osmosis: water moving\n-diffusion: spreading", ["osmosis | : | water moving", "diffusion | : | spreading"]),
        ("- 3 branches: law, order, court\n- 4 seasons: parts of a year", ["3 branches | : | law, order, court", "4 seasons | : | parts of a year"]),
        // Chapters and headings that hold a fact.
        ("CH4: methane", ["CH4 | : | methane"]), ("CH3 - methyl group", ["CH3 | : | methyl group"]), ("Osmosis: water moving\nBank notes: paper money", ["Osmosis | : | water moving", "Bank notes | : | paper money"]),
        ("Topic 1: Osmosis is the movement of water", ["Osmosis | is | the movement of water"]), ("# Osmosis: movement of water", ["Osmosis | : | movement of water"]),
        ("Osmosis: movement of water\n====", ["Osmosis | : | movement of water"]),
        // Equals signs.
        ("der Hund = the dog", ["der Hund | : | the dog"]), ("casa=house", ["casa | : | house"]), ("F = ma", ["F | : | ma"]), ("x = -5", ["x | : | -5"]),
        ("F = ma is Newton's second law", ["F = ma | is | Newton's second law"]), ("v = d - t", ["v | : | d - t"]), ("x - 5 = 0", ["x - 5 | : | 0"]),
        ("Second law - F = ma", ["Second law | : | F = ma"]),
        // Questions, short labels and signs.
        ("1. What is H2O?\n- Water\n2. What is NaCl?\n- Salt", ["What is H2O? | ? | Water", "What is NaCl? | ? | Salt"]),
        ("1) What is H2O?\nWater\n2) What is NaCl?\nSalt", ["What is H2O? | ? | Water", "What is NaCl? | ? | Salt"]),
        ("What is osmosis?\nOsmosis is the movement of water", ["What is osmosis? | ? | Osmosis is the movement of water"]),
        ("He: helium\nyou: tú", ["He | : | helium", "you | : | tú"]), ("Dollar: $\nDegree: °\nPlus: +\nSemicolon: ;", ["Dollar | : | $", "Degree | : | °", "Plus | : | +", "Semicolon | : | ;"]),
        ("10 °C - 5 °C: temperature range", ["10 °C - 5 °C | : | temperature range"]),
        ("Melting point: -39 °C; boiling point: 357 °C", ["Melting point | : | -39 °C", "boiling point | : | 357 °C"]),
        // A sentence over two lines.
        ("Napoleon was a French general who\ncrowned himself emperor.", ["Napoleon | was | a French general who crowned himself emperor"]),
        ("Light is\nnot heavy at all.", ["Light | is | not heavy at all"]),
        ("The Battle of Hastings was fought in the year\n1066 between two armies.", ["The Battle of Hastings | was | fought in the year 1066 between two armies"]),
        ("The computer was designed by\nCharles Babbage.", ["The computer | was | designed by Charles Babbage"]),
        // From the retest.
        ("| Organ | Function | Location |\n|---|---|---|\n| Heart | pumps blood | chest |", ["Heart | : | pumps blood"]),
        ("In   en\nThe   el", ["In | : | en", "The | : | el"]), ("O2- = oxide ion", ["O2- | : | oxide ion"]), ("meiosis=4 different cells", ["meiosis | : | 4 different cells"]),
        ("Enzyme: a catalyst\n====\nLipid: fat", ["Enzyme | : | a catalyst", "Lipid | : | fat"]),
        ("- 1. What is H2O?\n- Water\n- 2. What is NaCl?\n- Salt", ["What is H2O? | ? | Water", "What is NaCl? | ? | Salt"]),
        ("-ase: ending of enzymes\n-ose: ending of sugars", ["-ase | : | ending of enzymes", "-ose | : | ending of sugars"]),
        ("-osmosis: water moving\n-diffusion: spreading\n-cell: unit of life", ["osmosis | : | water moving", "diffusion | : | spreading", "cell | : | unit of life"]),
        ("aus: out of\nmit: with", ["aus | : | out of", "mit | : | with"]),
        // The end of a text.
        ("Pi is about 3.14.", ["Pi | is | about 3.14"]), ("[1] Ribosome: makes protein [2]", ["Ribosome | : | makes protein"]), ("Element: a[1]", ["Element | : | a[1]"]),
    ])
    func readsWhatIsThere(_ note: String, _ expected: [String]) throws {
        #expect(try facts(note) == expected)
        #expect(try open(note).isEmpty && skipped(note).isEmpty)
    }

    /// No card, but nothing is lost: every line is listed.
    @Test(arguments: [
        "ubiquitous | adj | found everywhere", "No insects are mammals", "Newton said that gravity is a force", "Another cause was nationalism",
        "Water boils at 100 °C\n\nWW2 ended in 1945\n\nThe heart has four chambers", "a = b = c", "osmosis -> water moving\ndiffusion → particles",
        "Osmosis\nmovement of water through a membrane", "Osmosis\nThe movement of water through a membrane.", "Mitochondria\n- powerhouse of the cell\n- two membranes",
        "Freezer: -18 °C, fridge: 4 °C", "Cathode - negative, Anode - positive", "Paris is the capital of France, Rome is the capital of Italy.",
        "The function of the mitochondria is to make\nenergy for the cell.", "The shell command ls | wc counts files.", "Don't forget: the test is on Monday!",
        "Biology notes: cells", "Never mix acid with   water",
        "The telephone was invented by Alexander Graham\nBell. It rang.", "The engine was improved by James\nWatt in 1769.", "The computer was designed by", "Rome is in",
    ])
    func whatIsNotSureIsListed(_ note: String) throws {
        let found = try find(note)
        #expect(found.facts.isEmpty && found.open.isEmpty)
        #expect(found.skipped == note.split(separator: "\n").map(String.init))
    }

    @Test func aWholeLineAboveANewSentenceStaysACard() throws {
        #expect(try facts("Napoleon was a king\nIt was cold.") == ["Napoleon | was | a king"])
    }

    @Test func labelsWithoutMeaningsAreAllAsked() throws {
        #expect(try open("Osmosis:\nDiffusion:\nEnzyme:") == ["Osmosis", "Diffusion", "Enzyme"])
        #expect(try open("Ellipsis: ...\nSemicolon: ;") == ["Ellipsis"])
        #expect(try open("What is osmosis?\nDiffusion is the spreading of particles") == ["What is osmosis?"])
        #expect(try open("Absolute zero:\n- 273 °C\n\n- Osmosis: water moving") == ["Absolute zero"])
    }

    /// Back is tapped while one very long line is read.
    @Test func cancellingStopsInsideALine() async {
        struct Cancelling: NoteLanguage {
            func sentences(in line: String) -> [String] { withUnsafeCurrentTask { $0?.cancel() }; return ["Osmosis is water", "Ice is cold"] }
            func distance(_ a: String, _ b: String) -> Double { 2 }
        }
        let task = Task { try FactFinder(language: Cancelling()).find(in: "one line").facts.count }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test func oneNumberWithOtherSignsIsOneFact() throws {
        #expect(try facts("Absolute zero: -273 °C\nAbsolute zero: −273 °C\nAbsolute zero: - 273 °C").count == 1)
        #expect(try facts("Charge of a proton: +1\nCharge of a proton: 1").count == 1)
        #expect(try facts("World War I: 1914-1918\nWorld War I: 1914 – 1918").count == 1)
        #expect(try facts("Change: 5\nChange: -5").count == 2)
    }

    @Test func cancellingStopsIt() async {
        let task = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try find("Osmosis: movement of water").facts.count
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    /// bb is another gene than Bb, but osmosis is Osmosis.
    @Test func anOpenSymbolIsNotKnownInOtherCapitals() throws {
        #expect(try open("Bb: carrier of the allele\n\nbb:") == ["bb"])
        #expect(try open("TT: tall\n\ntt:\n\nTT:") == ["tt"])
        #expect(try open("Osmosis: movement of water\n\nosmosis:") == [])
    }

    /// An ox is an Ox. But "Ab" and "ab" are two gametes, "Mg" and "mg" magnesium and milligram, "ID" and "id" two things (D-35).
    @Test func anOpenShortWordIsKnownWithACapital() throws {
        for notes in ["Ox: a castrated bull\n\nox:", "ox: a castrated bull\n\nOx:", "Ox: a castrated bull\n\nan ox:", "Go: a board game\n\ngo:",
                      "Pi is the ratio of circumference to diameter.\n\npi:"] {
            #expect(try open(notes) == [], "\(notes)")
        }
        #expect(try open("Ab: a gamete of the plant\n\nab:") == ["ab"])
        #expect(try open("Mg: a light metal\n\nmg:") == ["mg"])
        #expect(try open("ID: a card with your name\n\nid:") == ["id"])
        #expect(try open("ox:\n\nOx:").count == 1)
    }
}
