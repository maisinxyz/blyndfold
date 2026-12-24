import Foundation
import Testing
@testable import Logic

/// One card side, what was said, and what a person who knows the subject would call it.
struct SpokenPair: CustomTestStringConvertible {
    let side: String, said: String, isTerm: Bool, isRight: Bool
    var testDescription: String { "\(side) / \(said.prefix(80))" }

    static func term(_ side: String, _ said: String, _ isRight: Bool) -> SpokenPair { .init(side: side, said: said, isTerm: true, isRight: isRight) }
    static func meaning(_ side: String, _ said: String, _ isRight: Bool) -> SpokenPair { .init(side: side, said: said, isTerm: false, isRight: isRight) }
}

struct SpeechMatcherTests {
    typealias Cards = TestFlashcards
    private let matcher = SpeechMatcher(knowledge: FakeWords())

    // MARK: The person and the rule agree

    static let terms: [SpokenPair] = [
        .term(Cards.osmosis.prompt, "osmosis", true),
        .term(Cards.osmosis.prompt, "Osmosis.", true),
        .term(Cards.osmosis.prompt, "Um, I think it's osmosis", true),
        .term(Cards.osmosis.prompt, "ozmosis", true),
        .term(Cards.osmosis.prompt, "I think it’s ozmosis", true),
        .term(Cards.osmosis.prompt, "the one called osmosis", true),
        .term(Cards.osmosis.prompt, "photosynthesis", false),
        .term(Cards.osmosis.prompt, "I don't know", false),
        .term(Cards.osmosis.prompt, "it's not osmosis", false),
        .term(Cards.mitochondria.prompt, "mitochondrion", true),
        .term(Cards.mitochondria.prompt, "the mitochondria", true),
        .term(Cards.mitochondria.prompt, "my toe", false),
        .term(Cards.photosynthesis.prompt, "photo synthesis", true),
        .term(Cards.photosynthesis.prompt, "Photo-synthesis", true),
        .term(Cards.photosynthesis.prompt, "synthesis", false),
        .term(Cards.dna.prompt, "dna", true),
        .term(Cards.dna.prompt, "D N A", true),
        .term(Cards.dna.prompt, "a cell", false),
        .term(Cards.ion.prompt, "ions", true),
        .term(Cards.ion.prompt, "in the cell", false),
        .term(Cards.water.prompt, "H2O", true),
        .term(Cards.water.prompt, "h two o", true),
        .term(Cards.water.prompt, "H 2 O", true),
        .term(Cards.water.prompt, "H3O", false),
        .term("H₂O", "H2O", true),
        .term("CO2", "CO3", false),
        .term("Vitamin B12", "vitamin B 12", true),
        .term("Vitamin B12", "vitamin B6", false),
        .term(Cards.secondLaw.prompt, "Newton’s 2nd law", true),
        .term(Cards.secondLaw.prompt, "newtons second law", true),
        .term(Cards.secondLaw.prompt, "Newton's third law", false),
        .term(Cards.worldWar.prompt, "World War 2", true),
        .term(Cards.worldWar.prompt, "the second world war", true),
        .term(Cards.worldWar.prompt, "World War I", false),
        .term(Cards.worldWar.prompt, "World War one", false),
        .term("world war ii", "World War II", true),
        .term("World War I", "World War 1", true),
        .term("World War I", "the First World War", true),
        .term("World War I", "the second world war", false),
        .term("Louis XIV", "Louis the fourteenth", true),
        .term(Cards.brasilia.prompt, "Brasilia", true),
        .term(Cards.brasilia.prompt, "Brazil", false),
        .term("The Battle of the Bulge", "battle of the bulge", true),
        .term("X-ray", "X ray", true),
        .term("IT", "it", true),
    ]

