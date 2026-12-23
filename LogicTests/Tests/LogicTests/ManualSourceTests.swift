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
        source.setUp(for: .multipleChoice)
    }

    private func frames(_ seconds: Double) {
        for _ in 0..<Int(seconds * 60) { clock.time += 1.0 / 60; source.frame() }
    }
    private func drag(dx: Double = 0, dy: Double = 0) { source.drag(dx: dx, dy: dy, headWidth: 360) }

    @Test func aStillFingerIsAHoldBecauseFramesKeepComing() {
        drag(dx: 120)
        frames(0.4)
        #expect(heard.gestures == [])
        frames(0.2)
        #expect(heard.gestures == [.turnRight])
        source.letGo(); frames(1)
        #expect(heard.gestures == [.turnRight])
    }

    @Test func aFlickBetweenTwoFramesIsNotLost() {
        drag(); drag(dy: 120); source.letGo()
        #expect(heard.gestures == [.nod])
        #expect(source.angles == (0, 0, 0) && !source.touching)
    }

    @Test func aCancelledDragNeverAnswersAndTheNextOneDoes() {
        drag(dy: 120); frames(0.2); source.cancel(); frames(1)
        #expect(heard.gestures == [])
        #expect(source.angles == (0, 0, 0) && !source.touching)
        drag(dy: 120); frames(0.2); source.letGo()
        #expect(heard.gestures == [.nod])
    }

    @Test func halfAShakeThatWasCancelledIsForgotten() {
        source.setUp(for: .trueFalse)
        drag(dx: -120); source.cancel()
        drag(dx: 120); source.letGo()
        #expect(heard.gestures == [])
    }

    @Test func sidewaysLeansOnlyInThisOrThat() {
        drag(dx: 120)
        #expect(source.angles.yaw > 0 && source.angles.roll == 0)
        source.cancel()
        source.setUp(for: .thisOrThat)
        drag(dx: 120)
        #expect(source.angles.yaw == 0 && source.angles.roll > 0)
        source.letGo()
        #expect(heard.gestures == [.leanRight])
    }

    // MARK: Drags in points, as a thumb makes them

    /// Moves through these points, 0.2 s to each, with a frame after every step like the app.
    private func thumb(_ points: (Double, Double)...) {
        var from = (0.0, 0.0)
        for to in points {
            for step in 1...12 {
                let part = Double(step) / 12
                drag(dx: from.0 + (to.0 - from.0) * part, dy: from.1 + (to.1 - from.1) * part)
                frames(1.0 / 60)
            }
            from = to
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
        source.setUp(for: kind)
        thumb((dx, dy)); source.letGo(); frames(1)
        #expect(heard.gestures == (expected.map { [$0] } ?? []))
    }

    @Test(arguments: [CardKind.multipleChoice, .trueFalse, .thisOrThat], [38.0, 100, 250])
    func slantedDownAndHeldIsAlwaysRepeat(kind: CardKind, dy: Double) {
        source.setUp(for: kind)
        thumb((dy * 0.4, dy)); frames(0.6); source.letGo(); frames(1)
        #expect(heard.gestures == [.headDown])
    }

    @Test func theDrawnHeadKeepsBothDirections() {
        drag(dx: 65, dy: 250)
        #expect(source.angles.pitch > 0 && source.angles.yaw > 0)
    }

    @Test func quickDownAndBackWithASloppyEnd() {
        thumb((10, 120), (15, 10)); source.letGo()
        #expect(heard.gestures == [.nod])
    }

    @Test func downAndBackThenRestingOrSlidingAwayIsNotANod() {
        thumb((0, 120), (0, 0)); frames(1); source.letGo()
        thumb((0, 120), (0, 0), (40, 0)); source.letGo()
        #expect(heard.gestures == [])
    }

    @Test func sixQuickSwipesAreSixAnswers() {
        for _ in 0..<6 { drag(); frames(0.05); drag(dx: 120); frames(0.05); source.letGo(); frames(0.05) }
        #expect(heard.gestures == Array(repeating: .turnRight, count: 6))
    }

    // MARK: The card type

    @Test func aNewCardTypeDuringADragForgetsThatFinger() {
        thumb((0, 120))
        source.setUp(for: .trueFalse)
        frames(1); thumb((-120, 0)); frames(1); source.letGo()
        #expect(heard.gestures == [])
        thumb((0, 120)); source.letGo()
        #expect(heard.gestures == [.nod])
    }

    @Test func eachSetUpIsANewQuestion() {
        for _ in 0..<2 { thumb((0, 120)); source.letGo() }
        source.setUp(for: .multipleChoice)
        thumb((0, 120)); source.letGo()
        let questions = heard.events.map(\.question)
        #expect(questions.count == 3 && questions[0] == questions[1] && questions[1] != questions[2])
    }

    @Test func cancelKeepsTheSettings() {
        var settings = DetectorSettings()
        settings.turnLimit = 0.1
        let source = ManualSource(settings: settings) { [clock] in clock.time }
        source.onMovement = { [heard] in heard.events.append($0) }
        source.setUp(for: .multipleChoice)
        source.drag(dx: 20, dy: 0, headWidth: 360); source.cancel()
        source.drag(dx: 20, dy: 0, headWidth: 360); source.letGo()
        #expect(heard.gestures == [.turnRight])
    }
}
