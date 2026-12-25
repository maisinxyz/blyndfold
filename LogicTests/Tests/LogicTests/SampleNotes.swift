import Testing

/// A term and its meaning that a note says.
struct NoteFact {
    var term, meaning: String
    var isQuestion = false  // the term is the answer and the meaning is the question. A flashcard may then show either side first
}

private func fact(_ term: String, _ meaning: String) -> NoteFact { NoteFact(term: term, meaning: meaning) }
private func asked(_ question: String, _ answer: String) -> NoteFact { NoteFact(term: answer, meaning: question, isQuestion: true) }

/// Notes as a student writes them, with what the rules must make of them (engineering-spec 3.8, 7).
/// Only what the spec or the plan of task 28 promises is demanded. A line that could go either way is in the text,
/// but not in the lists: then only the checks that hold for every note count.
struct SampleNote: CustomTestStringConvertible {
    var name: String
    var text: String
    var facts: [NoteFact] = []      // each must have its own card
    var alsoTrue: [NoteFact] = []   // true too, so never a false statement or a wrong answer. A card is not demanded
    var help: [String] = []         // must be under Needs your help, as the only filled side
    var skipped: [String] = []      // must be in the list of skipped lines
    var notListed: [String] = []    // must not be in that list
    var neverInCard: [String] = []  // no text of a card may hold this
    var neverASide: [String] = []   // no text of a card may be exactly this
    var cards: Int?                 // the exact number of full cards, where there is no doubt
    var skippedCount: Int?          // the exact number of skipped lines, where there is no doubt

    var testDescription: String { name }

    /// Ten thousand words. Fewer seeds, and not printed.
    var isLong: Bool { text.utf8.count > 20_000 }
}

extension SampleNote {
    static let all: [SampleNote] = [
        colons, dashes, markdown, bullets, numbers, isAndAre, meansAndCalled, paragraph, headingBeforeList,
        pipeTable, plainPipes, threeColumns, tabTable, questionsAndAnswers, questionLines,
        typingMistakes, datesAndTimes, webAddresses, abbreviations, formulas, windowsLineEnds,
        russian, greek, arabic, hindi, japanese, chinese, korean, germanWords, mixedLanguages, emoji,
        unfinished, longSentence, pronouns, historyPage, nested,
        duplicates, sameMeaning, nearlySameMeaning, twoMeanings, sharedMeanings,
        threeFacts, twoFacts, oneFact, empty, onlySpaces, nothingUsable, onlyMarks,
        multiplying, genotypes, wordTypes, pdfGaps, looseLines, kinds, notAlive, vocabulary,
        longList, longParagraph,
    ]

    // MARK: Lists

    static let colons = SampleNote(
        name: "Colon list",
        text: """
        Osmosis: water moving through a membrane
        Mitosis: a cell splitting into two equal cells
        Nucleus: the part that holds the DNA
        Ribosome: the place where proteins are built
        Chloroplast: the green part that catches sunlight
        Enzyme: a protein that speeds up a reaction
        Artery: a vessel that carries blood away from the heart
        Neuron: a cell that sends electric signals
        Habitat: the place where an animal lives
        Predator: an animal that hunts others
        Fossil: a very old trace of life in rock
        Hormone: a chemical message in the blood
        """,
        facts: [
            fact("Osmosis", "water moving through a membrane"),
            fact("Mitosis", "a cell splitting into two equal cells"),
            fact("Nucleus", "the part that holds the DNA"),
            fact("Ribosome", "the place where proteins are built"),
            fact("Chloroplast", "the green part that catches sunlight"),
            fact("Enzyme", "a protein that speeds up a reaction"),
            fact("Artery", "a vessel that carries blood away from the heart"),
            fact("Neuron", "a cell that sends electric signals"),
            fact("Habitat", "the place where an animal lives"),
            fact("Predator", "an animal that hunts others"),
            fact("Fossil", "a very old trace of life in rock"),
            fact("Hormone", "a chemical message in the blood"),
        ],
        cards: 12, skippedCount: 0)

    static let dashes = SampleNote(
        name: "Dashes, short and long, and words with a hyphen",
        text: """
        Metaphor - a comparison without like or as
        Simile – a comparison with like or as
        Irony — saying the opposite of what you mean
        Well-known authors - writers most people have heard of
        Alliteration - words in a row that start with the same sound
        Bring the half-read book on Monday.
        """,
        facts: [
            fact("Metaphor", "a comparison without like or as"),
            fact("Simile", "a comparison with like or as"),
            fact("Irony", "saying the opposite of what you mean"),
            fact("Well-known authors", "writers most people have heard of"),
            fact("Alliteration", "words in a row that start with the same sound"),
        ],
        skipped: ["Bring the half-read book on Monday."],
        neverASide: ["Well", "known authors", "Bring the half", "read book on Monday"],
        cards: 5, skippedCount: 1)

