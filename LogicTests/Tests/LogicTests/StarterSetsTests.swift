import Foundation
import Testing
@testable import Logic

/// The shipped file, checked on its own and against the appendix of engineering-spec.md.
struct StarterSetsTests {
    // Found from this file, so Package.swift needs no resources: LogicTests/Tests/LogicTests/ is three folders down.
    static let repo = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    let sets: [StudySet]

    init() throws {
        sets = try StarterSets.load(from: Self.repo.appendingPathComponent("My App.swiftpm/Resources/starter-sets.json"))
    }

    @Test func fiveSetsOfFifteen() {
        #expect(sets.map(\.name) == ["Biology", "Chemistry", "Physics", "Geography", "History"])
        #expect(sets.map(\.cover) == ["contours", "halftone", "orbits", "waves", "cubes"])
        #expect(sets.map(\.cards.count) == [15, 15, 15, 15, 15])
        #expect(sets.allSatisfy { $0.isStarter && $0.folder == nil && $0.lastStudied == nil })
    }

    @Test func coversExist() {
        for set in sets {
            let picture = Self.repo.appendingPathComponent("ui-kit/covers/\(set.cover).webp")
            #expect(FileManager.default.fileExists(atPath: picture.path), "\(set.cover)")
        }
    }

    // Ids follow position only until Vince has approved the questions. After that an id stays with its question,
    // even when questions are reordered: never renumber. Before progress is saved (module 7), this check must
    // become a fixed list of id and prompt.
    @Test func idsAreFixedAndUnique() throws {
        try #require(sets.count == 5)
        for (set, prefix) in zip(sets, ["B1", "C1", "D1", "E1", "F1"]) {
            let ids = [set.id] + set.cards.map(\.id)
            let expected = ids.indices.map { "\(prefix)000000-0000-0000-0000-" + String(format: "%012d", $0) }
            #expect(ids.map(\.uuidString) == expected)
        }
        let all = sets.flatMap { [$0.id] + $0.cards.map(\.id) }
        #expect(Set(all).count == all.count)
    }

    @Test func everyCardIsWhole() {
        for card in sets.flatMap(\.cards) {
            switch card.kind {
            case .multipleChoice: #expect(card.wrong.count == 3, "\(card)")
            case .thisOrThat: #expect(card.wrong.count == 1, "\(card)")
            case .trueFalse: #expect(["true", "false"].contains(card.answer) && card.wrong.isEmpty, "\(card)")
            case .flashcard: Issue.record("Starter sets have no flashcards: \(card)")
            }
            let answers = [card.answer] + card.wrong
            let texts = [card.prompt] + answers
            #expect(texts.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }, "\(card)")
            #expect(Set(answers.map { $0.lowercased() }).count == answers.count, "\(card)")
        }
    }

    @Test func matchesTheAppendix() throws {
        let spec = try String(contentsOf: Self.repo.appendingPathComponent("engineering-spec.md"), encoding: .utf8)
        let appendix = try Appendix.parse(spec)
        #expect(sets.map(\.name) == appendix.map(\.name))
        for (set, expected) in zip(sets, appendix) {
            #expect(set.cards.count == expected.cards.count)
            for (card, want) in zip(set.cards, expected.cards) {
                #expect(Appendix.Question(kind: card.kind, prompt: card.prompt, answer: card.answer, wrong: card.wrong) == want)
            }
        }
    }
}

/// The loader's errors. Apart from the tests above, so these still run when the shipped file is broken.
struct StarterSetsErrorTests {
    static let good = """
        [{ "id": "B1000000-0000-0000-0000-000000000000", "name": "Biology", "cover": "contours", "isStarter": true,
           "made": "2026-12-23T00:00:00Z", "cards": [{ "id": "B1000000-0000-0000-0000-000000000001",
           "kind": "thisOrThat", "prompt": "Which is usually bigger?", "answer": "A bacterium", "wrong": ["A virus"] }] }]
        """