    static let numbers: [SpokenPair] = [
        .meaning(Cards.chromosomes.answer, "46", true),
        .meaning(Cards.chromosomes.answer, "forty six", true),
        .meaning(Cards.chromosomes.answer, "Forty-six.", true),
        .meaning(Cards.chromosomes.answer, "um, 46 chromosomes", true),
        .meaning(Cards.chromosomes.answer, "47", false),
        .meaning(Cards.chromosomes.answer, "46 or 48", false),
        .meaning(Cards.boiling.answer, "100°C", true),
        .meaning(Cards.boiling.answer, "one hundred degrees", true),
        .meaning(Cards.boiling.answer, "a hundred degrees Celsius", true),
        .meaning(Cards.boiling.answer, "200 degrees Celsius", false),
        .meaning(Cards.boiling.answer, "minus 100 degrees Celsius", false),
        .meaning(Cards.worldWar.answer, "the war from nineteen thirty nine to nineteen forty five", true),
        .meaning(Cards.worldWar.answer, "a war from 1939 to 1945", true),
        .meaning(Cards.worldWar.answer, "the war from 1914 to 1918", false),
        .meaning(Cards.worldWar.answer, "the war that started in 1939", false),
        .meaning("1905", "nineteen oh five", true),
        .meaning("About 1,000 years", "a thousand years", true),
        .meaning("300 000 meters", "three hundred thousand meters", true),
        .meaning("3.5", "three point five", true),
        .meaning("3.5", "35", false),
        .meaning("2.3 million people", "2,300,000 people", true),
        .meaning("50 percent", "50%", true),
        .meaning("-273 degrees", "minus two hundred and seventy three degrees", true),
        .meaning("-273 degrees", "273 degrees", false),
        .meaning("10kg", "10 kg", true),
        .meaning("One of the states of matter", "a state of matter", true),
        .meaning("The first president", "the 1st president", true),
        .meaning("A triangle has three sides", "a triangle has 3 sides", true),
    ]

    static let meanings: [SpokenPair] = [
        .meaning(Cards.osmosis.answer, "water going through a membrane", true),
        .meaning(Cards.osmosis.answer, "it's like when water moves through membranes", true),
        .meaning(Cards.osmosis.answer, "when cells split", false),
        .meaning(Cards.osmosis.answer, "water", false),
        .meaning(Cards.mitochondria.answer, "the part of the cell that releases energy", true),
        .meaning(Cards.mitochondria.answer, "it carries information", false),
        .meaning(Cards.photosynthesis.answer, "plants using light to make sugar", true),
        .meaning(Cards.photosynthesis.answer, "plants moving", false),
        .meaning(Cards.dna.answer, "a molecule that holds genetic information", true),
        .meaning(Cards.dna.answer, "a small animal", false),
        .meaning(Cards.ion.answer, "atoms with an electrical charge", true),
        .meaning(Cards.ion.answer, "um, well, an atom that has, uh, a charge", true),
        .meaning(Cards.ion.answer, "the one that is an atom with a charge", true),
        .meaning(Cards.ion.answer, "a metal", false),
        .meaning(Cards.secondLaw.answer, "force is mass times acceleration", true),
        .meaning(Cards.brasilia.answer, "Brazil's capital", true),
        .meaning("A large dog", "a big dog", true),
        .meaning("In and out", "in and out", true),
    ]

    static let nots: [SpokenPair] = [
        .meaning(Cards.inert.answer, "it doesn't react with other substances", true),
        .meaning(Cards.inert.answer, "It doesn’t react with other chemicals", true),
        .meaning(Cards.inert.answer, "never reacts with other substances", true),
        .meaning(Cards.inert.answer, "it cannot react with other substances", true),
        .meaning(Cards.inert.answer, "it reacts with other substances", false),
        .meaning(Cards.prokaryote.answer, "a cell that doesn't have a nucleus", true),
        .meaning(Cards.prokaryote.answer, "a cell with no nucleus", true),
        .meaning(Cards.prokaryote.answer, "a cell with a nucleus", false),
        .meaning(Cards.ion.answer, "an atom with no electric charge", false),
    ]

    static let blanksAndScripts: [SpokenPair] = [
        .term(Cards.ion.prompt, "", false),
        .term("K", " \n ", false),
        .term("K", "um", false),
        .term("K", "...", false),
        .meaning("", "", false),
        .meaning(" ", "water", false),
        .meaning("🙂", "water", false),
        .term("光合作用", "光合作用", true),
        .meaning("水が膜を通る", "犬", false),
        .term("Фотосинтез", "фотосинтез", true),
        .term("Фотосинтез", "вода", false),
        .term("الماء", "الماء", true),
        .meaning("か", "が", false),  // the mark makes it another letter
        .meaning("й", "и", false),
    ]