    static let markdown = SampleNote(
        name: "Markdown",
        text: """
        # Chemistry

        ## Bonds

        - **Ionic bond**: one atom gives electrons to another
        - **Covalent bond:** two atoms share electrons
        * *Metal bond* - electrons move freely between metal atoms

        ---

        ### Particles
        + `Proton`: a particle with a positive charge
        + __Neutron__: a particle without a charge
        """,
        facts: [
            fact("Ionic bond", "one atom gives electrons to another"),
            fact("Covalent bond", "two atoms share electrons"),
            fact("Metal bond", "electrons move freely between metal atoms"),
            fact("Proton", "a particle with a positive charge"),
            fact("Neutron", "a particle without a charge"),
        ],
        notListed: ["Chemistry", "Bonds", "Particles"],
        neverInCard: ["**", "__", "`", "# ", "---"],
        neverASide: ["Chemistry", "Bonds", "Particles"],
        cards: 5, skippedCount: 0)

    static let bullets = SampleNote(
        name: "Bullets",
        text: """
        • Evaporation: water turning into vapour
        • Condensation: vapour turning into drops
        - Rain - drops falling from a cloud
        * Glacier: a slow river of ice
          • Delta: land built by a river at the sea
        """,
        facts: [
            fact("Evaporation", "water turning into vapour"),
            fact("Condensation", "vapour turning into drops"),
            fact("Rain", "drops falling from a cloud"),
            fact("Glacier", "a slow river of ice"),
            fact("Delta", "land built by a river at the sea"),
        ],
        neverInCard: ["•", "* "],
        cards: 5, skippedCount: 0)

    /// 3.14 is a number, not number 3 of a list.
    static let numbers = SampleNote(
        name: "Numbered list",
        text: """
        1. Triangle: a shape with three sides
        2. Square: a shape with four equal sides
        3) Circle: a round shape without corners
        10. Radius - the distance from the middle to the edge
        11. Diameter - the distance across a circle
        3.14 - the first digits of pi
        """,
        facts: [
            fact("Triangle", "a shape with three sides"),
            fact("Square", "a shape with four equal sides"),
            fact("Circle", "a round shape without corners"),
            fact("Radius", "the distance from the middle to the edge"),
            fact("Diameter", "the distance across a circle"),
            fact("3.14", "the first digits of pi"),
        ],
        neverASide: ["1", "2", "3", "10", "11", "14"],
        cards: 6, skippedCount: 0)

    static let nested = SampleNote(
        name: "Nested list with spaces and tabs in front",
        text: """
        # The brain
        - Cerebrum: the largest part of the brain
            - Frontal lobe: the part that plans and decides
        \t- Occipital lobe: the part that handles sight
                - Cerebellum: the part that keeps balance

        - Brain stem: the part that controls breathing
        """,
        facts: [
            fact("Cerebrum", "the largest part of the brain"),
            fact("Frontal lobe", "the part that plans and decides"),
            fact("Occipital lobe", "the part that handles sight"),
            fact("Cerebellum", "the part that keeps balance"),
            fact("Brain stem", "the part that controls breathing"),
        ],
        notListed: ["The brain"],
        neverASide: ["The brain"],
        cards: 5, skippedCount: 0)

    static let headingBeforeList = SampleNote(
        name: "Heading with a colon before a list",
        text: """
        Organelles:
        - Vacuole: a bag that stores water
        - Lysosome: a bag that breaks down waste
        - Cell wall: a stiff layer around a plant cell
        - Cytoplasm: the jelly that fills the cell
        """,
        facts: [
            fact("Vacuole", "a bag that stores water"),
            fact("Lysosome", "a bag that breaks down waste"),
            fact("Cell wall", "a stiff layer around a plant cell"),
            fact("Cytoplasm", "the jelly that fills the cell"),
        ],
        notListed: ["Organelles:"],
        neverASide: ["Organelles"],
        cards: 4, skippedCount: 0)

    // MARK: Sentences

    static let isAndAre = SampleNote(
        name: "Is, are, was, were",
        text: """
        Paris is the capital of France.
        Volcanoes are openings in the crust of the Earth.
        Cleopatra was the last queen of ancient Egypt.
        The Vikings were sailors from Scandinavia.
        The equator is an imaginary line around the middle of the Earth.
        """,
        facts: [
            fact("Paris", "the capital of France"),
            fact("Volcanoes", "openings in the crust of the Earth"),
            fact("Cleopatra", "the last queen of ancient Egypt"),
            fact("The Vikings", "sailors from Scandinavia"),
            fact("The equator", "an imaginary line around the middle of the Earth"),
        ],
        cards: 5, skippedCount: 0)

    static let meansAndCalled = SampleNote(
        name: "Means and is called",
        text: """
        Democracy means rule by the people.
        Bilingual means able to speak two languages.
        The movement of water through a membrane is called osmosis.
        A word with the opposite meaning is called an antonym.
        The study of the stars is called astronomy.
        """,
        facts: [
            fact("Democracy", "rule by the people"),
            fact("Bilingual", "able to speak two languages"),
            fact("osmosis", "The movement of water through a membrane"),
            fact("antonym", "A word with the opposite meaning"),
            fact("astronomy", "The study of the stars"),
        ],
        neverASide: ["called osmosis", "called an antonym", "called astronomy"],
        cards: 5, skippedCount: 0)

