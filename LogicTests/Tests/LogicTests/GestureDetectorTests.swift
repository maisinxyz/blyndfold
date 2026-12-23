import Foundation
import Testing
@testable import Logic

/// Plays a finger at 60 frames a second. Like the real source, it sends a sample every frame, also when the finger is still.
private struct Finger {
    var detector: GestureDetector
    var time = 100.0
    var at = (pitch: 0.0, yaw: 0.0, roll: 0.0)
    var events: [GestureEvent] = []
    var gestures: [Gesture] { events.map(\.gesture) }

    init(_ counting: Set<Gesture>) { detector = GestureDetector(counting: counting, question: UUID()) }

    mutating func send(touching: Bool = true) {
        time += 1.0 / 60
        let sample = HeadSample(time: time, pitch: at.pitch, yaw: at.yaw, roll: at.roll)
        if let event = detector.add(sample, touching: touching) { events.append(event) }
    }
    mutating func move(pitch: Double = 0, yaw: Double = 0, roll: Double = 0, seconds: Double = 0.2) {
        let from = at, frames = max(1, Int((seconds * 60).rounded()))
        for frame in 1...frames {
            let part = Double(frame) / Double(frames)
            at = (from.pitch + (pitch - from.pitch) * part, from.yaw + (yaw - from.yaw) * part, from.roll + (roll - from.roll) * part)
            send()
        }
    }
    mutating func hold(_ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { send() } }
    mutating func letGo() { at = (0, 0, 0); send(touching: false) }
    mutating func wait(_ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { send(touching: false) } }
}

struct GestureDetectorTests {
    // What counts for each card type (checked in CardKindTests).
    static let multipleChoice = CardKind.multipleChoice.counting
    static let trueFalse = CardKind.trueFalse.counting
    static let thisOrThat = CardKind.thisOrThat.counting
    static let all: Set<Gesture> = [.nod, .shake, .leanLeft, .leanRight, .turnRight, .turnLeft, .headDown]
    let s = DetectorSettings()

    // MARK: The drag table, row by row

    @Test(arguments: [(multipleChoice, [Gesture.nod]), (trueFalse, [.nod]), (thisOrThat, [])])
    func downAndLetGo(counting: Set<Gesture>, expected: [Gesture]) {
        var finger = Finger(counting)
        finger.move(pitch: 0.4); finger.letGo(); finger.wait(1)
        #expect(finger.gestures == expected)
    }

    @Test(arguments: [multipleChoice, trueFalse, thisOrThat])
    func downAndHeldIsHeadDownOnceAndNoNod(counting: Set<Gesture>) {
        var finger = Finger(counting)
        finger.move(pitch: 0.45); finger.hold(3); finger.letGo(); finger.wait(1)
        #expect(finger.gestures == [.headDown])
    }

    @Test(arguments: [(0.6, [Gesture.turnRight]), (-0.6, [.turnLeft])])
    func multipleChoiceSideways(yaw: Double, expected: [Gesture]) {
        var short = Finger(Self.multipleChoice)
        short.move(yaw: yaw); short.letGo(); short.wait(1)
        #expect(short.gestures == expected)
        var held = Finger(Self.multipleChoice)
        held.move(yaw: yaw); held.hold(0.6)
        #expect(held.gestures == expected)  // before letting go
        held.hold(2); held.letGo(); held.wait(1)
        #expect(held.gestures == expected)
    }

    @Test(arguments: [(0.4, [Gesture.leanRight]), (-0.4, [.leanLeft])])
    func thisOrThatSideways(roll: Double, expected: [Gesture]) {
        var short = Finger(Self.thisOrThat)
        short.move(roll: roll); short.letGo(); short.wait(1)
        #expect(short.gestures == expected)
        var held = Finger(Self.thisOrThat)
        held.move(roll: roll); held.hold(2); held.letGo(); held.wait(1)
        #expect(held.gestures == expected)
    }

    @Test func trueFalseOneSideCountsOnlyWhenHeldLeft() {
        for yaw in [0.6, -0.6] {
            var short = Finger(Self.trueFalse)
            short.move(yaw: yaw); short.letGo(); short.wait(1)
            #expect(short.gestures == [])
        }
        var left = Finger(Self.trueFalse)
        left.move(yaw: -0.6); left.hold(2); left.letGo()
        #expect(left.gestures == [.turnLeft])
        var right = Finger(Self.trueFalse)
        right.move(yaw: 0.6); right.hold(2); right.letGo()
        #expect(right.gestures == [])
    }

