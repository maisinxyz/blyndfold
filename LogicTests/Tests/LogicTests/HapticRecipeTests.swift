import Testing
@testable import Logic

struct HapticRecipeTests {
    private func strength(_ inARow: Int) -> Double { HapticRecipe.right(inARow: inARow).reduce(0) { $0 + $1.strength } }

    @Test func rightBuildsUpAndStopsWhereTheSoundStops() {
        for n in 2...5 { #expect(strength(n) > strength(n - 1)) }
        #expect(HapticRecipe.right(inARow: 6) == HapticRecipe.right(inARow: 5))
        #expect(HapticRecipe.right(inARow: 100) == HapticRecipe.right(inARow: 5))
        #expect(HapticRecipe.right(inARow: 0) == HapticRecipe.right(inARow: 1))
    }

    @Test func rightIsShortTapsAndWrongIsOneSoftBuzz() {
        #expect(HapticRecipe.right(inARow: 5).allSatisfy { $0.length == 0 })
        let wrong = HapticRecipe.wrong()
        #expect(wrong.count == 1 && wrong[0].length > 0)
    }

    @Test func everythingIsInTheRangeTheiPhoneTakes() {
        for event in (1...6).flatMap({ HapticRecipe.right(inARow: $0) }) + HapticRecipe.wrong() {
            #expect(event.start >= 0)
            #expect((0.0...1).contains(event.strength) && (0.0...1).contains(event.sharpness))
        }
    }
}
