import Foundation
import Testing
@testable import Logic

/// Random numbers that are the same every time for one seed.
private struct Seeded: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state ^ (state >> 32)
    }
}

/// Every point and question mark ends a sentence. Texts are as far apart as the words they do not share, unless the test says otherwise.
private struct FakeLanguage: NoteLanguage {
    var same: Set<Set<String>> = []
    func sentences(in line: String) -> [String] {
        line.replacingOccurrences(of: ". ", with: ".\n").replacingOccurrences(of: "? ", with: "?\n").components(separatedBy: "\n")
    }
    func distance(_ a: String, _ b: String) -> Double {
        if same.contains([a, b]) { return 0 }
        let a = Set(a.lowercased().split(separator: " ")), b = Set(b.lowercased().split(separator: " "))
        return 2 - 2 * Double(a.intersection(b).count) / Double(max(1, a.union(b).count))
    }
}

struct QuestionMakerTests {
    private let seeds = UInt64(1)...40
    private let cell = """
        Nucleus: holds the genetic material
        Ribosome: makes protein for the cell
        Vacuole: stores water and waste
        Chloroplast: turns light into sugar
        Lysosome: breaks down old parts
        Cytoplasm: fluid that fills the inside
        Cell wall: stiff layer around a plant cell
        Flagellum: tail that helps it swim
        """

    private func make(_ notes: String, seed: UInt64 = 1, same: Set<Set<String>> = []) async throws -> MadeCards {
        try await RulesCardMaker(language: FakeLanguage(same: same), random: Seeded(state: seed)).cards(from: notes)
    }
    private func cards(_ notes: String, seed: UInt64 = 1, same: Set<Set<String>> = []) async throws -> [Card] {
        try await make(notes, seed: seed, same: same).cards.map(\.card)
    }

    // MARK: Which types