    // MARK: Shake

    @Test(arguments: [1.0, -1])
    func leftAndRightIsOneShake(side: Double) {
        var finger = Finger(Self.all)
        for _ in 0..<3 { finger.move(yaw: 0.5 * side); finger.move(yaw: -0.5 * side) }
        finger.hold(1)  // a shake that ends held on one side is not a turn
        finger.letGo(); finger.wait(1)
        #expect(finger.gestures == [.shake])
    }

    @Test(arguments: [20.0, 35, 52, -20, -35, -52], [0.03, 0.2, 2])
    func oneSideIsNeverAShake(degrees: Double, seconds: Double) {
        for counting in [Self.trueFalse, Self.all, [.shake]] {
            var finger = Finger(counting)
            finger.move(yaw: degrees * .pi / 180, seconds: seconds); finger.letGo(); finger.wait(1)
            #expect(!finger.gestures.contains(.shake))
        }
    }

    @Test func twoDragsToOppositeSidesAreNotAShake() {
        var finger = Finger(Self.trueFalse)
        finger.move(yaw: 0.6); finger.letGo(); finger.move(yaw: -0.6); finger.letGo()
        #expect(finger.gestures == [])
    }

    @Test func whereShakeDoesNotCountTheLastSideIsATurn() {
        var finger = Finger(Self.multipleChoice)
        finger.move(yaw: -0.6); finger.move(yaw: 0.6); finger.letGo()
        #expect(finger.gestures == [.turnRight])
    }

    // MARK: Down and back in one drag

    @Test(arguments: [(multipleChoice, [Gesture.nod]), (trueFalse, [.nod]), (thisOrThat, [])])
    func quickDownAndBackIsANodOnLettingGo(counting: Set<Gesture>, expected: [Gesture]) {
        var finger = Finger(counting)
        finger.move(pitch: 0.4); finger.move()
        #expect(finger.gestures == [])  // not before the finger lets go
        finger.letGo(); finger.wait(1)
        #expect(finger.gestures == expected)
    }

    // Down in one frame, so the time runs from there. Resting in the middle uses it up.
    @Test(arguments: [(-0.05, [Gesture.nod]), (0.05, [])])
    func downAndBackTime(extra: Double, expected: [Gesture]) {
        var finger = Finger(Self.multipleChoice)
        finger.move(pitch: 0.3, seconds: 0.01); finger.move(seconds: 0.2)
        finger.hold(s.nodReturnTime + extra - 0.2); finger.letGo()
        #expect(finger.gestures == expected)
    }

    @Test(arguments: [(-0.001, [Gesture.nod]), (0.001, [])])
    func howFarBackIsEnough(extra: Double, expected: [Gesture]) {
        var finger = Finger(Self.multipleChoice)
        finger.move(pitch: 0.3); finger.move(pitch: 0.3 * s.nodReturnShare + extra); finger.letGo()
        #expect(finger.gestures == expected)
    }

    @Test(arguments: [(-0.001, [Gesture.nod]), (0.001, [])])
    func downAndBackMustEndNearTheMiddleSidewaysToo(extra: Double, expected: [Gesture]) {
        for side in [1.0, -1] {
            var finger = Finger(Self.multipleChoice)
            finger.move(pitch: 0.4); finger.move(); finger.move(yaw: side * (s.nodSideRange + extra)); finger.letGo()
            #expect(finger.gestures == expected)
        }
    }

    @Test func downAndBackUnderTheNodLimitIsNothing() {
        var finger = Finger(Self.multipleChoice)
        finger.move(pitch: s.nodLimit - 0.001); finger.move(); finger.letGo()
        #expect(finger.gestures == [])
    }

    @Test(arguments: [multipleChoice, trueFalse, thisOrThat])
    func backUpAfterAHoldIsNotANod(counting: Set<Gesture>) {
        var finger = Finger(counting)
        finger.move(pitch: 0.45); finger.hold(0.6); finger.move(); finger.hold(1); finger.letGo(); finger.wait(1)
        #expect(finger.gestures == [.headDown])
    }

    @Test func shakeComesBeforeAQuickDownAndBack() {
        var finger = Finger(Self.trueFalse)
        finger.move(pitch: 0.4); finger.move(); finger.move(yaw: 0.5); finger.move(yaw: -0.5); finger.move(); finger.letGo()
        #expect(finger.gestures == [.shake])
    }

