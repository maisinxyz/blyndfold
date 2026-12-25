/// Texts to hear on the voice test page, each a button. Shown in the order Vince hears them.
/// shortcut: for the voice test page only, remove with it, as VoiceTestCard.
enum TrickyWords {
    static let groups: [(name: String, texts: [String])] = [
        ("All 26 letters", letters),
        ("From the starter sets", starterSets),
        ("Also said as letters", spelled),
        ("Left as written", asWritten),
    ]

    /// Answers of one or two words, to compare the ways of `ShortWay` with.
    static let oneWord = ["Iron", "Sulfur", "Fat", "Mitochondria", "Osmosis", "Paris", "Cell wall", "DNA", "True"]

    static let letters = ["ABC", "DEF", "GHI", "JKL", "MNO", "PQR", "STU", "VWX", "YZ"]

    static let starterSets = [
        "DNA", "Mitochondria", "Ribosome", "Which gas do plants take in for photosynthesis?",
        "At room temperature, a pH below 7 is acidic.", "Which element has a symbol spelled N, A?",
        "Calcium carbonate", "Ampere", "Galileo", "K2", "Kilimanjaro", "Kyoto", "Seoul", "Brasília", "São Paulo",
        "Which country was the Magna Carta written in?",
    ]

    static let spelled = ["pH", "mRNA", "DNAs", "CO", "16 GB", "5 MW"]

    /// One of each kind that `Spelling` does not touch, because nobody knows yet how Phonon reads them.
    static let asWritten = [
        "NASA", "HEART", "World War II", "CELL WALL", "Vitamin C", "TT", "H2O", "NaCl", "Na+", "5 mL", "60 km/h", "U.S.", "iPhone", "example.com",
    ]
}
