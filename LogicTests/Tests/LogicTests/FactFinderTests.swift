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
}