    static let paragraph = SampleNote(
        name: "Full paragraphs",
        text: """
        Photosynthesis is the way plants make sugar from light. It happens in the leaves. Chlorophyll is the green \
        pigment in a leaf. This is why most plants look green. Stomata are tiny holes under a leaf.

        We grew beans in class last week. Glucose is a simple sugar. Roots are the parts that take up water from \
        the soil. They also hold the plant in place.
        """,
        facts: [
            fact("Photosynthesis", "the way plants make sugar from light"),
            fact("Chlorophyll", "the green pigment in a leaf"),
            fact("Stomata", "tiny holes under a leaf"),
            fact("Glucose", "a simple sugar"),
            fact("Roots", "the parts that take up water from the soil"),
        ],
        skipped: [
            "It happens in the leaves", "This is why most plants look green",
            "We grew beans in class last week", "They also hold the plant in place",
        ],
        neverInCard: ["why most plants look green", "We grew beans"],
        cards: 5)

    static let pronouns = SampleNote(
        name: "Lines that start with it, this, that, these, they",
        text: """
        Magma is melted rock under the ground.
        It is very hot.
        This is important for the test.
        That was the second question last year.
        These are called igneous rocks.
        They are found near volcanoes.
        Lava is melted rock above the ground.
        """,
        facts: [fact("Magma", "melted rock under the ground"), fact("Lava", "melted rock above the ground")],
        skipped: [
            "It is very hot.", "This is important for the test.", "That was the second question last year.",
            "These are called igneous rocks.", "They are found near volcanoes.",
        ],
        neverInCard: ["very hot", "important for the test", "second question", "near volcanoes"],
        cards: 2, skippedCount: 5)

    static let longSentence = SampleNote(
        name: "A sentence that never ends",
        text: """
        Gravity: the force that pulls things together
        The reason the teacher gave for the tides is that the moon pulls on the water of the oceans while the Earth \
        keeps turning under it and so the water piles up on two sides and moves along the coast and then the sun \
        joins in and makes the high water higher or lower and after that the wind and the shape of the bay change it \
        again and in some places the difference is taller than a house and in other places nobody even sees that the \
        water moved at all during the whole long day at the beach
        Orbit: the path of a planet around a star
        """,
        facts: [
            fact("Gravity", "the force that pulls things together"),
            fact("Orbit", "the path of a planet around a star"),
        ],
        skipped: ["The reason the teacher gave for the tides is that the moon pulls on the water"],
        neverInCard: ["reason the teacher gave", "nobody even sees"],
        cards: 2, skippedCount: 1)

    static let abbreviations = SampleNote(
        name: "Abbreviations and decimals inside sentences",
        text: """
        A mammal is an animal with hair, e.g. a dog or a whale. Dr. Snow was the doctor who mapped cholera in London. \
        The U.S. Senate is a group of 100 lawmakers. A marathon is a race of 42.2 km.
        """,
        facts: [
            fact("A mammal", "an animal with hair, e.g. a dog or a whale"),
            fact("Dr. Snow", "the doctor who mapped cholera in London"),
            fact("The U.S. Senate", "a group of 100 lawmakers"),
            fact("A marathon", "a race of 42.2 km"),
        ],
        neverASide: ["Snow", "Senate", "S. Senate", "a race of 42", "an animal with hair, e.g", "an animal with hair, e"],
        cards: 4, skippedCount: 0)

    // MARK: Tables

    static let pipeTable = SampleNote(
        name: "Markdown table",
        text: """
        | Term | Meaning |
        |------|:-------:|
        | Latitude | how far north or south a place is |
        | Longitude | how far east or west a place is |
        | Altitude | how high a place is above the sea |
        | Scale | how much smaller a map is than the land |
        """,
        facts: [
            fact("Latitude", "how far north or south a place is"),
            fact("Longitude", "how far east or west a place is"),
            fact("Altitude", "how high a place is above the sea"),
            fact("Scale", "how much smaller a map is than the land"),
        ],
        neverInCard: ["|", "---"],
        neverASide: ["Term", "Meaning"],
        cards: 4)

    static let plainPipes = SampleNote(
        name: "Two columns with a pipe, no header",
        text: """
        Violin | string instrument played with a bow
        Trumpet | brass instrument with three valves
        Flute | wind instrument held sideways
        Timpani | large drums shaped like a bowl
        Harp | string instrument played with the fingers
        """,
        facts: [
            fact("Violin", "string instrument played with a bow"),
            fact("Trumpet", "brass instrument with three valves"),
            fact("Flute", "wind instrument held sideways"),
            fact("Timpani", "large drums shaped like a bowl"),
            fact("Harp", "string instrument played with the fingers"),
        ],
        neverInCard: ["|"],
        cards: 5, skippedCount: 0)

