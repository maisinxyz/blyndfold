import Testing
@testable import Logic

struct CardKindTests {
    // The table in engineering-spec 3.2, written out again on purpose.
    @Test(arguments: [
        (CardKind.multipleChoice, [.nod, .turnRight, .turnLeft, .headDown], .turn),
        (.trueFalse, [.nod, .shake, .headDown], .turn),
        (.thisOrThat, [.leanLeft, .leanRight, .headDown], .lean),
        (.flashcard, [.headDown], .turn),
    ] as [(CardKind, Set<Gesture>, Sideways)])
    func whatCounts(kind: CardKind, counting: Set<Gesture>, sideways: Sideways) {
        #expect(kind.counting == counting)
        #expect(kind.sideways == sideways)
    }

    @Test(arguments: [(Gesture.nod, "Yes"), (.shake, "No"), (.leanLeft, "Lean left"), (.leanRight, "Lean right"),
                      (.turnRight, "Next"), (.turnLeft, "Previous"), (.headDown, "Repeat")])
    func labels(gesture: Gesture, label: String) {
        #expect(gesture.label == label)
    }
}