    @Test(arguments: [(multipleChoice, [Gesture.turnRight]), (trueFalse, [])])
    func quickDownAndBackThatEndsSidewaysIsNotANod(counting: Set<Gesture>, expected: [Gesture]) {
        var finger = Finger(counting)
        finger.move(pitch: 0.4); finger.move(); finger.move(yaw: 0.6); finger.letGo()
        #expect(finger.gestures == expected)
    }

    // MARK: Not a movement

    @Test func backToTheMiddleBeforeLettingGoIsNothing() {
        for counting in [Self.multipleChoice, Self.thisOrThat] {
            var finger = Finger(counting)
            finger.move(yaw: 0.6, roll: 0); finger.move(); finger.letGo()
            finger.move(roll: 0.4); finger.move(); finger.letGo(); finger.wait(1)
            #expect(finger.gestures == [])
        }
    }

    @Test func whatDoesNotCountIsIgnored() {
        var finger = Finger([])
        finger.move(pitch: 0.4); finger.letGo()
        finger.move(pitch: 0.4); finger.hold(1); finger.letGo()
        finger.move(yaw: 0.6); finger.move(yaw: -0.6); finger.hold(1); finger.letGo()
        finger.move(roll: 0.4); finger.hold(1); finger.letGo()
        #expect(finger.gestures == [])
    }

    @Test func draggingUpIsNothing() {
        var finger = Finger(Self.all)
        finger.move(pitch: -0.5); finger.hold(1); finger.letGo()
        #expect(finger.gestures == [])
    }

    // MARK: Just under and just over each limit

    @Test func limitsOnLettingGo() {
        func result(_ counting: Set<Gesture>, pitch: Double = 0, yaw: Double = 0, roll: Double = 0) -> [Gesture] {
            var finger = Finger(counting)
            finger.move(pitch: pitch, yaw: yaw, roll: roll); finger.letGo()
            return finger.gestures
        }
        let bit = 0.001
        #expect(result([.nod], pitch: s.nodLimit - bit) == [])
        #expect(result([.nod], pitch: s.nodLimit + bit) == [.nod])
        #expect(result([.turnRight], yaw: s.turnLimit - bit) == [])
        #expect(result([.turnRight], yaw: s.turnLimit + bit) == [.turnRight])
        #expect(result([.turnLeft], yaw: -s.turnLimit + bit) == [])
        #expect(result([.turnLeft], yaw: -s.turnLimit - bit) == [.turnLeft])
        #expect(result([.leanRight], roll: s.leanLimit - bit) == [])
        #expect(result([.leanRight], roll: s.leanLimit + bit) == [.leanRight])
        #expect(result([.leanLeft], roll: -s.leanLimit + bit) == [])
        #expect(result([.leanLeft], roll: -s.leanLimit - bit) == [.leanLeft])
    }

    @Test(arguments: [(-0.001, [Gesture]()), (0.001, [.shake])])
    func shakeLimitOnTheSmallerSide(extra: Double, expected: [Gesture]) {
        var finger = Finger(Self.trueFalse)
        finger.move(yaw: 0.6); finger.move(yaw: -s.shakeSwing - extra); finger.letGo()
        #expect(finger.gestures == expected)
    }

    @Test func holdLimits() {
        func held(_ counting: Set<Gesture>, pitch: Double = 0, yaw: Double = 0) -> [Gesture] {
            var finger = Finger(counting)
            finger.move(pitch: pitch, yaw: yaw); finger.hold(1)
            return finger.gestures
        }
        #expect(held([.headDown], pitch: s.nodLimit - 0.001) == [])
        #expect(held([.nod, .headDown], pitch: s.nodLimit + 0.001) == [.headDown])
        #expect(held([.turnRight], yaw: s.turnLimit - 0.001) == [])
        #expect(held([.turnRight], yaw: s.turnLimit + 0.001) == [.turnRight])
    }

    // MARK: Holds

    @Test func holdTime() {
        var finger = Finger(Self.multipleChoice)
        finger.move(pitch: 0.45, seconds: 0.01)  // one frame, so the hold starts here
        finger.hold(s.holdTime - 0.05)
        #expect(finger.gestures == [])
        finger.hold(0.1)
        #expect(finger.gestures == [.headDown])
    }