    /// The plan names two columns only, so what comes out of three is open. It must still be true and whole.
    static let threeColumns = SampleNote(
        name: "Table with three columns",
        text: """
        | Element | Symbol | Found in |
        | --- | --- | --- |
        | Iron | Fe | steel |
        | Oxygen | O | air |
        | Carbon | C | coal |
        | Sodium | Na | salt |
        """,
        neverInCard: ["---"])

    static let tabTable = SampleNote(
        name: "Table with tabs, from a spreadsheet",
        text: """
        Senate\tthe upper house of Congress
        Veto\tthe power to stop a law
        Amendment\ta change to the constitution
        Jury\tcitizens who decide a trial
        Start of the lesson\t8:45
        """,
        facts: [
            fact("Senate", "the upper house of Congress"),
            fact("Veto", "the power to stop a law"),
            fact("Amendment", "a change to the constitution"),
            fact("Jury", "citizens who decide a trial"),
            fact("Start of the lesson", "8:45"),
        ],
        neverInCard: ["\t"],
        neverASide: ["8", "45"],
        cards: 5, skippedCount: 0)

    // MARK: Questions

    static let questionsAndAnswers = SampleNote(
        name: "Q and A",
        text: """
        Q: Who painted the Mona Lisa? A: Leonardo da Vinci
        Q: Which planet has the largest rings? A: Saturn

        Q: Who wrote Romeo and Juliet?
        A: William Shakespeare

        Q: In which year did people first walk on the moon?
        A: 1969
        """,
        facts: [
            asked("Who painted the Mona Lisa?", "Leonardo da Vinci"),
            asked("Which planet has the largest rings?", "Saturn"),
            asked("Who wrote Romeo and Juliet?", "William Shakespeare"),
            asked("In which year did people first walk on the moon?", "1969"),
        ],
        neverInCard: ["Q:", "A:"],
        neverASide: ["Q", "A"],
        cards: 4, skippedCount: 0)

    static let questionLines = SampleNote(
        name: "Questions with the answer on the next line",
        text: """
        Which gas do plants take in?
        Carbon dioxide

        How many bones does an adult have?
        206

        Who discovered penicillin?
        Alexander Fleming

        Where does digestion begin?
        In the mouth
        """,
        facts: [
            asked("Which gas do plants take in?", "Carbon dioxide"),
            asked("How many bones does an adult have?", "206"),
            asked("Who discovered penicillin?", "Alexander Fleming"),
            asked("Where does digestion begin?", "In the mouth"),
        ],
        cards: 4, skippedCount: 0)

    static let unfinished = SampleNote(
        name: "Terms and questions without an answer",
        text: """
        Diffusion: particles spreading out evenly
        Catalyst: something that speeds up a reaction
        Solvent: the liquid that dissolves something
        Osmosis:

        Why does ice float?
        How do bees find their way home?
        """,
        facts: [
            fact("Diffusion", "particles spreading out evenly"),
            fact("Catalyst", "something that speeds up a reaction"),
            fact("Solvent", "the liquid that dissolves something"),
        ],
        help: ["Osmosis", "Why does ice float?", "How do bees find their way home?"],
        cards: 3)

    // MARK: Hard to read

    /// "word:meaning" and "word- meaning" could go either way, so they are not demanded. Mistakes in words stay as typed.
    static let typingMistakes = SampleNote(
        name: "Typing mistakes",
        text: """
        photosinthesis :  how plnats make food
        Resperation:   geting energy form food
        MITOSIS  -  cel division
        ecosystem:all living things in one place
        genes- parts of dna taht carry traits
        bacteria are tiny livng things with one cell
        """,
        facts: [
            fact("photosinthesis", "how plnats make food"),
            fact("Resperation", "geting energy form food"),
            fact("MITOSIS", "cel division"),
            fact("bacteria", "tiny livng things with one cell"),
        ])

    static let datesAndTimes = SampleNote(
        name: "Dates and times",
        text: """
        World War I: 1914 - 1918
        Battle of Hastings: 14 October 1066
        1989 - the Berlin Wall falls
        Moon landing: 20 July 1969 at 20:17
        The bus leaves at 7:45 and comes back at 16:10.
        Read chapter 4 before 10:30.
        """,
        facts: [
            fact("World War I", "1914 - 1918"),
            fact("Battle of Hastings", "14 October 1066"),
            fact("1989", "the Berlin Wall falls"),
            fact("Moon landing", "20 July 1969 at 20:17"),
        ],
        skipped: ["The bus leaves at 7:45 and comes back at 16:10.", "Read chapter 4 before 10:30."],
        neverASide: [
            "World War I: 1914", "1918", "Moon landing: 20 July 1969 at 20", "17", "The bus leaves at 7",
            "Read chapter 4 before 10", "30",
        ],
        cards: 4, skippedCount: 2)

    static let webAddresses = SampleNote(
        name: "Web addresses",
        text: """
        Look at https://www.example.org/cells for the pictures.
        http://example.com/a-b
        Browser: a program that shows web pages
        Server: a computer that sends pages to others
        Router - a box that connects two networks
        Cookie: a small file a site keeps on your computer
        """,
        facts: [
            fact("Browser", "a program that shows web pages"),
            fact("Server", "a computer that sends pages to others"),
            fact("Router", "a box that connects two networks"),
            fact("Cookie", "a small file a site keeps on your computer"),
        ],
        neverInCard: ["//"],
        neverASide: ["http", "https", "Look at https"],
        cards: 4)