    /// Loads `text` through a real file.
    private func load(_ text: String) throws -> [StudySet] {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
        try Data(text.utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        return try StarterSets.load(from: url)
    }

    @Test func goodFileLoads() throws {
        let set = try #require(try load(Self.good).first)
        #expect(set.made == ISO8601DateFormatter().date(from: "2026-12-23T00:00:00Z"))
        #expect(set.cards.first?.answer == "A bacterium")
    }

    @Test(arguments: [nil, URL(fileURLWithPath: "/no-such-folder/starter-sets.json")] as [URL?])
    func missingFile(url: URL?) {
        #expect { try StarterSets.load(from: url) } throws: { error in
            guard case StarterSets.LoadError.missing = error else { return false }
            return error.localizedDescription == "The starter sets are missing."
        }
    }

    @Test(arguments: [
        "", "not json", String(StarterSetsErrorTests.good.dropLast(5)), "{}",
        StarterSetsErrorTests.good.replacingOccurrences(of: "\"prompt\"", with: "\"question\""),  // a wrong field name
        StarterSetsErrorTests.good.replacingOccurrences(of: "thisOrThat", with: "essay"),         // an unknown kind
        StarterSetsErrorTests.good.replacingOccurrences(of: "[\"A virus\"]", with: "\"A virus\""),  // the wrong type
        StarterSetsErrorTests.good.replacingOccurrences(of: "2026-12-23T00:00:00Z", with: "yesterday"),
    ])
    func brokenFile(text: String) {
        #expect { try load(text) } throws: { error in
            guard case StarterSets.LoadError.broken = error else { return false }
            return error.localizedDescription == "The starter sets could not be read."
        }
    }

    // A parser that quietly skips lines would make matchesTheAppendix pass on nothing.
    @Test(arguments: ["", "## Appendix: starter sets\n### Biology\n1. **True or false:** Only one. *True*",
                      "## Appendix: starter sets\n### Biology\n1. **Essay:** Why? *Because*"])
    func appendixParserIsStrict(text: String) {
        #expect(throws: Appendix.Unreadable.self) { try Appendix.parse(text) }
    }
}

/// Reads the questions out of the spec, as they should be in the file.
enum Appendix {
    struct Question: Equatable { var kind: CardKind; var prompt, answer: String; var wrong: [String] }
    struct Section { var name: String; var cards: [Question] = [] }
    struct Unreadable: Error { var why: String }

    static func parse(_ spec: String) throws -> [Section] {
        let kinds: [String: CardKind] = ["This or that": .thisOrThat, "True or false": .trueFalse, "Multiple choice": .multipleChoice]
        // 3. **Multiple choice:** The question? *Right*, wrong, wrong, wrong
        let question = #/(\d+)\. \*\*(.+?):\*\* (.+) \*(.+)\*(?:, (.+))?/#
        let lines = spec.split(whereSeparator: \.isNewline).map(String.init)
        guard let start = lines.firstIndex(of: "## Appendix: starter sets") else { throw Unreadable(why: "no appendix") }

        var sets: [Section] = []
        for line in lines[(start + 1)...] {
            if line.hasPrefix("### ") {
                sets.append(Section(name: String(line.dropFirst(4))))
            } else if !sets.isEmpty {  // before the first set there is only the introduction
                guard let match = line.wholeMatch(of: question), let kind = kinds[String(match.2)],
                      Int(match.1) == sets[sets.count - 1].cards.count + 1 else { throw Unreadable(why: line) }
                let answer = String(match.4)
                sets[sets.count - 1].cards.append(Question(
                    kind: kind, prompt: String(match.3),
                    answer: kind == .trueFalse ? answer.lowercased() : capitalized(answer),  // 4.3 stores "true" and "false"
                    wrong: match.5.map { $0.split(separator: ", ").map { capitalized(String($0)) } } ?? []))
            }
        }
        guard sets.map(\.cards.count) == [15, 15, 15, 15, 15] else { throw Unreadable(why: "not 5 x 15: \(sets.map(\.cards.count))") }
        return sets
    }

    /// Only the first letter, so "carbon dioxide" is "Carbon dioxide".
    private static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
}
