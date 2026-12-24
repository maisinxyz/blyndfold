import Testing
@testable import Logic

struct RightStepTests {
    @Test(arguments: [(1, 1), (2, 2), (3, 3), (4, 4), (5, 5), (6, 1), (9, 4), (10, 5), (11, 1), (0, 1), (-3, 1)])
    func everyFiveInARowGetAFinale(inARow: Int, step: Int) {
        #expect(RightStep.step(inARow: inARow) == step)
        #expect(Sound.right(inARow: inARow).file == "right-\(step)")
    }
}