    @Test(arguments: terms + numbers + meanings + nots + blanksAndScripts)
    func aPersonWouldSayTheSame(_ pair: SpokenPair) {
        #expect(matcher.match(pair.said, with: pair.side, isTerm: pair.isTerm).isRight == pair.isRight)
    }

    // MARK: The person and the rule disagree

    /// The rule of the spec is kept. `isRight` is what a person would say, and the matcher says the opposite. For Vince to decide.
    static let disagreements: [SpokenPair] = [
        // Two letters apart, or close in meaning, but another word
        .term("Mitosis", "meiosis", false),
        .term("DNA", "RNA", false),
        .term("Anion", "cation", false),
        .term("Ion", "iron", false),
        .term("K", "C", false),
        .term("Inert", "inner", false),
        .term("Vitamin A", "vitamin D", false),
        .term("Red", "blue", false),
        .meaning("A hot gas", "a cold gas", false),
        .meaning("An atom that gains charge", "an atom that loses charge", false),
        // Enough words, but the word that counts is wrong or in another place
        .meaning("Water is blue", "water is red", false),
        .meaning("Planets orbit the sun", "the sun orbits the planets", false),
        // Picture 51 of the ui-spec shows this one as Right
        .meaning("Water moving through a thin membrane, to the side with more dissolved in it.", "water going through a membrane", true),
        // Good answers with a different number of words, a number more, or a hesitation
        .meaning("100 degrees", "one hundred", true),
        .meaning("Does not react with other substances", "never reacts with substances", true),  // "does" is a verb, so a key word
        .meaning("A war that ended in 1945", "the war from 1939 to 1945", true),
        .term("Osmosis", "I don't know, maybe osmosis", true),
        .term("H2O", "water", true),
    ]

    @Test(arguments: disagreements)
    func theRuleIsKeptWhereAPersonDisagrees(_ pair: SpokenPair) {
        #expect(matcher.match(pair.said, with: pair.side, isTerm: pair.isTerm).isRight != pair.isRight)
    }

    // MARK: Limits

    /// Words Apple does not know, so only the count or the distance decides.
    private struct Plain: WordKnowledge {
        var distance: Double?
        func words(in text: String) -> [KnownWord] {
            text.split(separator: " ").map { KnownWord(text: String($0), stem: $0.lowercased(), kind: .noun) }
        }
        func distance(_ one: String, _ other: String) -> Double? { distance }
    }

    @Test func exactlySixtyPercentIsRight() {
        let matcher = SpeechMatcher(knowledge: Plain())
        #expect(matcher.match("aa bb cc", with: "aa bb cc dd ee", isTerm: false).isRight)
        #expect(!matcher.match("aa bb", with: "aa bb cc dd ee", isTerm: false).isRight)
        #expect(!matcher.match("aa", with: "aa aa aa bb", isTerm: false).isRight)  // a word counts once
    }

    @Test(arguments: [(0.79, true), (0.8, false), (nil, false), (.nan, false)])
    func aNearSynonymIsUnderTheLimit(distance: Double?, isRight: Bool) {
        let matcher = SpeechMatcher(knowledge: Plain(distance: distance))
        #expect(matcher.match("street", with: "road", isTerm: false).isRight == isRight)
        #expect(!matcher.match("twelve", with: "13", isTerm: false).isRight)  // never for numbers
    }

    @Test(arguments: [("abcd", "abce", true), ("abcd", "abef", false), ("abcde", "abcfg", true), ("abcde", "abfgh", false)])
    func theSpellingLimitDependsOnTheLength(term: String, said: String, isRight: Bool) {
        #expect(matcher.match(said, with: term, isTerm: true).isRight == isRight)
        #expect(!matcher.match(said, with: term, isTerm: false).isRight)  // a meaning has no spelling limit
    }

    /// Apple can also cut "doesn't" into two words.
    @Test func notCanBeCutOff() {
        let matcher = SpeechMatcher(knowledge: Plain())
        #expect(matcher.match("ca n’t react", with: "not react", isTerm: false).isRight)
        #expect(!matcher.match("does n't react", with: "react", isTerm: false).isRight)
    }

