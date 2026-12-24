import Foundation
import Testing
@testable import Logic

struct VoiceTestCardTests {
    private func biology() throws -> [Card] {
        let file = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../My App.swiftpm/Resources/starter-sets.json")
        return try #require(StarterSets.load(from: file).first { $0.name == "Biology" }).cards
    }

    @Test func oneCardOfEachKindInTheWordsVinceHeard() throws {
        let cards = VoiceTestCard.oneOfEachKind(in: try biology())
        #expect(cards.map(\.turns).map { $0.map(\.text) } == [
            ["Which part of a cell releases most of the energy from food?", "the nucleus,", "mitochondria,", "or a ribosome?"],
            ["An adult human usually has 206 bones."],
            ["Which is usually bigger?", "a virus,", "or a bacterium?"],
        ])
        #expect(cards.map(\.turns).map { $0.map(\.isOption) } == [[false, true, true, true], [false], [false, true, true]])
    }

    @Test func onlyTheTwoSidesHaveTheirOwnEar() throws {
        let ears = VoiceTestCard.oneOfEachKind(in: try biology()).flatMap(\.turns).map(\.ear)
        #expect(ears == [nil, nil, nil, nil, nil, nil, .left, .right])
    }
}
