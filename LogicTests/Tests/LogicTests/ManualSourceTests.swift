import Foundation
import Testing
@testable import Logic

@MainActor
struct ManualSourceTests {
    private final class Clock { var time = 50.0 }
    private let clock = Clock()
    private let source: ManualSource
    private final class Heard {
        var events: [GestureEvent] = []
        var gestures: [Gesture] { events.map(\.gesture) }
    }
    private let heard = Heard()

    init() {
        source = ManualSource { [clock] in clock.time }
        source.onMovement = { [heard] in heard.events.append($0) }
        source.setUp(for: .multipleChoice, question: UUID())
    }

    private func frames(_ seconds: Double) {
        for _ in 0..<Int(seconds * 60) { clock.time += 1.0 / 60; source.frame() }
    }
    private func drag(dx: Double = 0, dy: Double = 0) { source.drag(dx: dx, dy: dy, headWidth: 360, at: clock.time) }
    private func letGo() { source.letGo(at: clock.time) }

    @Test func aStillFingerIsAHoldBecauseFramesKeepComing() {
        drag(dx: 120)
        frames(0.4)
        #expect(heard.gestures == [])
        frames(0.2)
        #expect(heard.gestures == [.turnRight])
        letGo(); frames(1)
        #expect(heard.gestures == [.turnRight])
    }

    @Test func aFlickBetweenTwoFramesIsNotLost() {
        drag(); drag(dy: 120); letGo()
        #expect(heard.gestures == [.nod])
        #expect(source.angles == (0, 0, 0) && !source.touching)
    }

    @Test func aCancelledDragNeverAnswersAndTheNextOneDoes() {
        drag(dy: 120); frames(0.2); source.cancel(); frames(1)
        #expect(heard.gestures == [])
        #expect(source.angles == (0, 0, 0) && !source.touching)
        drag(dy: 120); frames(0.2); letGo()
        #expect(heard.gestures == [.nod])
    }

    @Test func halfAShakeThatWasCancelledIsForgotten() {
        source.setUp(for: .trueFalse, question: UUID())
        drag(dx: -120); source.cancel()
        drag(dx: 120); letGo()
        #expect(heard.gestures == [])
    }

    @Test func sidewaysLeansOnlyInThisOrThat() {
        drag(dx: 120)
        #expect(source.angles.yaw > 0 && source.angles.roll == 0)
        source.cancel()
        source.setUp(for: .thisOrThat, question: UUID())
        drag(dx: 120)
        #expect(source.angles.yaw == 0 && source.angles.roll > 0)
        letGo()
        #expect(heard.gestures == [.leanRight])
    }

    // MARK: Drags in points, as a thumb makes them

    /// Moves through these points, 0.2 s to each, with a frame after every step like the app.
    private func thumb(_ points: (Double, Double)...) {
        var from = (0.0, 0.0)
        for to in points { thumb(from: from, to: to); from = to }
    }
    private func thumb(from: (Double, Double), to: (Double, Double)) {
        for step in 1...12 {
            let part = Double(step) / 12
            drag(dx: from.0 + (to.0 - from.0) * part, dy: from.1 + (to.1 - from.1) * part)
            frames(1.0 / 60)
        }
    }