    // MARK: The words on the screen

    /// As in pictures 51 and 53: small words stay gray, also when the card has them.
    @Test func keyWordsOfTheCardLightUp() {
        let match = matcher.match("Um, water passing through a membrane", with: Cards.osmosis.answer, isTerm: false)
        #expect(match.words.map(\.text) == ["Um", "water", "passing", "through", "a", "membrane"])
        #expect(match.words.filter(\.matches).map(\.text) == ["water", "membrane"])
        #expect(matcher.match("when cells split in two", with: Cards.osmosis.answer, isTerm: false).words.allSatisfy { !$0.matches })
    }

    @Test func everyWordOfANumberLightsUp() {
        let match = matcher.match("it was forty six", with: Cards.chromosomes.answer, isTerm: false)
        #expect(match.words.filter(\.matches).map(\.text) == ["forty", "six"])
    }

    @Test func aTermThatIsOnlySpelledDifferentlyLightsUpToo() {
        let match = matcher.match("I think it's ozmosis", with: Cards.osmosis.prompt, isTerm: true)
        #expect(match.words.filter(\.matches).map(\.text) == ["ozmosis"])
    }

    @Test(arguments: [("", false), ("  ", false), ("...", false), ("um", false), ("Um, uh. Like", false), ("um water", true), ("no", true), ("1", true)])
    func fillerWordsAreSilence(said: String, saysSomething: Bool) {
        #expect(matcher.match(said, with: Cards.osmosis.answer, isTerm: false).saysSomething == saysSomething)
    }

    @Test func aFillerWordOnTheCardCounts() {
        let match = matcher.match("well", with: "Well", isTerm: true)
        #expect(match.saysSomething && match.isRight)
    }

    // MARK: Any input

    @Test func strangeAndLongTextIsSafe() {
        let texts = ["minus", "point", "and", "oh", "hundred", "one hundred and", "three point", "minus minus", "'", "’s", "\u{301}", "\r\n", "%%%", "½ ²",
                     String(repeating: "9", count: 500), String(repeating: "million ", count: 200), String(repeating: "twenty ", count: 200),
                     String(repeating: "a", count: 5000), String(repeating: "water moving ", count: 200)]
        for said in texts {
            for side in texts { _ = matcher.match(said, with: side, isTerm: true) }
        }
    }
}

struct SpokenNumberTests {
    /// Digits and words give the same text. The count is how many words the number takes.
    @Test(arguments: [
        ("12", "12", 1), ("twelve", "12", 1), ("zero", "0", 1), ("twenty one", "21", 2), ("21st", "21", 1), ("twenty first", "21", 2),
        ("1,000", "1000", 1), ("one thousand", "1000", 2), ("1 000 000", "1000000", 3), ("hundred", "100", 1), ("one hundred and five", "105", 4),
        ("two thousand and one people", "2001", 4), ("three hundred forty five thousand six hundred", "345600", 7),
        ("nineteen forty five", "1945", 3), ("nineteen hundred", "1900", 2), ("nineteen oh five", "1905", 3), ("twenty twenty six", "2026", 3),
        ("1940s", "1940", 1), ("3.50", "3.5", 1), ("three point one four", "3.14", 4), ("one point five million", "1500000", 4), ("8.2 million", "8200000", 2),
        ("minus five", "-5", 2), ("negative 5", "-5", 2),
        // Where a number ends
        ("one two three", "1", 1), ("ten and five", "10", 1), ("one hundred and water", "100", 2), ("three point nothing", "3", 1),
        ("1945 200", "1945", 1), ("first one", "1", 1),
    ])
    func reads(words: String, text: String, count: Int) {
        let number = SpokenNumber(startOf: words.split(separator: " ").map(String.init)[...])
        #expect(number?.text == text && number?.count == count)
    }

    @Test(arguments: ["water", "", "minus", "point five", "oh", "and", "h2o", "1.2.3", "1,,", "second-hand"])
    func isNoNumber(words: String) {
        #expect(SpokenNumber(startOf: words.split(separator: " ").map(String.init)[...]) == nil)
    }
}
