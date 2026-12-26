import SwiftUI

/// What Apple's word list says about some words, as a text to copy. The tests use guesses of these distances (`FakeWords`).
/// shortcut: a page to measure, remove when the distances are written down.
struct WordDistanceView: View {
    @State private var results = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PlainPage {
                PlainButton { UIPasteboard.general.string = results } words: { Text("Copy all") }
                    .disabled(results.isEmpty)
                Text(results.isEmpty ? "Measuring" : results)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
            }
            .background(PlainLook.background)
            .navigationTitle("Word distances")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .tint(.white)
        .preferredColorScheme(.dark)  // dark only (D-89)
        .task { results = await Task.detached { Self.measure() }.value }  // the word list takes a moment to load
    }

    // MARK: Measuring

    private nonisolated static func measure() -> String {
        let words = AppleWords(), limit = SpeechMatcherSettings().synonymDistance
        func lines(_ pairs: [(String, String)]) -> [String] {
            pairs.map { one, other in
                guard let distance = words.distance(one, other) else { return "\(one), \(other): not known" }
                return "\(one), \(other): \(String(format: "%.3f", distance))" + (distance < limit ? " near" : "")
            }
        }
        let cut = texts.map { text in
            text + "\n" + words.words(in: text).map { "  \($0.text) | \($0.stem) | \($0.kind)" }.joined(separator: "\n")
        }
        let parts: [(title: String, lines: [String])] = [
            (AppleWords.hasDistances ? "Near is under \(limit)" : "This device has no English word list", []),
            ("PAIRS OF THE TESTS", lines(testPairs)),
            ("OPPOSITES", lines(opposites)),
            ("UNITS", lines(units)),
            ("TEXTS: word | stem | kind", cut),
        ]
        return parts.map { ([$0.title] + $0.lines).joined(separator: "\n") }.joined(separator: "\n\n")
    }

    /// The pairs of `FakeWords` in the tests.
    private nonisolated static let testPairs = [
        ("move", "go"), ("move", "movement"), ("release", "give"), ("carry", "hold"), ("large", "big"), ("small", "tiny"),
        ("substance", "chemical"), ("electric", "electrical"), ("sunlight", "light"), ("sunlight", "sun"),
        ("information", "instruction"), ("rock", "wind"), ("capital", "city"), ("dog", "animal"), ("mass", "force"),
        ("hot", "cold"), ("gain", "lose"), ("large", "small"), ("start", "end"), ("solid", "liquid"),
        ("mitosis", "meiosis"), ("dna", "rna"), ("iron", "ion"), ("move", "pass"), ("year", "time"),
        ("red", "blue"), ("blue", "green"), ("red", "green"), ("red", "white"),
        ("proton", "neutron"), ("big", "huge"), ("large", "huge"),
    ]
    private nonisolated static let opposites = [
        ("hot", "cold"), ("high", "low"), ("up", "down"), ("left", "right"), ("fast", "slow"), ("positive", "negative"), ("north", "south"),
        ("east", "west"), ("increase", "decrease"), ("acid", "base"), ("male", "female"), ("light", "dark"), ("open", "closed"), ("inside", "outside"),
        ("push", "pull"), ("attract", "repel"), ("win", "lose"), ("live", "die"), ("rich", "poor"), ("first", "last"),
    ]
    private nonisolated static let units = [("kilogram", "gram")]
    private nonisolated static let texts = [
        "3.5 and 1,000",
        "It doesn't react with water's atoms, and it can't",
        "World War I", "World War II", "Henry V", "Elizabeth the second",
        "H2O and B12", "D N A",
        "plants using light to make sugar",
        "The parts of a cell that release energy from food",
        "Brasília is the capital of Brazil",
        "um, forty six chromosomes",
    ]
}
