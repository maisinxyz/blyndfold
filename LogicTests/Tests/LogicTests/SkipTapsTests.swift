import Foundation
import Testing
@testable import Logic

/// 15 fast taps on Skip in the Chemistry set, with the real card picker. On the Mac they gave "question 10 of 15" and 9 skipped.
/// No tap is lost: skipped cards come back as practice (engineering-spec 3.4), and skipping practice does not count again.
@MainActor
struct SkipTapsTests {
    @Test func everyTapSkipsOneCardAndPracticeTakesTheRestOfThem() throws {
        let sets = try StarterSets.load(from: StarterSetsTests.repo.appendingPathComponent("My App.swiftpm/Resources/starter-sets.json"))
        let chemistry = try #require(sets.first { $0.name == "Chemistry" })
        var sawTheMacCheck = false
        for seed in 1...200 as ClosedRange<UInt64> {
            let bench = Bench(picker: CardPicker(random: RepeatingRandom(state: seed)))
            bench.engine.start(Bench.request(chemistry.cards))
            var new = 0, practice = 0
            for tap in 1...15 {
                let before = bench.state
                bench.engine.skip()
                if before.isPractice { practice += 1 } else { new += 1 }
                #expect(bench.last.position == tap && bench.state.question != before.question)
            }
            #expect(new + practice == 15)
            #expect(bench.last.answers.count == new && bench.last.answers.allSatisfy { $0.result == .skipped })
            #expect(bench.state.phase == .question)  // 15 taps never finish it
            #expect(bench.state.number == (bench.state.isPractice ? new : new + 1) && bench.state.total == 15)
            if new == 9, bench.state.number == 10 { sawTheMacCheck = true }
            var taps = 15
            while bench.state.phase != .finished, taps < 100 { bench.engine.skip(); taps += 1 }
            #expect(bench.state.score?.skipped == 15)
        }
        #expect(sawTheMacCheck)
    }
}
