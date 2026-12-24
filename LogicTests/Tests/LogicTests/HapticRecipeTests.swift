import Testing
@testable import Logic

struct HapticRecipeTests {
    private func strength(_ inARow: Int) -> Double { HapticRecipe.right(inARow: inARow).reduce(0) { $0 + $1.strength } }

    @Test func rightBuildsUpToTheFinaleAndStartsAgain() {
        for n in 2...5 { #expect(strength(n) > strength(n - 1)) }
        #expect(HapticRecipe.right(inARow: 6) == HapticRecipe.right(inARow: 1))
        #expect(HapticRecipe.right(inARow: 10) == HapticRecipe.right(inARow: 5))
        #expect(HapticRecipe.right(inARow: 0) == HapticRecipe.right(inARow: 1))
    }

    @Test func theFinaleRollsUpToOneHitAndLandsSoftly() {
        let settings = HapticSettings()
        let finale = HapticRecipe.right(inARow: 5)
        let roll = finale.filter { $0.start < settings.hitTime }
        #expect(roll.count == settings.rollCount)
        #expect(zip(roll, roll.dropFirst()).allSatisfy { $0.strength < $1.strength && $0.start < $1.start })
        let hit = finale.max { $0.strength < $1.strength }
        #expect(hit?.start == settings.hitTime)
        #expect(finale.filter { $0.start >= settings.hitTime && $0 != hit }.allSatisfy { $0.strength < 0.5 })
    }

    @Test func oneToFourAreShortTapsAndWrongIsOneSoftBuzz() {
        for n in 1...4 { #expect(HapticRecipe.right(inARow: n).allSatisfy { $0.length == 0 }) }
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