    static let formulas = SampleNote(
        name: "Formulas and symbols",
        text: """
        H2O: water
        NaCl: table salt
        Na+ - sodium ion
        CO2: carbon dioxide
        pH 7: neutral
        Speed: distance divided by time (v = d / t)
        Force = mass times acceleration
        """,
        facts: [
            fact("H2O", "water"),
            fact("NaCl", "table salt"),
            fact("Na+", "sodium ion"),
            fact("CO2", "carbon dioxide"),
            fact("pH 7", "neutral"),
            fact("Speed", "distance divided by time (v = d / t)"),
            fact("Force", "mass times acceleration"),
        ])

    /// \r\n is one character in Swift, so splitting at \n does not find it.
    static let windowsLineEnds = SampleNote(
        name: "Line ends from Windows",
        text: "Inflation: prices going up over time\r\nBudget: a plan for money\r\n\r\nTax: money paid to the state\r\n"
            + "Loan: money you must pay back\r\nAsk about the poster.\r\n",
        facts: [
            fact("Inflation", "prices going up over time"),
            fact("Budget", "a plan for money"),
            fact("Tax", "money paid to the state"),
            fact("Loan", "money you must pay back"),
        ],
        skipped: ["Ask about the poster."],
        neverInCard: ["\r", "\n", "\r\n"],
        cards: 4, skippedCount: 1)

    static let historyPage = SampleNote(
        name: "A messy page of history",
        text: """
        # French Revolution!!

        Tue 3 March, room 12

        * Bastille - a prison in Paris stormed in 1789
        * Louis XVI was the king of France until 1792.
        * Guillotine: machine used to cut off heads (!!)
        bread was too expensive -> people got angry
        ask Sam for the notes of last week.

        **Estates General**: meeting of the three classes
        The Reign of Terror was a time of mass executions.
        """,
        facts: [
            fact("Bastille", "a prison in Paris stormed in 1789"),
            fact("Louis XVI", "the king of France until 1792"),
            fact("Estates General", "meeting of the three classes"),
            fact("The Reign of Terror", "a time of mass executions"),
        ],
        skipped: ["ask Sam for the notes of last week."],
        notListed: ["French Revolution!!"],
        neverInCard: ["**", "ask Sam"],
        neverASide: ["French Revolution"])

    // MARK: Other alphabets and languages

    static let russian = SampleNote(
        name: "Russian",
        text: """
        Осмос - движение воды через мембрану
        Митоз — деление клетки на две
        Ядро: часть клетки, где хранится ДНК
        Фермент: белок, который ускоряет реакцию
        Мы читали об этом вчера.
        """,
        facts: [
            fact("Осмос", "движение воды через мембрану"),
            fact("Митоз", "деление клетки на две"),
            fact("Ядро", "часть клетки, где хранится ДНК"),
            fact("Фермент", "белок, который ускоряет реакцию"),
        ],
        skipped: ["Мы читали об этом вчера."],
        cards: 4, skippedCount: 1)

    static let greek = SampleNote(
        name: "Greek",
        text: """
        Κύτταρο: η μικρότερη μονάδα της ζωής
        Πυρήνας: το κέντρο του κυττάρου
        Δημοκρατία - η εξουσία του λαού
        Ήλιος – το άστρο πιο κοντά στη Γη
        """,
        facts: [
            fact("Κύτταρο", "η μικρότερη μονάδα της ζωής"),
            fact("Πυρήνας", "το κέντρο του κυττάρου"),
            fact("Δημοκρατία", "η εξουσία του λαού"),
            fact("Ήλιος", "το άστρο πιο κοντά στη Γη"),
        ],
        cards: 4, skippedCount: 0)

    static let arabic = SampleNote(
        name: "Arabic",
        text: """
        الخلية: أصغر وحدة في الكائن الحي
        القلب: عضو يضخ الدم
        الشمس - أقرب نجم إلى الأرض
        النهر - ماء يجري نحو البحر
        قرأنا الدرس أمس.
        """,
        facts: [
            fact("الخلية", "أصغر وحدة في الكائن الحي"),
            fact("القلب", "عضو يضخ الدم"),
            fact("الشمس", "أقرب نجم إلى الأرض"),
            fact("النهر", "ماء يجري نحو البحر"),
        ],
        skipped: ["قرأنا الدرس أمس."],
        cards: 4, skippedCount: 1)

    static let hindi = SampleNote(
        name: "Hindi",
        text: """
        कोशिका: जीवन की सबसे छोटी इकाई
        हृदय: रक्त पंप करने वाला अंग
        सूर्य - पृथ्वी के सबसे पास का तारा
        """,
        facts: [
            fact("कोशिका", "जीवन की सबसे छोटी इकाई"),
            fact("हृदय", "रक्त पंप करने वाला अंग"),
            fact("सूर्य", "पृथ्वी के सबसे पास का तारा"),
        ],
        cards: 3, skippedCount: 0)

