import XCTest

/// One test per drag. Add yours here; `Drag` does the launching, screenshots and checks.
final class DragTests: Drag {
    func testTurnDown() { drag(dx: 0, dy: 120) }
    func testTurnUp() { drag(dx: 0, dy: -120) }
    func testTurnLeft() { drag(dx: -120, dy: 0) }
    func testTurnRight() { drag(dx: 120, dy: 0) }
    func testLeanLeft() { app.buttons["Lean"].tap(); start(); drag(dx: -120, dy: 0) }
    func testLeanRight() { app.buttons["Lean"].tap(); start(); drag(dx: 120, dy: 0) }
    func testLargestDiagonal() { drag(from: (0.05, 0.05), dx: 340, dy: 400) }

    func testQuickFlick() {
        point(0.5, 0.5).press(forDuration: 0, thenDragTo: point(0.5, 0.5).moved(150, 0),
                              withVelocity: .fast, thenHoldForDuration: 0)
        save(XCUIScreen.main.screenshot(), "held")  // nothing is held after a flick: this is just after it
        checkRest()
    }

    func testTap() {
        head.tap()
        let held = during(1.0) { point(0.5, 0.5).press(forDuration: 2) }
        check(held, moved: false)
        checkRest()
    }

    // Private events: XCTest's public gestures wait for the app between calls, longer than the spring lasts.
    func testSecondDragInSpringBack() {
        let a = point(0.5, 0.5).screenPoint
        // First finger lifts at 0.55 s, the second lands 0.15 s later and drags the other way.
        let held = during(2.0) {
            play([Finger(from: a, dx: 120, dy: 0, start: 0, move: 0.15, lift: 0.55),
                  Finger(from: a, dx: -120, dy: 0, start: 0.7, move: 0.15, lift: 3)])
        }
        check(held, moved: true)
        checkRest()
    }

    // Private events: public XCTest has no second finger to open Control Centre while the first holds.
    func testControlCentreMidDrag() {
        // These two starting points matter: from most others the Simulator ignores the second finger.
        let a = point(0.45, 0.39).screenPoint
        let top = CGPoint(x: app.frame.maxX - 12, y: 1)
        _ = during(3.0) {
            play([Finger(from: a, dx: 120, dy: 0, start: 0, move: 0.3, lift: 4),
                  Finger(from: top, dx: 0, dy: 600, start: 1.2, move: 0.3, lift: 1.5)])
        }
        let controlCentre = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Add Controls"]
        XCTAssert(controlCentre.exists, "Control Centre did not open")
        let bottom = CGPoint(x: app.frame.midX, y: app.frame.maxY - 4)
        play([Finger(from: bottom, dx: 0, dy: -600, start: 0, move: 0.15, lift: 0.15)])
        checkRest()
        XCTAssertFalse(controlCentre.exists, "Control Centre did not close")
    }
}