    @Test func theTypesTakeTurns() async throws {
        let kinds = try await cards(cell).map(\.kind)
        #expect(kinds.count == 8)
        for kind in [CardKind.multipleChoice, .trueFalse, .thisOrThat, .flashcard] { #expect(kinds.filter { $0 == kind }.count == 2) }
    }

    @Test func fewerThanFourFactsGiveNoMultipleChoice() async throws {
        let three = cell.split(separator: "\n").prefix(3).joined(separator: "\n")
        let kinds = try await cards(three).map(\.kind)
        #expect(kinds.count == 3)
        #expect(!kinds.contains(.multipleChoice))
        #expect(Set(kinds).count == 3)
    }

    @Test func oneFactIsAFlashcard() async throws {
        let card = try #require(try await cards("osmosis - the movement of water\nOsmosis:").first)
        #expect(card.kind == .flashcard)
        #expect(card.prompt == "Osmosis")
        #expect(card.answer == "The movement of water")
        #expect(card.wrong.isEmpty)
    }

    @Test func aTypeWithoutGoodWrongAnswersFallsBack() async throws {
        // Every meaning is the same, so nothing can be a wrong answer.
        let made = try await cards("Aa: a gas\nBb: a gas\nCc: a gas\nDd: a gas")
        #expect(made.count == 4)
        #expect(made.allSatisfy { $0.kind == .flashcard })
    }

    // MARK: What a card says

    @Test func everyCardIsFairAndComesFromTheNotes() async throws {
        let facts = Dictionary(uniqueKeysWithValues: cell.split(separator: "\n").map { line in
            let sides = line.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            return (sides[0], sides[1])
        })
        for seed in seeds {
            for card in try await cards(cell, seed: seed) {
                switch card.kind {
                case .flashcard: #expect(facts[card.prompt.lowercased()] == card.answer.lowercased())
                case .multipleChoice, .thisOrThat:
                    #expect(facts[card.answer.lowercased()] == card.prompt.lowercased())
                    #expect(card.wrong.count == (card.kind == .multipleChoice ? 3 : 1))
                    #expect(card.wrong.allSatisfy { facts[$0.lowercased()] != nil })
                    #expect(Set((card.wrong + [card.answer]).map { $0.lowercased() }).count == card.wrong.count + 1)
                case .trueFalse:
                    let isTrue = facts.contains { "\($0.key): \($0.value)." == card.prompt.lowercased() }
                    #expect(card.answer == (isTrue ? "true" : "false"))
                }
            }
        }
    }

    @Test func aboutHalfOfTheStatementsAreFalse() async throws {
        let notes = (1...80).map { "Term\($0): meaning number \($0) of the list" }.joined(separator: "\n")
        for seed in seeds.prefix(5) {
            let statements = try await cards(notes, seed: seed).filter { $0.kind == .trueFalse }
            #expect(statements.count == 20)
            #expect((9...11).contains(statements.filter { $0.answer == "false" }.count))
        }
    }

    @Test func statementsUseTheWordsOfTheNotes() async throws {
        let notes = "Mitochondria are the powerhouse of the cell\nThe study of life is called biology\nQ: Who wrote Hamlet?\nA: Shakespeare\nQ: Who wrote Emma?\nA: Austen"
        var statements = Set<String>()
        for seed in seeds { statements.formUnion(try await cards(notes, seed: seed).filter { $0.kind == .trueFalse }.map(\.prompt)) }
        // The second card is the statement. Its false side puts the other meaning into its own words.
        #expect(statements == ["The study of life is called biology.", "The powerhouse of the cell is called biology."])
    }

    @Test func smallLettersInANameStay() async throws {
        #expect(try await cards("mRNA: carries the code").first?.prompt == "mRNA")
        #expect(try await cards("pH: how acidic something is").first?.prompt == "pH")
    }

    // MARK: Wrong answers

    @Test func aWrongAnswerIsNeverAlsoRight() async throws {
        let notes = "Redox: moves electrons between atoms\nOxidation: loses some electrons now\nBurning: loses some electrons now\nIce: water in its solid form\nSteam: water as a hot gas\nSnow: frozen flakes from clouds"
        for seed in seeds {
            for card in try await cards(notes, seed: seed, same: [["loses some electrons now", "water in its solid form"]]) {
                let sides = [card.prompt, card.answer].joined(separator: " ")
                if sides.contains("Oxidation") { #expect(!card.wrong.contains("Burning") && !card.wrong.contains("Ice")) }
                if card.prompt.hasPrefix("Oxidation:") { #expect(card.answer == (card.prompt.contains("loses") ? "true" : "false")) }
            }
        }
    }

    @Test func aMeaningInsideAnotherIsNotUsedAgainstIt() async throws {
        // "A gas" also fits nitrogen, so nitrogen is no wrong answer for it.
        for seed in seeds {
            for card in try await cards("Oxygen: a gas\nNitrogen: a gas in the air", seed: seed) {
                #expect(card.kind == .flashcard)
            }
        }
    }

    @Test func twoMeaningsOfOneTermAreNotUsedAgainstEachOther() async throws {
        for seed in seeds {
            for card in try await cards("Bank: side of a river\nBank: place for your money", seed: seed) {
                #expect(card.kind != .thisOrThat)
                #expect(card.answer != "false")
            }
        }
    }

    @Test func theAnswerIsNotInTheQuestion() async throws {
        let notes = cell.replacingOccurrences(of: "holds the genetic", with: "the nucleus holds the genetic")
        #expect(try await cards(notes).first { ($0.prompt + $0.answer).contains("nucleus holds") }?.kind == .trueFalse)
    }

    @Test func aMeaningThatFitsManyThingsIsNoQuestion() async throws {
        let notes = "Water is important\nEnzymes are proteins\nThe sky is blue\nParis is the capital of France\nRome is the capital of Italy"
        for seed in seeds {
            for card in try await cards(notes, seed: seed) where card.kind == .multipleChoice || card.kind == .thisOrThat {
                #expect(card.prompt.hasPrefix("The capital"))
            }
        }
    }

    @Test func datesStandAgainstDates() async throws {
        let notes = "1914: the war begins\nTrench: ditch where soldiers hide\n1918: peace is signed again\nTank: armed car on tracks\n1916: battle of the Somme\nGas mask: keeps poison out"
        for card in try await cards(notes) {
            #expect(card.wrong.allSatisfy { (Int($0) != nil) == (Int(card.answer) != nil) })
        }
    }

    @Test func questionsGetAnswersOfOtherQuestions() async throws {
        let notes = "Who wrote Hamlet? | Shakespeare\nWho wrote Emma? | Austen\nWho wrote Dracula? | Stoker\nWho wrote Ulysses? | Joyce\n" + cell
        for card in try await cards(notes) where card.prompt.hasSuffix("?") {
            #expect(Set(card.wrong).isSubset(of: ["Shakespeare", "Austen", "Stoker", "Joyce"]))
        }
    }

    @Test func aQuestionIsNeverTrueOrFalse() async throws {
        let notes = "Who wrote Hamlet? | Shakespeare\nWho wrote Emma? | Austen\nWho wrote Dracula? | Stoker\nWho wrote Ulysses? | Joyce"
        for seed in seeds { #expect(try await cards(notes, seed: seed).map(\.kind) == [.multipleChoice, .flashcard, .thisOrThat, .flashcard]) }
    }

    @Test func onlyAnswersToTheSameQuestionWord() async throws {
        let notes = """
            Who discovered penicillin? | Fleming
            What is the capital of Peru? | Lima
            Where does digestion begin? | In the mouth
            Which planet is the largest? | Jupiter
            Who's the author of Emma? | Austen
            How many bones do adults have? | 206
            When did the war end? | 1918
            In what city is the Louvre? | Paris
            """
        let same: [Set<String>] = [["Fleming", "Austen"], ["Lima", "Jupiter", "Paris"]]
        for turn in [CardKind.multipleChoice, .thisOrThat] {
            var settings = QuestionMakerSettings()
            settings.turns = [turn]
            let made = try await RulesCardMaker(language: FakeLanguage(), settings: settings, random: Seeded(state: 1)).cards(from: notes).cards.map(\.card)
            #expect(made.count == 8)
            for card in made {
                let group = same.first { $0.contains(card.answer) }
                #expect(card.kind == (group == nil ? .flashcard : .thisOrThat), "\(card.prompt)")
                #expect(Set(card.wrong).isSubset(of: group ?? []), "\(card.prompt)")
            }
        }
    }

    @Test(arguments: [("Who wrote it?", "who"), ("Whose idea was it?", "who"), ("Which one?", "what"), ("What’s that?", "what"), ("In what year?", "what"),
                      ("How many are there?", "how many"), ("How long is it?", "how long"), ("How does it work?", "how"), ("Is it wet?", nil), ("¿Qué?", nil)])
    func theQuestionWord(_ question: String, _ word: String?) {
        #expect(NoteWords.questionWord(in: question) == word)
    }

    // MARK: Needs your help, skipped lines

    /// -1 and 1 are two answers. "−1" and "-1", and "+1" and "1", are one.
    @Test func signsMakeAnotherNumber() {
        func wrong(_ terms: [String]) -> [String] {
            let facts = zip(terms, ["charge of the small electron", "electric load inside protons", "value for ordinary neutrons"])
                .map { Fact(term: $0, link: .label, meaning: $1, line: "") }
            return WrongAnswers(facts: facts, language: PlainNoteLanguage(), settings: QuestionMakerSettings()).terms(for: 0).map(\.term)
        }
        #expect(wrong(["-1", "1", "−1"]) == ["1"])
        #expect(wrong(["+1", "1", "- 1"]) == ["- 1"])
        #expect(wrong(["-5 °C", "5 °C", "– 5 °C"]) == ["5 °C"])
        #expect(wrong(["< 7", "> 7", "<7"]) == ["> 7"])
        #expect(wrong(["Na+", "Na", "Na+"]) == ["Na"])
    }

    /// One value in two writings is never a wrong answer, and two negatives are never against each other.
    @Test(arguments: [("100 °C", "100°C"), ("two lungs", "2 lungs"), ("1914-1918", "1914 – 1918"), ("3.14", "3,14"), ("1,000 m", "1000 m"), ("1.000 m", "1000 m"),
                      ("1,000 m", "1 m"), ("-5", "-5.0"), ("100 °C", "100 degrees Celsius"), ("50 °F", "50 degrees Fahrenheit"), ("1+", "+1"), ("1+", "1"), ("2-", "-2"), (".5", "0.5"), ("not alive", "never seen"), ("Never", "Absolutely not"), ("No", "Never"), ("have no brain", "lack a brain")])
    func theSameValueIsNoWrongAnswer(_ one: String, _ other: String) {
        let facts = [Fact(term: "Alpha", link: .label, meaning: one, line: ""), Fact(term: "Gamma", link: .label, meaning: other, line: "")]
        let wrong = WrongAnswers(facts: facts, language: PlainNoteLanguage(), settings: QuestionMakerSettings())
        #expect(wrong.meaning(for: 0) == nil && wrong.meaning(for: 1) == nil && wrong.terms(for: 0).isEmpty && wrong.terms(for: 1).isEmpty)
        let asked = [one, other].map { Fact(term: $0, link: .question, meaning: "What is it?", line: "") }
        #expect(WrongAnswers(facts: asked, language: PlainNoteLanguage(), settings: QuestionMakerSettings()).terms(for: 0).isEmpty)
    }

    /// "Potassium is a metal that reacts with water" is true too.
    @Test(arguments: ["Sodium is a metal that reacts with water\nPotassium is a soft silvery metal", "Oxygen: a gas\nIron: a metal"])
    func aKindIsOnlyOnAFlashcard(_ notes: String) async throws {
        for seed in seeds { #expect(try await cards(notes, seed: seed).allSatisfy { $0.kind == .flashcard }) }
    }

    @Test func aNegativeIsNeverSaidOfAnotherTerm() async throws {
        for seed in seeds {
            for card in try await cards("Rocks: hard mineral things\nViruses: generally not alive at all", seed: seed) { #expect(!card.prompt.hasPrefix("Rocks: generally")) }
        }
    }

    /// "Lipids are contains the DNA" gives itself away.
    @Test func aFalseStatementReadsAsASentence() {
        let lipids = Fact(term: "Lipids", link: .verb("are"), meaning: "stores of much energy", line: "")
        let nucleus = Fact(term: "Nucleus", link: .label, meaning: "contains the DNA", line: "")
        let enzymes = Fact(term: "Enzymes", link: .verb("are"), meaning: "biological catalysts of reactions", line: "")
        func wrong(_ facts: [Fact]) -> String? {
            WrongAnswers(facts: facts, language: PlainNoteLanguage(), settings: QuestionMakerSettings()).meaning(for: 0)?.term
        }
        #expect(wrong([lipids, nucleus]) == nil)
        #expect(wrong([nucleus, lipids]) == nil)
        #expect(wrong([lipids, nucleus, enzymes]) == "Enzymes")
    }

    @Test func symbolsKeepTheirLetters() async throws {
        for (note, prompt, answer) in [("bb: blue eyes", "bb", "Blue eyes"), ("green: go", "Green", "go"), ("F = ma", "F", "ma"), ("force: ma", "Force", "ma"), ("x: ab", "x", "ab"), ("ounce: oz", "Ounce", "oz"), ("speed: m/s", "Speed", "m/s"), ("mass: kg", "Mass", "kg"), ("force: m * a", "Force", "m * a"),
                                       ("osmosis: water moving", "Osmosis", "Water moving"), ("well-known man: a star", "Well-known man", "A star")] {
            let card = try await cards(note).first
            #expect(card?.prompt == prompt && card?.answer == answer)
        }
        #expect(Fact(term: "bb", link: .label, meaning: "blue", line: "").statement(with: "blue") == "bb: blue.")
        #expect(try await cards("TT: tall\nTt: tall").count == 2)
    }

    /// Bb is another gene than bb, and Mg is magnesium.
    @Test(arguments: ["bb x Bb", "kg (kilogram)", "m (metre)", "in (inch)", "mg of drug per kg", "cm, mm", "x and y", "ab over 2", "kg m/s", "m s-1", "lw and wh"])
    func aSymbolInFrontOfWordsKeepsItsLetters(text: String) async throws {
        #expect(text.withCapital == text)
        #expect(try await cards("Some name here: \(text)").first?.answer == text)
    }

    /// Short English words are no symbols. Alone they are as before: "in" can be inch.
    @Test(arguments: [("a cell without a nucleus", "A cell without a nucleus"), ("an atom", "An atom"), ("in the cell", "In the cell"), ("to split", "To split"),
                      ("i think so", "I think so"), ("no, because it is cold", "No, because it is cold"), ("go up", "Go up"), ("osmosis", "Osmosis"),
                      ("in", "in"), ("a", "a"), ("kg", "kg"), ("la casa", "la casa")])
    func shortWordsGetTheirCapital(text: String, expected: String) {
        #expect(text.withCapital == expected)
    }

    /// "i" and "a" are words, but not in a formula of single letters. "a T cell" and "a C" have an article (D-35).
    @Test(arguments: [("i x R", "i x R"), ("a x b", "a x b"), ("i r", "i r"), ("i R", "i R"), ("a x b matrix", "a x b matrix"), ("i x R = 5", "i x R = 5"),
                      ("a x chromosome", "A x chromosome"), ("a T cell", "A T cell"), ("a C", "A C"), ("a B b plant", "A B b plant"),
                      ("i am here", "I am here"), ("a 5 m rope", "A 5 m rope"), ("a cell", "A cell")])
    func aFormulaOfSingleLettersKeepsThem(text: String, expected: String) async throws {
        #expect(text.withCapital == expected)
        #expect(try await cards("Some name here: \(text)").first?.answer == expected)
    }

    /// Short words that are no units. A title only in front of a name: "dr" and "st" are also symbols (D-35).
    @Test(arguments: [("ox bow lake", "Ox bow lake"), ("op art", "Op art"), ("im Kern der Zelle", "Im Kern der Zelle"),
                      ("dr Smith", "Dr Smith"), ("mt Everest", "Mt Everest"), ("st Paul's", "St Paul's"), ("mr Darcy", "Mr Darcy"),
                      ("dr over dt", "dr over dt"), ("mt DNA", "mt DNA"), ("st (stone)", "st (stone)"), ("ms Rosa", "Ms Rosa"), ("ms per beat", "ms per beat"),
                      ("kg Water", "kg Water"), ("ox", "ox")])
    func shortWordsAndTitlesGetTheirCapital(text: String, expected: String) {
        #expect(text.withCapital == expected)
    }

    @Test func signsStayInEveryCard() async throws {
        let notes = "Absolute zero is - 273 °C\nCharge of an electron: -1\nFreezer at home: −18 °C\nOxide ion: 2-\nCharge of a proton: +1\nCl- is the chloride ion"
        let values = ["- 273 °C", "-1", "−18 °C", "2-", "+1", "Cl-"]
        for seed in seeds {
            for card in try await cards(notes, seed: seed) {
                switch card.kind {
                case .trueFalse:
                    #expect(values.contains { card.prompt.hasSuffix(" \($0).") } || card.prompt.hasPrefix("Cl- is ") || card.prompt.hasSuffix("the chloride ion."))
                case .flashcard: #expect(values.contains(card.answer) || values.contains(card.prompt))
                default: #expect(values.contains(card.prompt) || values.contains(card.answer))
                }
            }
        }
    }

    @Test func cardsThatNeedHelpComeFirstAndAreNeverFull() async throws {
        let made = try await make(cell + "\n- What is **osmosis**?\nSome loose words here that say nothing at all")
        let first = try #require(made.cards.first)
        #expect(first.card.kind == .flashcard)
        #expect(first.card.prompt == "What is osmosis?")
        #expect(first.card.answer.isEmpty)
        #expect(first.originalWords == "- What is **osmosis**?")
        #expect(made.cards.dropFirst().allSatisfy { $0.originalWords == nil })
        #expect(made.cards.allSatisfy { $0.id == $0.card.id })
        #expect(Set(made.cards.map(\.id)).count == 9)
        #expect(made.skipped == ["Some loose words here that say nothing at all"])
    }

    // MARK: Around it

    @Test func theSameSeedGivesTheSameCards() async throws {
        #expect(try await cards(cell, seed: 7).map(\.prompt) == cards(cell, seed: 7).map(\.prompt))
    }

    @Test func nothingUsable() async throws {
        let made = try await make("asdf qwer\nlorem ipsum")
        #expect(made.cards.isEmpty)
        #expect(made.skipped == ["asdf qwer", "lorem ipsum"])
    }

    @Test func cancellingStopsIt() async {
        let task = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try await cards(cell).count
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    /// A list, one long paragraph of sentences, one line without any end mark, and questions with answers.
    @Test(arguments: [("Term#: meaning number # of the list here", "\n", 1250), ("The part# is meaning number # of the list.", " ", 1100),
                      ("loose words here", " ", 3300), ("the word is a thing: and - so on", " ", 1250), ("is", " ", 10_000), ("x:", " ", 10_000),
                      ("Romeo: he says line # to you all\nJuliet: she says line # to you all", "\n", 700), ("What is number # of the list? It is answer#.", "\n", 1000)])
    func tenThousandWordsAreFast(_ pattern: String, _ separator: String, _ times: Int) async throws {
        let notes = (1...times).map { pattern.replacingOccurrences(of: "#", with: "\($0)") }.joined(separator: separator)
        let best = try await ThreadTime.best(under: .seconds(2)) { _ in _ = try await cards(notes) }
        #expect(best < .seconds(2))
    }
}