    /// The wide colon of the last line is not in the plan, so it is not demanded.
    static let japanese = SampleNote(
        name: "Japanese",
        text: """
        細胞: 生物の基本単位
        光合成: 光から養分を作ること
        火山 - 溶岩が出る山
        地震 - 地面が揺れること
        昨日は図書館で勉強しました。
        心臓：血液を送る器官
        """,
        facts: [
            fact("細胞", "生物の基本単位"),
            fact("光合成", "光から養分を作ること"),
            fact("火山", "溶岩が出る山"),
            fact("地震", "地面が揺れること"),
        ],
        skipped: ["昨日は図書館で勉強しました。"])

    static let chinese = SampleNote(
        name: "Chinese",
        text: """
        细胞: 生命的基本单位
        心脏: 把血液送到全身的器官
        长城 - 中国古代的城墙
        月亮 - 围绕地球转的天体
        我们昨天去了博物馆。
        """,
        facts: [
            fact("细胞", "生命的基本单位"),
            fact("心脏", "把血液送到全身的器官"),
            fact("长城", "中国古代的城墙"),
            fact("月亮", "围绕地球转的天体"),
        ],
        skipped: ["我们昨天去了博物馆。"],
        cards: 4, skippedCount: 1)

    static let korean = SampleNote(
        name: "Korean",
        text: """
        세포: 생명의 기본 단위
        심장: 피를 보내는 기관
        태양 - 지구에서 가장 가까운 별
        바다 - 짠물로 된 넓은 곳
        """,
        facts: [
            fact("세포", "생명의 기본 단위"),
            fact("심장", "피를 보내는 기관"),
            fact("태양", "지구에서 가장 가까운 별"),
            fact("바다", "짠물로 된 넓은 곳"),
        ],
        cards: 4, skippedCount: 0)

    static let germanWords = SampleNote(
        name: "Word list, German and English",
        text: """
        der Hund - the dog
        die Katze - the cat
        das Mädchen - the girl
        die Straße - the street
        der Käse - the cheese
        schön - beautiful
        """,
        facts: [
            fact("der Hund", "the dog"),
            fact("die Katze", "the cat"),
            fact("das Mädchen", "the girl"),
            fact("die Straße", "the street"),
            fact("der Käse", "the cheese"),
            fact("schön", "beautiful"),
        ],
        cards: 6, skippedCount: 0)

    static let mixedLanguages = SampleNote(
        name: "Several languages and alphabets in one note",
        text: """
        # Vocabulary week 9
        l'eau: water
        спасибо - thank you
        水 - water in Japanese
        El corazón: the heart
        déjà vu means the feeling that you saw this before.
        Umami is the Japanese word for a savoury taste.
        """,
        facts: [
            fact("l'eau", "water"),
            fact("спасибо", "thank you"),
            fact("水", "water in Japanese"),
            fact("El corazón", "the heart"),
            fact("déjà vu", "the feeling that you saw this before"),
            fact("Umami", "the Japanese word for a savoury taste"),
        ],
        alsoTrue: [fact("水", "water"), fact("l'eau", "water in Japanese")],
        notListed: ["Vocabulary week 9"],
        cards: 6, skippedCount: 0)

    /// Whether an emoji stays on the card is open: the checks look past it.
    static let emoji = SampleNote(
        name: "Emoji",
        text: """
        🌱 Seedling: a very young plant
        🐝 Pollen: powder that bees carry between flowers
        Desert: a place with almost no rain 🏜️
        👩‍🔬 Hypothesis - a guess you can test
        ⭐️⭐️⭐️
        good luck everyone 🍀🍀
        """,
        facts: [
            fact("Seedling", "a very young plant"),
            fact("Pollen", "powder that bees carry between flowers"),
            fact("Desert", "a place with almost no rain"),
            fact("Hypothesis", "a guess you can test"),
        ],
        neverInCard: ["good luck", "⭐️⭐️"],
        cards: 4)

    // MARK: The same thing twice

    static let duplicates = SampleNote(
        name: "The same fact twice",
        text: """
        Atom: the smallest part of an element
        Molecule: two or more atoms joined together
        Atom: the smallest part of an element
        - molecule: two or more atoms joined together.
        Isotope: an atom with a different number of neutrons
        ISOTOPE:  an atom with a different number of neutrons
        """,
        facts: [
            fact("Atom", "the smallest part of an element"),
            fact("Molecule", "two or more atoms joined together"),
            fact("Isotope", "an atom with a different number of neutrons"),
        ],
        cards: 3)

    static let sameMeaning = SampleNote(
        name: "Two terms with the same meaning",
        text: """
        Stomach ache: pain in the belly
        Bellyache: pain in the belly
        Fever: a body that is too warm
        Migraine: a very strong headache
        Allergy: the body fighting something harmless
        """,
        facts: [
            fact("Stomach ache", "pain in the belly"),
            fact("Bellyache", "pain in the belly"),
            fact("Fever", "a body that is too warm"),
            fact("Migraine", "a very strong headache"),
            fact("Allergy", "the body fighting something harmless"),
        ],
        cards: 5, skippedCount: 0)

