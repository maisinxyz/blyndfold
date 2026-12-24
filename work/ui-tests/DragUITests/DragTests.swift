import XCTest

/// One test per drag. Add yours here; `Drag` does the launching, screenshots and checks.
final class DragTests: Drag {
    // Held for 3 s. Every test starts at a multiple choice question.
    func testTurnDown() { drag(.down, reads: ["Repeat"], dx: 0, dy: 120) }
    func testTurnUp() { drag(.up, reads: [], dx: 0, dy: -120) }
    func testTurnLeft() { drag(.left, reads: ["Previous"], dx: -120, dy: 0) }
    func testTurnRight() { drag(.right, reads: ["Next"], dx: 120, dy: 0) }
    func testLeanLeft() { choose("thisOrThat"); drag(.leanLeft, reads: ["Lean left"], dx: -120, dy: 0) }
    func testLeanRight() { choose("thisOrThat"); drag(.leanRight, reads: ["Lean right"], dx: 120, dy: 0) }
    func testLeanDown() { choose("thisOrThat"); drag(.down, reads: ["Repeat"], dx: 0, dy: 120) }
    func testTrueFalseHeldLeft() { choose("trueFalse"); drag(.left, reads: ["Previous"], dx: -120, dy: 0) }
    func testTrueFalseHeldRight() { choose("trueFalse"); drag(.right, reads: [], dx: 120, dy: 0) }

    // Let go after 0.35 s, before a hold can count.
    func testQuickDown() { quick(reads: ["Yes"], dx: 0, dy: 120) }
    func testQuickDownAndBack() { quick(reads: ["Yes"], dx: 0, dy: 120, thenBy: .zero) }
    func testSmallNod() { quick(reads: ["Yes"], dx: 0, dy: 38) }
    func testSlantedDown() { quick(reads: ["Yes"], dx: 65, dy: 170) }
    func testSameTwice() {
        startReading()
        let a = point(0.5, 0.5).screenPoint
        play([Finger(from: a, dx: 120, dy: 0, start: 0, move: 0.15, lift: 0.3),
              Finger(from: a, dx: 120, dy: 0, start: 0.8, move: 0.15, lift: 1.1)])
        checkRest()
        checkReads(["Next", "Next"])
    }
    func testQuickRight() { quick(reads: ["Next"], dx: 120, dy: 0) }
    func testQuickLeft() { quick(reads: ["Previous"], dx: -120, dy: 0) }
    func testQuickLean() { choose("thisOrThat"); quick(reads: ["Lean right"], dx: 120, dy: 0) }
    func testQuickDownThisOrThat() { choose("thisOrThat"); quick(reads: [], dx: 0, dy: 120) }
    func testTrueFalseQuickDown() { choose("trueFalse"); quick(reads: ["Yes"], dx: 0, dy: 120) }
    func testTrueFalseOneSide() { choose("trueFalse"); quick(reads: [], dx: -120, dy: 0) }
    func testTrueFalseShake() {
        choose("trueFalse")
        quick(reads: ["No"], dx: -100, dy: 0, thenBy: CGVector(dx: 100, dy: 0))
    }

    func testLargestDiagonal() {
        // Further down is off the screen, because the head is at the bottom.
        let held = drag(.right, reads: ["Next"], from: (0.05, 0.05), dx: 255, dy: 300)
        // Right is checked by the pose; "down" by the top of the head sitting lower.
        XCTAssertGreaterThanOrEqual(picture(held).drop(from: picture(rest)), HeadPicture.dropForDown, "Did not look down")
    }

    func testQuickFlick() {
        // Nothing is held in a flick, so take pictures all through it and the spring back.
        var shots: [XCUIScreenshot] = []
        startReading()
        let timer = Timer(timeInterval: 0.1, repeats: true) { _ in shots.append(XCUIScreen.main.screenshot()) }
        RunLoop.main.add(timer, forMode: .common)
        point(0.5, 0.5).press(forDuration: 0, thenDragTo: point(0.5, 0.5).moved(150, 0),
                              withVelocity: .fast, thenHoldForDuration: 0)
        shots.append(XCUIScreen.main.screenshot())
        RunLoop.main.run(until: Date() + 0.5)
        timer.invalidate()
        let moved = shots.map { (shot: $0, part: changed(rest, $0, head.frame)) }.max { $0.part < $1.part }!
        save(moved.shot, "held")  // the picture furthest from rest
        XCTAssertGreaterThan(moved.part, 0.01, "The head never moved")
        checkRest()
        checkReads(["Next"])
    }

