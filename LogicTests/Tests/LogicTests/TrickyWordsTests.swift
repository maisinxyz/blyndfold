import Foundation
import Testing
@testable import Logic

struct TrickyWordsTests {
    @Test func noTextIsThereTwice() {
        let texts = TrickyWords.groups.flatMap(\.texts)
        #expect(Set(texts).count == texts.count)
    }

    @Test func everySingleWordCanBeSaidInEveryWay() {
        #expect(TrickyWords.oneWord.allSatisfy { ShortWay.fits($0, PhononSettings()) })
    }

    @Test func everyLetterIsHeardByItsName() throws {
        let names = SpellingSettings().names
        #expect(TrickyWords.letters.joined() == "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for group in TrickyWords.letters {
            #expect(try Spelling.forVoice(group) == group.map { try #require(names[$0]) }.joined(separator: " "))
        }
    }

    @Test func theTextsAreSpelledOrLeftAsTheirGroupSays() {
        #expect(TrickyWords.spelled.allSatisfy { Spelling.forVoice($0) != $0 })
        #expect(TrickyWords.asWritten.allSatisfy { Spelling.forVoice($0) == $0 })
    }

    @Test func theStarterSetTextsAreWrittenAsInTheSets() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../My App.swiftpm/Resources/starter-sets.json")
        let cards = try #require(StarterSets.load(from: file) as [StudySet]?).flatMap(\.cards)
        let texts = Set(cards.flatMap { [$0.prompt, $0.answer] + $0.wrong })
        #expect(TrickyWords.starterSets.filter { !texts.contains($0) } == [])
    }
}