    static let nearlySameMeaning = SampleNote(
        name: "Two terms with nearly the same meaning",
        text: """
        Car: a road vehicle with four wheels and an engine
        Automobile: a road vehicle with an engine and four wheels
        Sailboat: a boat pushed by the wind
        Subway: a train under the city
        Helicopter: an aircraft with spinning blades on top
        """,
        facts: [
            fact("Car", "a road vehicle with four wheels and an engine"),
            fact("Automobile", "a road vehicle with an engine and four wheels"),
            fact("Sailboat", "a boat pushed by the wind"),
            fact("Subway", "a train under the city"),
            fact("Helicopter", "an aircraft with spinning blades on top"),
        ],
        alsoTrue: [
            fact("Car", "a road vehicle with an engine and four wheels"),
            fact("Automobile", "a road vehicle with four wheels and an engine"),
        ],
        cards: 5, skippedCount: 0)

    static let twoMeanings = SampleNote(
        name: "One term with two meanings",
        text: """
        Cell: the smallest unit of life
        Cell: a small room in a prison
        Bark: the outside of a tree
        Bark: the sound a dog makes
        Crane: a tall machine that lifts things
        """,
        facts: [
            fact("Cell", "the smallest unit of life"),
            fact("Cell", "a small room in a prison"),
            fact("Bark", "the outside of a tree"),
            fact("Bark", "the sound a dog makes"),
            fact("Crane", "a tall machine that lifts things"),
        ],
        cards: 5, skippedCount: 0)

    /// Asked for a mammal, only one of the answers may be a mammal.
    static let sharedMeanings = SampleNote(
        name: "Many terms that share a few meanings",
        text: """
        Whale - mammal
        Bat - mammal
        Dog - mammal
        Eagle - bird
        Penguin - bird
        Salmon - fish
        Frog - amphibian
        """,
        facts: [
            fact("Whale", "mammal"), fact("Bat", "mammal"), fact("Dog", "mammal"), fact("Eagle", "bird"),
            fact("Penguin", "bird"), fact("Salmon", "fish"), fact("Frog", "amphibian"),
        ],
        cards: 7, skippedCount: 0)

    // MARK: What went wrong before (work/reports/28-review.md and 28-check.md)

    static let multiplying = SampleNote(
        name: "Signs in formulas",
        text: "Factorial of 4: 4*3*2*1\nArea of a box: l*w*h\nFactorial of five: 5!\nMethane is CH4\nCH3: methyl group\nx - 5 = 0\n0! = 1\nNo. 5 is the atomic number of boron.",
        facts: [fact("Factorial of 4", "4*3*2*1"), fact("Area of a box", "l*w*h"), fact("Factorial of five", "5!"), fact("Methane", "CH4"),
                fact("CH3", "methyl group"), fact("x - 5", "0"), fact("0!", "1"), fact("No. 5", "the atomic number of boron")],
        neverInCard: ["432"], neverASide: ["5 = 0"], cards: 8, skippedCount: 0)

    static let genotypes = SampleNote(
        name: "Genotypes and units",
        text: "bb: blue eyes\nUnit of speed: m/s\nUnit of mass: kg\nBoiling point of water: 100 °C\nSteam point: 100°C",
        facts: [fact("bb", "blue eyes"), fact("Unit of speed", "m/s"), fact("Unit of mass", "kg"), fact("Boiling point of water", "100 °C"), fact("Steam point", "100°C")],
        alsoTrue: [fact("Boiling point of water", "100°C"), fact("Steam point", "100 °C")],
        neverInCard: ["Bb", "Kg", "M/s"], cards: 5, skippedCount: 0)

    static let wordTypes = SampleNote(
        name: "Three columns with names",
        text: "Word | Type | Meaning\nubiquitous | adj | found everywhere\nramble | verb | walk without a goal\nbrisk | adj | quick and lively",
        facts: [fact("ubiquitous", "found everywhere"), fact("ramble", "walk without a goal"), fact("brisk", "quick and lively")],
        neverASide: ["adj", "verb", "Type"], cards: 3, skippedCount: 0)

    static let pdfGaps = SampleNote(
        name: "Wide gaps from a PDF",
        text: "Osmosis is the movement   of water\nParis is the capital of France.   Rome is the capital of Italy.",
        facts: [fact("Osmosis", "the movement of water"), fact("Paris", "the capital of France"), fact("Rome", "the capital of Italy")],
        neverASide: ["of water"], cards: 3, skippedCount: 0)

    static let looseLines = SampleNote(
        name: "Facts between blank lines",
        text: "Water boils at 100 °C\n\nWW2 ended in 1945\n\nThe heart has four chambers",
        skipped: ["Water boils at 100 °C", "WW2 ended in 1945", "The heart has four chambers"], cards: 0, skippedCount: 3)

