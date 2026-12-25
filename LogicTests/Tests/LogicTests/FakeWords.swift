import Foundation
@testable import Logic

/// Stands in for Apple's NaturalLanguage. Real words with their real stems and kinds. The distances are estimates, not measured:
/// words people call near synonyms are under 0.8, and so are some opposites, because Apple's list puts words close that are used
/// in the same sentences. A word that is not here is like a word Apple does not know: kind other, its own stem, no distance.
struct FakeWords: WordKnowledge {
    /// Cuts like Apple: at spaces, hyphens and other signs, but not inside 3.5, 1,000 or isn't.
    func words(in text: String) -> [KnownWord] {
        let letters = Array(text)
        var words = [""]
        for (index, letter) in letters.enumerated() {
            let before = index > 0 ? letters[index - 1] : " ", after = index + 1 < letters.count ? letters[index + 1] : " "
            let joins = ".,".contains(letter) && before.isNumber && after.isNumber || "'’".contains(letter) && before.isLetter && after.isLetter
            if letter.isLetter || letter.isNumber || joins { words[words.count - 1].append(letter) } else { words.append("") }
        }
        return words.filter { !$0.isEmpty }.map { word in
            let known = Self.known[word.lowercased()]
            return KnownWord(text: word, stem: known?.stem ?? word.lowercased(), kind: known?.kind ?? .other)
        }
    }

    func distance(_ one: String, _ other: String) -> Double? {
        guard Self.known[one] != nil, Self.known[other] != nil else { return nil }
        if one == other { return 0 }
        return Self.near.first { $0.0 == one && $0.1 == other || $0.0 == other && $0.1 == one }?.2 ?? 1.2
    }

    // Each group is the stem and then its other forms.
    private static let known: [String: (stem: String, kind: WordKind)] = {
        var known: [String: (stem: String, kind: WordKind)] = [:]
        for (kind, groups) in [(WordKind.noun, nouns), (.verb, verbs), (.adjective, adjectives)] {
            for group in groups.split(separator: ",") {
                let forms = group.split(whereSeparator: \.isWhitespace).map(String.init)
                for form in forms { known[form] = (forms[0], kind) }
            }
        }
        return known
    }()

    private static let nouns = """
        water, membrane membranes, part parts, cell cells, energy, food, plant plants, sunlight, light, sugar sugars, molecule molecules,
        information, atom atoms, charge charges, nucleus nuclei, substance substances, chemical chemicals, degree degrees, celsius, percent,
        force forces, mass masses, acceleration, war wars, world, capital capitals, city cities, brazil, chromosome chromosomes, body bodies,
        point points, law laws, newton, osmosis, photosynthesis, mitochondria mitochondrion, ion ions, iron, person people, year years,
        rock rocks, wind winds, planet planets, sun, dog dogs, animal animals, vitamin vitamins, dna, rna, mitosis, meiosis, meter meters metre metres,
        heat, side sides, triangle triangles, time, number numbers, movement movements, instruction instructions, history, president presidents,
        moon moons, meaning, answer answers, word words, idea ideas, battle battles, state states, matter, room rooms, gas gases, strand strands, blood, proton protons, neutron neutrons, second seconds, unit units, distance distances, thing things, metal metals,
        half halves, quarter quarters, delay delays, elizabeth, henry, louis, charles, queen queens,
        kg, g, mg, km, m, cm, mm, s, ml, kilogram kilograms, gram grams, milligram milligrams, kilometer kilometers, centimeter centimeters,
        millimeter millimeters, milliliter milliliters, hour hours, army armies, vision, plan plans, step steps, symbol symbols
        """
    private static let verbs = """
        be is are was were been being, have has had having, do does did doing, move moves moved moving, go goes went going gone,
        release releases released releasing, give gives gave giving given, use uses used using, make makes made making, carry carries carried carrying,
        hold holds held holding, react reacts reacted reacting, equal equals equaled, boil boils boiled boiling, split splits splitting,
        wear wears wore worn wearing, pass passes passed passing, dissolve dissolves dissolved dissolving, orbit orbits orbited orbiting,
        escape escapes escaped, lose loses lost losing, gain gains gained gaining, know knows knew known, think thinks thought, multiply multiplies multiplied, last lasts lasted,
        start starts started, live lives lived living, end ends ended
        """
    private static let adjectives = """
        thin thinner, genetic, electric, electrical, other, human, large larger, big bigger, small smaller, hot hotter, cold colder,
        solid, liquid, red, blue, green, long longer, different, tiny, huge, white, able, unable
        """
    private static let near: [(String, String, Double)] = [
        ("move", "go", 0.75), ("move", "movement", 0.7), ("release", "give", 0.95), ("carry", "hold", 0.75), ("large", "big", 0.45), ("small", "tiny", 0.5),
        ("substance", "chemical", 0.6), ("electric", "electrical", 0.4), ("sunlight", "light", 0.7), ("sunlight", "sun", 0.7),
        ("information", "instruction", 0.85), ("rock", "wind", 1.0), ("capital", "city", 0.7), ("dog", "animal", 0.7), ("mass", "force", 0.95),
        ("hot", "cold", 0.5), ("gain", "lose", 0.6), ("large", "small", 0.5), ("start", "end", 0.7), ("solid", "liquid", 0.65),
        ("mitosis", "meiosis", 0.55), ("dna", "rna", 0.5), ("iron", "ion", 1.0), ("move", "pass", 0.8), ("year", "time", 0.8),
        ("red", "blue", 0.4), ("blue", "green", 0.4), ("red", "green", 0.4), ("red", "white", 0.4),
        ("proton", "neutron", 0.4), ("big", "huge", 0.5), ("large", "huge", 0.5),
    ]
}
