import Testing
@testable import Logic

/// What Phonon gets to read. A text that is left as written is the same after `Spelling` as before.
struct SpellingTests {
    @Test(arguments: [
        ("DNA", "dee en ay"), ("RNA", "ar en ay"), ("ATP", "ay tee pee"), ("USA", "you ess ay"), ("HTTPS", "aitch tee tee pee ess"),
        // What stands beside it stays
        ("DNA,", "dee en ay,"), ("(DNA)", "(dee en ay)"), ("DNA?", "dee en ay?"), ("Right: DNA", "Right: dee en ay"),
        ("DNA's shape", "dee en ay's shape"), ("DNA’s shape", "dee en ay’s shape"), ("It is DNA.", "It is dee en ay."),
        ("DNA-based", "dee en ay-based"), ("DNA/RNA", "dee en ay/ar en ay"), ("HIV-1", "aitch eye vee-1"), (" DNA\n and  RNA ", " dee en ay\n and  ar en ay "),
        // Plural
        ("DNAs", "dee en ays"), ("two CDs", "two see dees"), ("mRNAs", "em ar en ays"),
        // Small letters before it
        ("mRNA", "em ar en ay"), ("tRNA", "tee ar en ay"), ("rRNA", "ar ar en ay"), ("mtDNA", "em tee dee en ay"),
        ("a pH below 7", "a pee aitch below 7"), ("pKa", "pee kay ay"),
        // With C, D, L or M it is not taken for a roman numeral
        ("CD", "see dee"), ("DC", "dee see"), ("MD", "em dee"), ("MC", "em see"), ("DVD", "dee vee dee"), ("XL", "ex ell"),
        // Two different letters are no genotype, and CO and OH have no digit
        ("blood type AB", "blood type ay bee"), ("CO", "see oh"), ("OH", "oh aitch"),
        // Four or five letters without a vowel, or known
        ("HTML", "aitch tee em ell"), ("CMYK", "see em why kay"), ("ADHD", "ay dee aitch dee"), ("JPEG", "jay pee ee jee"),
        ("(NADPH),", "(en ay dee pee aitch),"), ("the USSR's flag", "the you ess ess ar's flag"), ("LEDCs", "ell ee dee sees"),
        // Two or three letters, also when they can be a word. Units too: whether that is best for "5 MW" is not sure
        ("the US", "the you ess"), ("the WHO", "the double you aitch oh"), ("IT", "eye tee"), ("16 GB", "16 jee bee"), ("5 MW", "5 em double you"),
    ]) func isSpelled(text: String, said: String) {
        #expect(Spelling.forVoice(text) == said)
    }

    @Test(arguments: [
        "", " ", "Which part of a cell releases most of the energy from food?",
        // Words
        "NASA", "NATO", "AIDS", "UNESCO", "UNICEF", "OPEC", "LASER", "RADAR", "SCUBA", "SONAR", "NASA's", "COVID-19",
        "TRUE", "FALSE", "YES", "NO", "Which is NOT a mammal?", "Pick ALL that fit.", "RAM", "ROM", "What IS it?",
        // Four or five letters with a vowel can be a word
        "HEART", "CELL", "PERU", "STOP", "You MUST", "HEART, LUNGS, LIVER", "CERN", "JSON",
        // Roman numerals
        "World War II", "Louis XVI", "Henry VIII", "Chapter IV", "XX", "WWI", "WWII",
        // Single letters
        "a", "I", "Vitamin C", "N, A", "Plan B", "X-ray", "I am", "As", "The symbol for gold is spelled G, O.",
        // Genotypes
        "Bb", "TT", "BB", "bb", "Tt", "AA", "AABB", "AaBb",
        // Formulas
        "CO2", "H2O", "NaCl", "Na+", "K+", "O2", "C6H12O6", "CO₂", "H₂SO₄", "OH⁻", "OH−", "NH4+", "PV=nRT", "2NO", "HCl", "NaOH", "MP3", "Ca²⁺",
        // Units
        "kg", "mL", "km/h", "kWh", "Hz", "MHz", "dB", "kJ", "5 mL", "mmHg", "16GB",
        // Dotted forms
        "U.S.", "e.g.", "D.N.A.", "Ph.D.",
        // Other languages, mixed case, addresses
        "São Paulo", "Brasília", "ÉTÉ", "США", "iPhone", "McDonald", "eBay", "YouTube", "macOS", "PhD",
        "BBC.com", "en.wikipedia.org/wiki/DNA", "(https://localhost/DNA)", "DNA@example.com",
    ]) func isLeftAsWritten(text: String) {
        #expect(Spelling.forVoice(text) == text)
    }

    /// Capital words in a row are shouted, unless they are few and short.
    @Test(arguments: [
        ("CELL WALL", "CELL WALL"), ("THE CELL", "THE CELL"), ("WHAT IS DNA?", "WHAT IS DNA?"), ("WORLD WAR II", "WORLD WAR II"),
        ("HOW DO WE GET DNA", "HOW DO WE GET DNA"), ("Right: CELL WALL", "Right: CELL WALL"), ("WARM-BLOODED", "WARM-BLOODED"),
        ("SÃO PAULO", "SÃO PAULO"), ("TRUE OR FALSE", "TRUE OR FALSE"), ("MITOCHONDRIA", "MITOCHONDRIA"), ("PLAN B", "PLAN B"),
        ("DNA RNA", "dee en ay ar en ay"), ("DNA OR RNA", "dee en ay OR ar en ay"), ("NOT DNA", "NOT dee en ay"),
        ("NASA USA", "NASA you ess ay"), ("DNA, RNA, ATP", "dee en ay, ar en ay, ay tee pee"), ("USSR", "you ess ess ar"),
        ("COLD WAR", "COLD WAR"), ("DNA USSR", "DNA USSR"), ("HIV-AIDS", "aitch eye vee-AIDS"),
        ("DNA\nRNA\nATP", "dee en ay\nar en ay\nay tee pee"), ("CELL\nWALL", "CELL\nWALL"),
        // Known to be wrong: too short to be told from abbreviations
        ("IT IS", "eye tee IS"), ("RED FAT", "ar ee dee eff ay tee"),
    ]) func shoutingIsLeftAsWritten(text: String, said: String) {
        #expect(Spelling.forVoice(text) == said)
    }

    @Test func thereAreNamesForAllLettersAndTheListOfWordsStaysShort() {
        let settings = SpellingSettings()
        #expect(String(settings.names.keys.sorted()) == "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        #expect(Set(settings.names.values).count == 26)
        #expect(settings.saidAsWords.count < 25)
    }
}