    @Test(arguments: [
        (CardKind.multipleChoice, 65.0, 250.0, Gesture.nod), (.multipleChoice, -65, 250, .nod), (.multipleChoice, 40, 100, .nod),
        (.trueFalse, 65, 250, .nod), (.thisOrThat, 47, 250, nil),
        (.multipleChoice, 59.9, 100, .nod), (.multipleChoice, 120, 199, .turnRight),  // just under and over 0.6 of down
        (.multipleChoice, 70, -150, nil), (.trueFalse, 70, -150, nil), (.thisOrThat, 70, -150, nil),  // up is nothing
        (.multipleChoice, 120, -199, .turnRight), (.thisOrThat, 120, -199, .leanRight),  // just over 0.6 of up
        (.multipleChoice, 120, 60, .turnRight), (.thisOrThat, 120, 60, .leanRight),
    ] as [(CardKind, Double, Double, Gesture?)])
    func slantedDrag(kind: CardKind, dx: Double, dy: Double, expected: Gesture?) {
        source.setUp(for: kind, question: UUID())
        thumb((dx, dy)); letGo(); frames(1)
        #expect(heard.gestures == (expected.map { [$0] } ?? []))
    }

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat], [38.0, 100, 250])
    func slantedDownAndHeldIsAlwaysRepeat(kind: CardKind, dy: Double) {
        source.setUp(for: kind, question: UUID())
        thumb((dy * 0.4, dy)); frames(0.6); letGo(); frames(1)
        #expect(heard.gestures == [.headDown])
    }

    @Test func theDrawnHeadKeepsBothDirections() {
        drag(dx: 65, dy: 250)
        #expect(source.angles.pitch > 0 && source.angles.yaw > 0)
    }

    @Test func quickDownAndBackWithASloppyEnd() {
        thumb((10, 120), (15, 10)); letGo()
        #expect(heard.gestures == [.nod])
    }

    @Test func downAndBackThenRestingOrSlidingAwayIsNotANod() {
        thumb((0, 120), (0, 0)); frames(1); letGo()
        thumb((0, 120), (0, 0), (40, 0)); letGo()
        #expect(heard.gestures == [])
    }

    /// Moves through these points and lets go.
    private func letGo(after points: [(Double, Double)], kind: CardKind) -> [Gesture] {
        source.setUp(for: kind, question: UUID())
        var from = (0.0, 0.0)
        for to in points { thumb(from: from, to: to); from = to }
        letGo()
        return heard.gestures
    }

    @Test(arguments: [
        [(-110, 10), (-20, 38), (-3, 8)], [(-110, 10), (-10, 30)], [(-110, 10), (18, 32)],
        [(-50, 40), (50, 90)], [(-60, 30), (40, 70)],
    ] as [[(Double, Double)]])
    func trueFalseToASideFirstIsNeverYes(points: [(Double, Double)]) {
        #expect(letGo(after: points, kind: .trueFalse) == [])
    }

    @Test(arguments: [1.0, -1])
    func multipleChoiceToASideAndBackLowIsNothing(side: Double) {
        #expect(letGo(after: [(110 * side, 10), (20 * side, 38), (3 * side, 8)], kind: .multipleChoice) == [])
    }

    @Test(arguments: [CardKind.multipleChoice, .trueFalse], [[(0, 120)], [(0, 120), (0, 0)]] as [[(Double, Double)]])
    func straightDownAndDownAndBackAreYes(kind: CardKind, points: [(Double, Double)]) {
        #expect(letGo(after: points, kind: kind) == [.nod])
    }

    @Test func sixQuickSwipesAreSixAnswers() {
        for _ in 0..<6 { drag(); frames(0.05); drag(dx: 120); frames(0.05); letGo(); frames(0.05) }
        #expect(heard.gestures == Array(repeating: .turnRight, count: 6))
    }

    // MARK: A busy app gets the touches late, all at once, each with its own time

    /// The finger of testQuickDownAndBack: down to `dy` in 0.15 s, back in 0.15 s, lifted at 0.35 s.
    private func lateDownAndBack(dy: Double, landed: Double) {
        for step in 0...18 {
            let part = Double(step) / 9
            source.drag(dx: 0, dy: dy * min(part, 2 - part), headWidth: 360, at: landed + 0.15 * part)
        }
        source.letGo(at: landed + 0.35)
    }

    @Test(arguments: [0.5, 1.5, 5])
    func aQuickNodDuringAStallIsStillANod(stall: Double) {
        let landed = clock.time
        clock.time += stall
        lateDownAndBack(dy: 120, landed: landed); frames(1)
        #expect(heard.gestures == [.nod])
    }

    @Test func moreThanASecondDuringAStallIsStillNothing() {
        let landed = clock.time
        clock.time += 3
        for (time, dy) in [(0.0, 0.0), (0.1, 40), (0.25, 10), (0.4, 40), (0.6, 10), (0.8, 40), (1.0, 10), (1.2, 0)] {
            source.drag(dx: 0, dy: dy, headWidth: 360, at: landed + time)
        }
        source.letGo(at: landed + 1.3)
        #expect(heard.gestures == [])
    }

    @Test func aFrameBeforeTheLateTouchesDoesNotTurnTimeBack() {
        let landed = clock.time
        drag()
        clock.time += 0.5; source.frame()
        lateDownAndBack(dy: 120, landed: landed)
        #expect(heard.events.map(\.gesture) == [.nod])
        #expect(heard.events.allSatisfy { $0.end >= $0.start && $0.end >= landed + 0.5 })
    }

    // MARK: The card type

    @Test func aMovementCarriesTheIdOfTheQuestion() {
        let question = UUID()
        source.setUp(for: .trueFalse, question: question)
        drag(dy: 120); letGo()
        #expect(heard.events.map(\.question) == [question])
    }

    @Test func aNewCardTypeDuringADragForgetsThatFinger() {
        thumb((0, 120))
        source.setUp(for: .trueFalse, question: UUID())
        frames(1); thumb((-120, 0)); frames(1); letGo()
        #expect(heard.gestures == [])
        thumb((0, 120)); letGo()
        #expect(heard.gestures == [.nod])
    }

    @Test func eachSetUpIsANewQuestion() {
        for _ in 0..<2 { thumb((0, 120)); letGo() }
        source.setUp(for: .multipleChoice, question: UUID())
        thumb((0, 120)); letGo()
        let questions = heard.events.map(\.question)
        #expect(questions.count == 3 && questions[0] == questions[1] && questions[1] != questions[2])
    }

    @Test func cancelKeepsTheSettings() {
        var settings = DetectorSettings()
        settings.turnLimit = 0.1
        let source = ManualSource(settings: settings) { [clock] in clock.time }
        source.onMovement = { [heard] in heard.events.append($0) }
        source.setUp(for: .multipleChoice, question: UUID())
        source.drag(dx: 20, dy: 0, headWidth: 360, at: clock.time); source.cancel()
        source.drag(dx: 20, dy: 0, headWidth: 360, at: clock.time); source.letGo(at: clock.time)
        #expect(heard.gestures == [.turnRight])
    }
}