    func testTap() {
        startReading()
        head.tap()
        let held = during(1.0) { point(0.5, 0.5).press(forDuration: 2) }
        XCTAssertLessThan(changed(rest, held, head.frame), 0.002, "The head moved")
        checkRest()
        checkReads([])
    }

    // Private events: XCTest's public gestures wait for the app between calls, longer than the spring lasts.
    func testSecondDragInSpringBack() {
        let a = point(0.5, 0.5).screenPoint
        startReading()
        // First finger lifts at 0.55 s, the second lands 0.15 s later and drags the other way.
        let held = during(2.0) {
            play([Finger(from: a, dx: 120, dy: 0, start: 0, move: 0.15, lift: 0.55),
                  Finger(from: a, dx: -120, dy: 0, start: 0.7, move: 0.15, lift: 3)])
        }
        check(held, shows: .left)  // the second finger's way, not the first's
        checkRest()
        checkReads(["Next", "Previous"])  // the first by letting go, the second by holding
    }

    // Turned far, so the hold has already answered when Control Centre comes. Letting go must not answer again.
    // The picture is taken before that, because leaving the app pauses the session and covers the head.
    func testControlCentreMidDrag() {
        startReading()
        let held = dragUnderControlCentre(dx: 120, dy: 0, pictureAt: 0.9)
        check(held, shows: .right)
        closeControlCentre()
        checkRest()
        checkReads(["Next"])
    }

    // Left and right, then the finger stays on one side: after both sides no hold counts, so only letting go could answer.
    // iOS takes the touch: no answer.
    func testCancelledShake() {
        choose("trueFalse")
        startReading()
        let held = dragUnderControlCentre(dx: -100, dy: 0, thenBy: CGVector(dx: 100, dy: 0), pictureAt: 0.9)  // before Control Centre comes
        check(held, shows: .right)
        closeControlCentre()
        checkRest()
        checkReads([])
    }

    // The same drag without Control Centre does answer, or the test above would prove nothing.
    func testShakeHeldOnOneSide() {
        choose("trueFalse")
        startReading()
        play([Finger(from: point(0.45, 0.39).screenPoint, dx: -100, dy: 0, start: 0, move: 0.3, lift: 4, thenBy: CGVector(dx: 100, dy: 0))])
        checkRest()
        checkReads(["No"])
    }

    // Private events: public XCTest has no second finger to open Control Centre while the first holds.
    private func dragUnderControlCentre(dx: CGFloat, dy: CGFloat, thenBy: CGVector? = nil, pictureAt: TimeInterval) -> XCUIScreenshot {
        // These two starting points matter: from most others the Simulator ignores the second finger.
        let a = point(0.45, 0.39).screenPoint
        let top = CGPoint(x: app.frame.maxX - 12, y: 1)
        let held = during(pictureAt) {
            play([Finger(from: a, dx: dx, dy: dy, start: 0, move: 0.3, lift: 4, thenBy: thenBy),
                  Finger(from: top, dx: 0, dy: 600, start: 1.2, move: 0.3, lift: 1.5)])
        }
        XCTAssert(controlCentre.exists, "Control Centre did not open")
        return held
    }

    private var controlCentre: XCUIElement {
        XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Add Controls"]
    }

    private func closeControlCentre() {
        let bottom = CGPoint(x: app.frame.midX, y: app.frame.maxY - 4)
        play([Finger(from: bottom, dx: 0, dy: -600, start: 0, move: 0.15, lift: 0.15)])
        RunLoop.main.run(until: Date() + 1)
        XCTAssertFalse(controlCentre.exists, "Control Centre did not close")
        app.buttons["Keep going"].tap()  // fails when leaving did not pause
    }
}
