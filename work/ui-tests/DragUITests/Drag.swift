import XCTest

/// Launches the installed app, finds the head by its label, and judges a drag from screenshots only,
/// so it does not care how the head looks: held, the head area must change; 2 s after, it must be back.
class Drag: XCTestCase {
    var app: XCUIApplication!
    var head: XCUIElement { app.descendants(matching: .any)["Head"].firstMatch }
    var rest: XCUIScreenshot!
    private var out: URL!

    override func setUpWithError() throws {
        continueAfterFailure = false
        // run.sh sets both. A missing one must be a test failure, not a crash report on the Mac.
        let env = ProcessInfo.processInfo.environment
        let hint = "is not set: start these tests with work/ui-tests/run.sh"
        out = URL(fileURLWithPath: try XCTUnwrap(env["OUT"], "OUT \(hint)"))
        app = XCUIApplication(bundleIdentifier: try XCTUnwrap(env["BUNDLE_ID"], "BUNDLE_ID \(hint)"))
        app.launch()
        XCTAssert(head.waitForExistence(timeout: 30), "No element labelled Head")
        start()
    }

    /// Waits for the head to be drawn and still, and keeps that picture to compare with.
    func start() {
        var last = XCUIScreen.main.screenshot()
        for _ in 0..<60 {
            Thread.sleep(forTimeInterval: 1)
            let now = XCUIScreen.main.screenshot()
            let grey = pixels(now, head.frame)
            // An empty area or a spinner is nearly all one grey.
            let drawn = grey.filter { abs(Int($0) - Int(grey[0])) > 8 }.count > grey.count / 10
            if drawn && changed(last, now, head.frame) < 0.001 { rest = now; return }
            last = now
        }
        XCTFail("The head never appeared and settled")
    }

    func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        head.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    /// Press, drag, hold, let go. `from` is a fraction of the head area, `dx` and `dy` are points.
    func drag(from: (CGFloat, CGFloat) = (0.5, 0.5), dx: CGFloat, dy: CGFloat) {
        let a = point(from.0, from.1)
        let held = during(2.0) {
            a.press(forDuration: 0.05, thenDragTo: a.moved(dx, dy), withVelocity: .default, thenHoldForDuration: 3)
        }
        check(held, moved: true)
        checkRest()
    }

    /// Runs a blocking gesture and takes a screenshot `delay` seconds into it.
    /// XCTest keeps the main run loop turning while it waits for a gesture, so the timer fires mid-touch.
    func during(_ delay: TimeInterval, _ gesture: () -> Void) -> XCUIScreenshot {
        var shot: XCUIScreenshot?
        let timer = Timer(timeInterval: delay, repeats: false) { _ in
            shot = XCUIScreen.main.screenshot()
        }
        RunLoop.main.add(timer, forMode: .common)
        gesture()
        timer.invalidate()
        XCTAssertNotNil(shot, "No screenshot was taken while held")
        save(shot!, "held")
        return shot!
    }

    func check(_ held: XCUIScreenshot, moved: Bool) {
        let part = changed(rest, held, head.frame)
        if moved {
            XCTAssertGreaterThan(part, 0.01, "Held, but the head did not move")
        } else {
            XCTAssertLessThan(part, 0.002, "The head moved")
        }
    }

    /// About 2 s after release the head must look as it did before.
    func checkRest() {
        Thread.sleep(forTimeInterval: 2)
        let after = XCUIScreen.main.screenshot()
        save(after, "after")
        XCTAssertLessThan(changed(rest, after, head.frame), 0.002, "The head did not come back to rest")
    }

    func save(_ shot: XCUIScreenshot, _ suffix: String) {
        // "-[DragTests testTurnUp]" to "TurnUp"
        let test = name.split(separator: " ").last!.dropLast().dropFirst(4)
        let url = out.appendingPathComponent("\(test)-\(suffix).png")
        XCTAssertNoThrow(try shot.pngRepresentation.write(to: url))
    }

    /// The part of `area` (in points) that differs between two screenshots, 0 to 1.
    func changed(_ a: XCUIScreenshot, _ b: XCUIScreenshot, _ area: CGRect) -> Double {
        let (p, q) = (pixels(a, area), pixels(b, area))
        return Double(zip(p, q).filter { abs(Int($0) - Int($1)) > 8 }.count) / Double(p.count)
    }

    /// `area` of the screenshot as a 100 x 100 grey picture.
    func pixels(_ shot: XCUIScreenshot, _ area: CGRect) -> [UInt8] {
        let image = shot.image.cgImage!
        let scale = CGFloat(image.width) / app.frame.width  // portrait, full screen
        let crop = image.cropping(to: area.applying(CGAffineTransform(scaleX: scale, y: scale)))!
        var out = [UInt8](repeating: 0, count: 100 * 100)
        out.withUnsafeMutableBytes {
            CGContext(data: $0.baseAddress, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 100,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
                .draw(crop, in: CGRect(x: 0, y: 0, width: 100, height: 100))
        }
        return out
    }
}

extension XCUICoordinate {
    func moved(_ dx: CGFloat, _ dy: CGFloat) -> XCUICoordinate { withOffset(CGVector(dx: dx, dy: dy)) }
}