    static let kinds = SampleNote(
        name: "A kind of thing",
        text: "Sodium is a metal that reacts with water.\nPotassium is a soft silvery metal.\nLithium is a very light metal.\nCaesium is a golden metal.",
        facts: [fact("Sodium", "a metal that reacts with water"), fact("Potassium", "a soft silvery metal"), fact("Lithium", "a very light metal"),
                fact("Caesium", "a golden metal")],
        alsoTrue: [fact("Potassium", "a metal that reacts with water"), fact("Lithium", "a metal that reacts with water")], cards: 4, skippedCount: 0)

    static let notAlive = SampleNote(
        name: "Negatives in a label",
        text: "Viruses: not alive\nRocks: hard mineral things\nCrystals: solids with a pattern",
        facts: [fact("Viruses", "not alive"), fact("Rocks", "hard mineral things"), fact("Crystals", "solids with a pattern")],
        alsoTrue: [fact("Rocks", "not alive"), fact("Crystals", "not alive")], cards: 3, skippedCount: 0)

    static let vocabulary = SampleNote(
        name: "Word list with equals signs",
        text: "der Hund = the dog\ncasa=house\n- mesa = table\nyou: tú\nlibro -> book",
        facts: [fact("der Hund", "the dog"), fact("casa", "house"), fact("mesa", "table"), fact("you", "tú")],
        skipped: ["libro -> book"], cards: 4, skippedCount: 1)

    // MARK: Few facts or none

    static let threeFacts = SampleNote(
        name: "Three facts",
        text: "Noun: a word for a thing\nVerb: a word for an action\nAdverb: a word that says how something happens",
        facts: [
            fact("Noun", "a word for a thing"),
            fact("Verb", "a word for an action"),
            fact("Adverb", "a word that says how something happens"),
        ],
        cards: 3, skippedCount: 0)

    static let twoFacts = SampleNote(
        name: "Two facts",
        text: "Solo - music for one player\n\nDuet - music for two players\n",
        facts: [fact("Solo", "music for one player"), fact("Duet", "music for two players")],
        cards: 2, skippedCount: 0)

    static let oneFact = SampleNote(
        name: "One fact",
        text: "Zenith: the point in the sky right above you",
        facts: [fact("Zenith", "the point in the sky right above you")],
        cards: 1, skippedCount: 0)

    static let empty = SampleNote(name: "Empty", text: "", cards: 0, skippedCount: 0)

    static let onlySpaces = SampleNote(name: "Only spaces and lines", text: "  \n\t\n\r\n   \n", cards: 0, skippedCount: 0)

    static let nothingUsable = SampleNote(
        name: "Nothing usable",
        text: """
        Hey, did not get much done today.
        Remember to bring lunch tomorrow.
        We talked about the trip and then went home early.
        """,
        skipped: [
            "Hey, did not get much done today.", "Remember to bring lunch tomorrow.",
            "We talked about the trip and then went home early.",
        ],
        cards: 0, skippedCount: 3)

    static let onlyMarks = SampleNote(name: "Only marks", text: "---\n***\n- \n•\n:\n -  - \n|---|---|\n| | |\n...", cards: 0)

    // MARK: Ten thousand words

    private static let madeUp: [NoteFact] = {
        let first = ["ba", "do", "fe", "gi", "ku", "la", "mo", "ne", "pi", "ru", "sa", "to", "vi"]
        let middle = ["ko", "li", "mu", "na", "pe", "ri", "so", "ta", "ve", "zu"]
        let last = ["bor", "dan", "fil", "gem", "kus", "lon", "mir", "nex", "pol", "tas"]
        let kinds = ["quiet", "heavy", "golden", "broken", "ancient", "tiny", "frozen", "hollow", "striped", "sticky"]
        let things = ["machine", "animal", "temple", "poem", "engine", "flower", "bridge", "planet", "law", "stone"]
        let actions = ["moves", "covers", "feeds", "protects", "divides", "heats", "copies", "paints", "guards", "measures"]
        let objects = ["river", "city", "forest", "king", "moon", "desert", "army", "village", "ocean", "school"]
        return (0..<1300).map { n in
            fact((first[n / 100] + middle[n / 10 % 10] + last[n % 10]).capitalized,
                 "a \(kinds[n % 10]) \(things[n / 10 % 10]) that \(actions[n / 100 % 10]) the \(objects[(n + n / 1000) % 10])")
        }
    }()

    static let longList = SampleNote(
        name: "10,000 words, a list",
        text: madeUp.enumerated().map { n, one in
            (n % 100 == 50 ? "Do not forget the homework of week \(n / 100 + 1).\n" : "") + "\(one.term): \(one.meaning)"
        }.joined(separator: "\n"),
        facts: madeUp,
        skipped: (1...13).map { "Do not forget the homework of week \($0)." },
        cards: 1300, skippedCount: 13)

    static let longParagraph = SampleNote(
        name: "10,000 words, one paragraph",
        text: madeUp.map { "\($0.term) is \($0.meaning)." }.joined(separator: " "),
        facts: madeUp,
        cards: 1300, skippedCount: 0)
}