    @Test func letGoJustBeforeTheHoldTimeIsANod() {
        var finger = Finger(Self.multipleChoice)
        finger.move(pitch: 0.45, seconds: 0.01); finger.hold(s.holdTime - 0.05); finger.letGo(); finger.wait(1)
        #expect(finger.gestures == [.nod])
    }

    @Test(arguments: [(0.9, [Gesture.turnRight]), (1.1, [])])
    func stillMeansSlowerThanTheLimit(times: Double, expected: [Gesture]) {
        var finger = Finger(Self.multipleChoice)
        finger.move(yaw: 0.45, seconds: 0.1)
        finger.move(yaw: 0.45 + s.stillSpeed * times, seconds: 1)
        #expect(finger.gestures == expected)
    }

    @Test func aTremblingFingerStillHolds() {
        var finger = Finger(Self.multipleChoice)
        finger.move(yaw: 0.6)
        // One point on a 360 point head is 0.008 rad: more than 0.3 rad/s from one frame to the next.
        for frame in 0..<40 { finger.at.yaw = frame.isMultiple(of: 2) ? 0.6 : 0.608; finger.send() }
        #expect(finger.gestures == [.turnRight])
    }

    @Test(arguments: [(-0.01, [Gesture.turnRight]), (0.01, [])])
    func aStallStartsTheHoldTimeAgain(extra: Double, expected: [Gesture]) {
        var finger = Finger(Self.multipleChoice)
        finger.move(yaw: 0.6, seconds: 0.01)
        finger.hold(0.3)
        finger.time += s.longestGap + extra - 1.0 / 60  // the next sample adds the last frame itself
        finger.send()
        #expect(finger.gestures == expected)
        finger.hold(0.6)
        #expect(finger.gestures == [.turnRight])  // held on after the stall, it still counts
    }

    @Test(arguments: [(0.001, [Gesture.turnRight]), (-0.001, [.turnRight, .turnRight])])
    func afterAHoldTheHeadMustComeBackToRest(extra: Double, expected: [Gesture]) {
        var finger = Finger(Self.multipleChoice)
        finger.move(yaw: 0.6); finger.hold(1)
        finger.move(yaw: s.restRange + extra); finger.move(yaw: 0.6); finger.hold(1)
        #expect(finger.gestures == expected)
    }

    // MARK: After a movement

    @Test func sixQuickSwipesAreSixAnswers() {
        var finger = Finger(Self.multipleChoice)
        for _ in 0..<6 { finger.move(yaw: 0.6, seconds: 0.08); finger.letGo() }
        #expect(finger.gestures == Array(repeating: .turnRight, count: 6))
    }

    @Test func theReturnToTheMiddleNeverAnswers() {
        var finger = Finger(Self.all)
        finger.move(pitch: 0.4); finger.letGo()
        // Even a return drawn out for two seconds, and swinging over to the other side.
        for frame in 0..<120 {
            finger.at = (0.4 * cos(Double(frame) / 10), 0.6 * cos(Double(frame) / 10), 0)
            finger.send(touching: false)
        }
        #expect(finger.gestures == [.nod])
    }

    // MARK: What the event says

    @Test func eventForATouch() throws {
        var finger = Finger(Self.multipleChoice)
        let question = finger.detector.question
        finger.move(pitch: 0.4); finger.letGo()
        let event = try #require(finger.events.first)
        #expect(event.confidence == 1 && event.fromTouch)
        #expect(event.question == question)
        #expect(abs(event.end - event.start - 0.2) < 0.001 && event.end == finger.time)
    }

    @Test func whenTheQuestionChangesThatFingerIsDeadUntilItLifts() {
        var finger = Finger(Self.multipleChoice)
        finger.move(pitch: 0.4); finger.detector.question = UUID()
        finger.hold(1); finger.move(); finger.move(yaw: 0.6); finger.hold(1); finger.letGo()
        #expect(finger.gestures == [])
        finger.move(yaw: 0.6); finger.letGo()
        #expect(finger.gestures == [.turnRight])
    }

    // Previous is a hold that brings another question while the finger is still down.
    @Test func whenAHoldChangesTheQuestionThatFingerIsDeadToo() {
        var finger = Finger(Self.multipleChoice)
        finger.move(yaw: -0.6); finger.hold(1); finger.detector.question = UUID()
        finger.move(); finger.move(yaw: -0.6); finger.hold(1); finger.letGo()
        #expect(finger.gestures == [.turnLeft])
    }
}
