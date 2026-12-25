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
        .meaning("One thousandth of a meter", "one thousand meters", false),
        .meaning("One thousandth of a meter", "one thousandth of a meter", true),
        .meaning("A millionth of a meter", "a million meters", false),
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
        // One heard word counts for one key word, however often it is said
        .meaning("Hot and cold", "hot", false),
        .meaning("Hot and cold", "hot, hot", false),
        .meaning("Hot and cold", "cold and hot", true),
        .meaning("Start and end", "start", false),
        .meaning("Red, blue and green", "red", false),
        .meaning("Solid, liquid and gas", "liquid", false),
        .meaning("Protons and neutrons", "protons", false),
        .meaning("Large and huge", "big big", false),
    ]

    /// "Second" is a unit of time, or the number 2.
    static let seconds: [SpokenPair] = [
        .term("Second", "seconds", true),
        .term("Second", "a second", true),
        .meaning("The SI unit of time, the second", "the unit of time", true),
        .meaning("Distance per second", "the distance in seconds", true),
        .meaning("Distance in a time", "distance per second in a time", true),
        .meaning("Distance in 5 seconds", "distance in one second", false),
        .term("Newton's 2nd law", "Newton's second law", true),
        .term("Newton's second law", "Newton's first law", false),
        .term("World War 2", "the second world war", true),
        .term("Elizabeth II", "Elizabeth the second", true),
        .term("Elizabeth the Second", "Elizabeth II", true),
        .term("Elizabeth the Second", "Elizabeth the third", false),
        // The unit of time is never a plain 2, in both directions and at every place
        .meaning("Distance in 2 seconds", "distance in one second", false),
        .meaning("Distance in 2 seconds", "distance in 2 seconds", true),
        .meaning("Distance in one second", "distance in 2 seconds", false),
        .meaning("Distance per second", "distance per 2", false),
        .meaning("Distance per 2", "distance per second", false),
        .meaning("Distance light travels in 2 seconds", "in one second light travels a distance", false),
        .meaning("Distance light travels in one second", "in one second light travels a distance", true),
        .meaning("Distance per 2", "per second distance", false),
        .meaning("2", "second", false),
        .term("Second", "2", false),
        .term("Second", "two", false),
        // The rank is both
        .term("Elizabeth II", "Elizabeth the 2nd", true),
        .term("Elizabeth the 2nd", "Elizabeth the second", true),
        .meaning("2nd", "second", true),
        .meaning("The second law", "the 2nd law", true),
    ]

    /// A part of a whole is one number, with or without "one" or "a" before it.
    static let parts: [SpokenPair] = [
        .meaning("One thousandth", "one", false),
        .meaning("One", "one thousandth", false),
        .meaning("One thousandth", "a thousandth", true),
        .meaning("A thousandth", "one thousandth", true),
        .meaning("Thousandth", "one thousandth", true),
        .term("One thousandth", "one", false),
        .meaning("One thousandth of a meter", "one meter", false),
        .meaning("One meter", "one thousandth of a meter", false),
        .meaning("A meter", "a thousandth of a meter", false),
        .meaning("A part of a meter: one thousandth", "one part of a meter", false),
        .meaning("One hundredth", "one", false),
        .meaning("One hundredth", "one thousandth", false),
        .meaning("A millionth of a meter", "one meter", false),
        .meaning("A millionth of a meter", "one millionth of a meter", true),
        .meaning("Half of the water", "the water", false),
        .meaning("The water", "half of the water", false),
        .meaning("One half", "one", false),
        .meaning("One half", "a half", true),
        .meaning("One half", "one and a half", false),
        .meaning("One and a half", "one half", false),
        .meaning("Two and a half years", "2.5 years", true),
        .meaning("One third", "one", false),
        .meaning("One third", "three", false),
        .meaning("One third of the water", "a third of the water", true),
        .meaning("A third of the water", "one third of the water", true),
        .meaning("A third of the water", "three water", false),
        .meaning("Two thirds", "two", false),
        .meaning("Two thirds", "two thirds", true),
        .meaning("Two", "two thirds", false),
        .meaning("Two thirds", "one third", false),
        .meaning("Three quarters", "three", false),
        .meaning("Three", "three quarters", false),
        .meaning("Three quarters", "three fourths", true),
        .meaning("One quarter", "one", false),
        .meaning("1/2", "one half", true),
        .meaning("One half", "1/2", true),
        .meaning("½", "a half", true),
        .meaning("3/4 of the water", "three quarters of the water", true),
        .meaning("9/11", "nine eleven", true),
        .term("One sixth", "one fifth", false),
        // Still ranks, or only a word
        .meaning("The third planet", "the 3rd planet", true),
        .meaning("A third planet", "the third planet", true),
        .meaning("The third of May", "May 3rd", true),
        .term("Half-life", "half life", true),
        .term("Half-life", "halflife", true),
        .term("Halflife", "half-life", true),
    ]

    static let digitsInWords: [SpokenPair] = [
        .meaning("Vitamin B12 gives energy to cells", "vitamin B12 gives energy to cells", true),
        .meaning("Vitamin B12 gives energy to cells", "vitamin b twelve gives energy to cells", true),
        .meaning("Vitamin B12 gives energy to cells", "vitamin B6 gives energy to cells", false),
        .meaning("Vitamin B 12 gives energy to cells", "vitamin B12 gives energy to cells", true),
        .meaning("H2O", "h two o", true),
        .term("Vitamin B12", "vitamen b twelve", true),
        .meaning("H2O", "H 3 O", false),
        .meaning("Plants release CO2", "plants release C O 2", true),
        .meaning("Plants release CO2", "plants release CO", false),
        .meaning("Plants release CO", "plants release CO2", false),
        .meaning("CO2 is released by plants", "C O 2 is released by plants", true),
    ]

    static let raisedDigits: [SpokenPair] = [
        .meaning("10⁵ meters", "105 meters", false),
        .meaning("10⁵ meters", "10⁵ meters", true),
        .meaning("10⁵ meters", "ten to the fifth meters", true),
        .meaning("10⁻⁵ meters", "ten to the minus five meters", true),
        .meaning("10⁻⁵ meters", "10⁵ meters", false),
        .meaning("10²³ atoms", "10 to the 23rd atoms", true),
        .meaning("10²³ atoms", "1023 atoms", false),
        .term("10⁵", "105", false),
        .meaning("E = mc²", "E equals mc squared", true),
        .term("Ca²⁺", "Ca2+", true),
        .term("Ca²⁺", "Ca 2 plus", true),
        .term("Ca²⁺", "Ca3+", false),
        .term("1023 atoms", "10²³ atoms", false),
        .term("10⁻⁵ meters", "10⁵ meters", false),
        .term("10⁵ meters", "10⁻⁵ meters", false),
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
        .meaning("A living thing", "a non-living thing", false),
        .meaning("A non-living thing", "a thing that is not living", true),
        .meaning("A non-living thing", "a living thing", false),
        .term("Non-metal", "nonmetal", true),
        .term("Nonmetal", "non-metal", true),
        .term("Non-metal", "metal", false),
        .term("Non-metal", "it's a nonmetal", true),
        .term("Nonmetal", "it's a non-metal", true),
        .meaning("Non-metal", "nonmetal", true),
        .meaning("A non-living thing", "a nonliving thing", true),
        .meaning("A nonliving thing", "a thing that is non-living", true),
        .meaning("It wasnt living", "it was living", false),
    ]

    /// The rules for numbers and for split words hold for a term as for a meaning.
    static let bothWays: [SpokenPair] = [
        .term("3.5", "35", false),
        .term("35", "3.5", false),
        .term("-273 degrees", "273 degrees", false),
        .term("273 degrees", "-273 degrees", false),
        .term("Osmosis", "one hundred ozmosis", false),
        .meaning("DNA", "D N A", true),
        .meaning("Made by photosynthesis", "photo synthesis makes it", true),
        .meaning("Photo synthesis", "photosynthesis", true),
        .term("World War 1", "World War I", true),
        .term("The First World War", "World War I", true),
        .term("World War 1", "I think it's a world war", false),
        .term("World War 2", "World War I", false),
        .term("Henry V", "Henry the fifth", true),
        .term("Henry the fifth", "Henry V", true),
    ]

    /// From the independent check and the review (task 34).
    static let checked: [SpokenPair] = [
        // ½ after a digit
        .meaning("1½ hours", "one and a half hours", true),
        .meaning("1½ hours", "five and a half hours", false),
        .meaning("1½ hours", "5.5 hours", false),
        .meaning("1½ hours", "11 halves hours", false),
        .meaning("2½", "two and a half", true),
        .meaning("2 ½", "2.5", true),
        .meaning("2½", "10.5", false),
        .meaning("2¼", "2.25", true),
        .meaning("3¾", "three and three quarters", true),
        // A rank the other side does not have
        .term("Elizabeth I", "Elizabeth the second", false),
        .term("Charles I", "Charles the second", false),
        .term("World War I", "world war second", false),
        .term("Elizabeth", "Elizabeth the second", false),
        .term("Elizabeth the Second", "Elizabeth", false),
        .term("Elizabeth the Second", "Elizabeth I", false),
        .term("Henry V", "Henry", false),
        .term("Henry", "Henry V", false),
        .term("Henry V", "henry v", true),
        .term("Queen Elizabeth I", "queen Elizabeth the first", true),
        // More words that mean not
        .meaning("It reacts with nothing", "it reacts with everything", false),
        .meaning("It reacts with nothing", "it does not react", true),
        .meaning("Nothing can escape a black hole", "something can escape a black hole", false),
        .meaning("Nobody knows", "somebody knows", false),
        .meaning("Life is nowhere", "life is everywhere", false),
        .meaning("It is unable to react", "it is able to react", false),
        // Minus in a sum, and the dash of a range
        .meaning("x - 5", "x minus five", true),
        .meaning("x-5", "x minus five", true),
        .meaning("x minus five", "x - 5", true),
        .meaning("x - 5", "x plus five", false),
        .meaning("x-5", "x plus five", false),
        .meaning("x + 5", "x - 5", false),
        .meaning("10 - 4 = 6", "ten minus four equals six", true),
        .meaning("10-4=6", "ten minus four equals six", true),
        .meaning("10 - 4 = 6", "ten plus four equals six", false),
        .meaning("y = 2x - 3", "y equals two x minus three", true),
        .meaning("y = 2x - 3", "y equals two x plus three", false),
        .meaning("2x - 3", "two x minus three", true),
        .meaning("10 − 4", "ten minus four", true),
        .meaning("10−4", "ten minus four", true),
        .meaning("10 − 4", "ten plus four", false),
        .meaning("The war of 1939 - 1945", "the war of 1939 to 1945", true),
        .meaning("The war of 1939-1945", "the war of 1939 to 1945", true),
        .meaning("An atom - 2 charges", "an atom with two charges", true),
        .meaning("Vitamin B-12", "vitamin B12", true),
        // Sounds of thinking inside a number
        .meaning("46", "forty um six", true),
        .meaning("46", "forty um seven", false),
        .meaning("1945", "nineteen um forty five", true),
        .meaning("3.5", "three um point uh five", true),
        .meaning("1066", "ten um sixty um six", true),
        .meaning("-5", "minus um five", true),
        .meaning("5", "minus um five", false),
        .term("Er", "er", true),
        .term("Er", "um er", true),
        // More written parts, decimals and tens
        .meaning("5/6", "five sixths", true),
        .meaning("5/6", "five six", false),
        .meaning("1/7", "one seventh", true),
        .meaning("1/9", "a ninth", true),
        .meaning("3.14", "three point fourteen", true),
        .meaning("3.14", "three point one four", true),
        .meaning("3.25", "three point twenty five", true),
        .meaning("0.5", "point five", true),
        .meaning("Point five", "0.5", true),
        .meaning("5", "point five", false),
        .meaning("6.02", "six point oh two", true),
        .meaning("6.2", "six point oh two", false),
        .meaning("0.05", "point oh five", true),
        .meaning("The 1920s", "the nineteen twenties", true),
        .meaning("The 80s", "the eighties", true),
        .meaning("The eighties", "the 80s", true),
        .meaning("The 60s", "the sixties", true),
        .meaning("The 60s", "the seventies", false),
        // Where those rules went too far
        .meaning("7/7", "one", false),
        .meaning("12/12", "one", false),
        .meaning("24/7", "twenty four seven", true),
        .meaning("24/7", "24 7", true),
        .meaning("7/7", "seven seven", true),
        .meaning("6/6 vision", "six six vision", true),
        .meaning("9/12", "nine twelve", true),
        .meaning("20/20 vision", "20 20 vision", true),
        .meaning("World War I - 1914 to 1918", "World War I 1914 to 1918", true),
        .meaning("Henry V - 1509", "Henry V 1509", true),
        .meaning("The 1920s-30s", "the 1920s and 30s", true),
        .meaning("The 1920's-30's", "the 1920s and 30s", true),
        .meaning("Plan A - 3 steps", "plan A 3 steps", true),
        .meaning("Newton's - 3 laws", "Newton's 3 laws", true),
        .meaning("x² - 4", "x squared minus four", true),
        .meaning("x² - 4", "x squared plus four", false),
        .meaning("x³-4", "x cubed minus four", true),
        .meaning("The capital of Brazil", "give me a second, the capital of Brazil", true),
        .meaning("0.5", "it's point five", true),
        .meaning("0.5", "yeah point five", true),
        .meaning("0.5", "so well point five", true),
        .meaning("0.5", "I think it's point five", true),
        .meaning("5", "I think it's point five", false),
        .meaning("10 degrees", "at that point ten degrees", true),
        .meaning("2 armies", "at that point two armies", true),
        .meaning("50 percent", "at this point fifty percent", true),
        .meaning("The freezing point, 32 degrees", "freezing point thirty two degrees", true),
        .term("Mitochondria", "hang on a second, it's mitochondria", true),
        .term("Osmosis", "osmosis, give me a second", true),
        // Units right after a number, both ways
        .meaning("10 kg", "ten kilograms", true),
        .meaning("ten kilograms", "10 kg", true),
        .meaning("5 g", "five grams", true),
        .meaning("five grams", "5 g", true),
        .meaning("5 mg", "five milligrams", true),
        .meaning("five milligrams", "5 mg", true),
        .meaning("5 km", "five kilometers", true),
        .meaning("five kilometers", "5 km", true),
        .meaning("5 m", "five meters", true),
        .meaning("five meters", "5 m", true),
        .meaning("50 cm", "fifty centimeters", true),
        .meaning("fifty centimeters", "50 cm", true),
        .meaning("5 mm", "five millimeters", true),
        .meaning("five millimeters", "5 mm", true),
        .meaning("5 s", "five seconds", true),
        .meaning("five seconds", "5 s", true),
        .meaning("5 ml", "five milliliters", true),
        .meaning("five milliliters", "5 ml", true),
        .meaning("10kg", "ten kilos", true),
        .meaning("One second", "1 s", true),
        .meaning("10 kg", "ten grams", false),
        .meaning("10 kg", "five kilograms", false),
        .term("H2S", "h two s", true),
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

    @Test(arguments: terms + numbers + meanings + seconds + parts + digitsInWords + raisedDigits + nots + bothWays + checked + blanksAndScripts)
    func aPersonWouldSayTheSame(_ pair: SpokenPair) {
        #expect(matcher.match(pair.said, with: pair.side, isTerm: pair.isTerm).isRight == pair.isRight)
    }

    // MARK: The person and the rule disagree

    /// The rule of the spec is kept. `isRight` is what a person would say, and the matcher says the opposite. For Vince to decide.
    static let disagreements: [SpokenPair] = [
        // Two letters apart, or close in meaning, but another word
        .term("Mitosis", "meiosis", false),
        .term("DNA", "RNA", false),
        .term("ATP", "ADP", false),
        .term("Hypotonic", "hypertonic", false),
        .term("Austria", "Australia", false),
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
        .meaning("Plants release CO2", "plants release carbon dioxide", true),
        .meaning("The strands of DNA", "the two strands of DNA", true),
        // Numbers that are not read yet
        .meaning("500,000 people", "half a million people", true),
        .meaning("The 1920s", "the twenties", true),
        .meaning("3/4", "three over four", true),
        .meaning("1.5 million people", "one and a half million people", true),
        .meaning("2 1/2 hours", "two and a half hours", true),
        .meaning("The 100th day", "the hundredth day", true),  // alone, "hundredth" is a part
        .meaning("20 second delay", "a twenty second delay", true),  // "twenty second" is also 22nd
        .term("C6H12O6", "c six h twelve o six", true),  // "twelve o six" is 1206, as in "nineteen o five"
        // "One" on the card must be heard, and "second" may be the unit of time
        .meaning("One cell", "a cell", true),
        .meaning("Distance in one second", "distance per second", true),
        .term("World War 2", "world war second", true),
        .term("World War I", "world war", false),
        .term("Queen Elizabeth the Second", "queen Elizabeth", false),
        .meaning("The unit of time", "the unit of time, the second", true),
        // A formula counts as a number, and plus and minus are no key words
        .meaning("Water", "water, H2O", true),
        .meaning("O²⁻", "O 2 plus", false),
        // Any "not" counts, also in a hesitation
        .meaning("It has no charge", "it's neutral", true),
        .term("Osmosis", "It's osmosis, isn't it?", true),
        .term("Osmosis", "no wait, osmosis", true),
        .meaning("Water moving through a membrane", "I'm not sure, water moving through a membrane", true),
        // Together "nonmetals" is not the word on the card
        .term("Nonmetal", "non-metals", true),
        // One letter is allowed in the shortest terms too
        .term("Au", "Ag", false),
        .term("Na", "N", false),
        // Left after the last retest (task 34)
        .meaning("The symbol is V", "the symbol V", true),
        .meaning("The unit symbol V", "it is V", true),
        .meaning("20/20 vision", "twenty twenty vision", true),
        .meaning("10 degrees", "point ten degrees", true),
        .meaning("100 m", "a hundred", true),
        .meaning("5 - 3", "five minus three", true),
        .meaning("X - 5", "x minus five", true),
        .meaning("7/16", "seven sixteenths", true),
        .meaning("1/12", "one twelfth", true),
        .meaning("1/20", "one twentieth", true),
        .term("Osmosis", "wait a second, osmosis", true),
        // Two of three key words, or the small word that counts is no key word
        .meaning("Red blood cell", "white blood cell", false),
        .meaning("Moving up", "moving down", false),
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

    /// Knows "saw" as a thing after "a", else as a form of "see".
    private struct Saws: WordKnowledge {
        func words(in text: String) -> [KnownWord] {
            var before = ""
            return text.split(separator: " ").map(String.init).map { word in
                defer { before = word }
                return KnownWord(text: word, stem: word == "saw" && before != "a" ? "see" : word, kind: word == "a" ? .other : .noun)
            }
        }
        func distance(_ one: String, _ other: String) -> Double? { nil }
    }

    @Test func oneHeardWordCountsForOneKeyWord() {
        let matcher = SpeechMatcher(knowledge: Saws())
        #expect(!matcher.match("saw", with: "see a saw", isTerm: false).isRight)
        #expect(matcher.match("see a saw", with: "see a saw", isTerm: false).isRight)
    }

    /// Apple can also cut "doesn't" into two words.
    @Test func notCanBeCutOff() {
        let matcher = SpeechMatcher(knowledge: Plain())
        #expect(matcher.match("ca n’t react", with: "not react", isTerm: false).isRight)
        #expect(!matcher.match("does n't react", with: "react", isTerm: false).isRight)
    }

    /// And "it's" too. Then it must work like "it's" in one piece.
    @Test(arguments: ["it 's ozmosis", "it ’s ozmosis", "it's ozmosis", "I 'm guess that 'd be ozmosis", "I'm guess that'd be ozmosis"])
    func otherEndingsCanBeCutOff(said: String) {
        let match = SpeechMatcher(knowledge: Plain()).match(said, with: "osmosis", isTerm: true)
        #expect(match.isRight && match.words.filter(\.matches).map(\.text) == ["ozmosis"])
        #expect(match.words.map(\.text) == said.split(separator: " ").map(String.init))
    }

    @Test func aCutOffEndingIsNoKeyWord() {
        let matcher = SpeechMatcher(knowledge: Plain())
        #expect(matcher.match("newton law", with: "newton 's law", isTerm: false).isRight)
        #expect(matcher.match("nowtin law", with: "newton 's law", isTerm: true).isRight)  // two letters, and 's is not a third
        #expect(!matcher.match("it 's", with: "water", isTerm: false).saysSomething)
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

    @Test func aSoundInsideANumberStaysGray() {
        let match = matcher.match("Um, forty um six uh", with: "46", isTerm: false)
        #expect(match.words.map(\.text) == ["Um", "forty", "um", "six", "uh"])
        #expect(match.words.map(\.matches) == [false, true, false, true, false])
    }

    @Test func everyPartOfAFormulaLightsUp() {
        let match = matcher.match("it is h two o", with: "H2O", isTerm: false)
        #expect(match.words.filter(\.matches).map(\.text) == ["h", "two", "o"])
    }

    @Test func aTermThatIsOnlySpelledDifferentlyLightsUpToo() {
        let match = matcher.match("I think it's ozmosis", with: Cards.osmosis.prompt, isTerm: true)
        #expect(match.words.filter(\.matches).map(\.text) == ["ozmosis"])
    }

    @Test(arguments: [("", false), ("  ", false), ("...", false), ("um", false), ("Um, uh. Like", false), ("um water", true), ("no", true), ("1", true), ("one", true),
                      ("I think it's", false), ("I think it’s…", false), ("Um, maybe the answer is", false), ("I think it's a", false),  // "a" is on the card, but no key word
                      ("I don't know", true), ("I think it's water", true)])
    func fillerWordsAreSilence(said: String, saysSomething: Bool) {
        #expect(matcher.match(said, with: Cards.osmosis.answer, isTerm: false).saysSomething == saysSomething)
    }

    @Test func aLeadInThatIsAKeyWordCounts() {
        let match = matcher.match("it", with: "IT", isTerm: true)
        #expect(match.saysSomething && match.isRight)
        #expect(matcher.match("I think it is", with: "Water is blue", isTerm: false).saysSomething)  // "is" is a verb
    }

    @Test func aFillerWordOnTheCardCounts() {
        let match = matcher.match("well", with: "Well", isTerm: true)
        #expect(match.saysSomething && match.isRight)
    }

    // MARK: Any input

    @Test func strangeAndLongTextIsSafe() {
        let texts = ["minus", "point", "and", "oh", "hundred", "one hundred and", "three point", "minus minus", "'", "’s", "\u{301}", "\r\n", "%%%", "½ ²", "⁺", "⁻", "²\u{301}", String(repeating: "⁵ ", count: 200),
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
        // After the point, and tens as years
        ("point five", "0.5", 2), ("point oh five", "0.05", 3), ("six point oh two", "6.02", 4), ("three point fourteen", "3.14", 3),
        ("three point twenty five", "3.25", 4), ("minus point five", "-0.5", 3), ("nineteen twenties", "1920", 2), ("eighties", "80", 1),
        // Parts of a whole
        ("one thousandth", "0.001", 2), ("millionth", "1e-06", 1), ("two hundredth", "0.02", 2), ("half", "0.5", 1), ("three quarters", "0.75", 2),
        ("two thirds", "0.666666666667", 2), ("minus one half", "-0.5", 3), ("twenty third", "23", 2), ("first third", "1", 1), ("one second", "1", 1),
        ("two and a half", "2", 1), ("two and one half", "2.5", 4), ("two and three", "2", 1),
    ])
    func reads(words: String, text: String, count: Int) {
        let number = SpokenNumber(startOf: words.split(separator: " ").map(String.init)[...])
        #expect(number?.text == text && number?.count == count)
    }

    @Test(arguments: ["water", "", "minus", "point", "point oh", "oh", "and", "h2o", "1.2.3", "1,,", "second-hand", "seconds", "firsts"])
    func isNoNumber(words: String) {
        #expect(SpokenNumber(startOf: words.split(separator: " ").map(String.init)[...]) == nil)
    }
}
