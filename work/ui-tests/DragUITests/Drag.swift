import XCTest

/// Launches the installed app, finds the head by its label, and judges a drag from screenshots only:
/// held, the head must point the expected way (Direction.swift); 2 s after, it must be back.
/// The words above the head are read all the while, and must be exactly the labels the test expects.
class Drag: XCTestCase {
    var app: XCUIApplication!
    var head: XCUIElement { app.descendants(matching: .any)["Head"].firstMatch }
    var rest: XCUIScreenshot!
    private var out: URL!
    private var labels: [String] = []   // every movement read since the gesture began, in order, also the same one twice
    private var count = 0               // how many the app had read, from the identifier of the words
    private var reader: Timer?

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
        // Where the head is, in pixels, for prove.sh.
        let scale = CGFloat(rest.image.cgImage!.width) / app.frame.width, f = head.frame
        let place = [f.minX, f.minY, f.width, f.height].map { String(Int(($0 * scale).rounded())) }.joined(separator: " ")
        try place.write(to: out.appendingPathComponent("head.txt"), atomically: true, encoding: .utf8)
    }

    override func tearDown() { reader?.invalidate() }

    /// Picks a card type on the switch, by its words.
    func choose(_ kind: String) {
        app.buttons[kind].tap()
        start()
    }

    /// Reads the words above the head ten times a second until `checkReads`. Call it before the gesture.
    func startReading() {
        labels = []
        reader?.invalidate()
        count = number(try? words.snapshot()) ?? 0
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.readWords()
        }
        RunLoop.main.add(timer, forMode: .common)
        reader = timer
    }

    /// The words above the head. Their identifier is "Movement" and how many movements the app has read.
    private var words: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'Movement '")).firstMatch
    }

    private func number(_ words: XCUIElementSnapshot?) -> Int? { words.flatMap { Int($0.identifier.dropFirst(9)) } }

    private func readWords() {
        // One snapshot, so the number and the words belong together.
        guard let now = try? words.snapshot(), let number = number(now), number > count else { return }
        // More than one since the last look: the earlier ones were not seen, but they did happen.
        labels += Array(repeating: "(not seen)", count: number - count - 1) + [now.label]
        count = number
    }

    func checkReads(_ expected: [String]) {
        reader?.invalidate()
        readWords()
        XCTAssertEqual(labels, expected, "The words above the head")
        XCTAssertEqual(words.label, "Drag the head", "The label did not go away")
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

    /// Press, drag, hold 3 s, let go. `from` is a fraction of the head area, `dx` and `dy` are points,
    /// `reads` is every label that must show, in order.
    @discardableResult
    func drag(_ pose: Pose, reads: [String], from: (CGFloat, CGFloat) = (0.5, 0.5), dx: CGFloat, dy: CGFloat) -> XCUIScreenshot {
        let a = point(from.0, from.1)
        startReading()
        let held = during(2.0) {
            a.press(forDuration: 0.05, thenDragTo: a.moved(dx, dy), withVelocity: .default, thenHoldForDuration: 3)
        }
        check(held, shows: pose)
        checkRest()
        checkReads(reads)
        return held
    }

    /// Too quick for a hold and with nothing to photograph: only the words are checked, and that the head comes back.
    func quick(reads: [String], dx: CGFloat, dy: CGFloat, thenBy: CGVector? = nil) {
        startReading()
        play([Finger(from: point(0.5, 0.5).screenPoint, dx: dx, dy: dy, start: 0, move: 0.15, lift: 0.35, thenBy: thenBy)])
        checkRest()
        checkReads(reads)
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

    func check(_ held: XCUIScreenshot, shows pose: Pose) {
        XCTAssertEqual(picture(held).pose(from: picture(rest)), pose, "Held, but the head is not where the drag points")
    }

    /// About 2 s after release the head must look as it did before.
    func checkRest() {
        RunLoop.main.run(until: Date() + 2)  // not a sleep: the words are still being read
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

    func picture(_ shot: XCUIScreenshot) -> HeadPicture { HeadPicture(crop(shot, head.frame)) }

    /// `area` of the screenshot as a 100 x 100 grey picture.
    func pixels(_ shot: XCUIScreenshot, _ area: CGRect) -> [UInt8] { HeadPicture(crop(shot, area)).grey }

    private func crop(_ shot: XCUIScreenshot, _ area: CGRect) -> CGImage {
        let image = shot.image.cgImage!
        let scale = CGFloat(image.width) / app.frame.width  // portrait, full screen
        return image.cropping(to: area.applying(CGAffineTransform(scaleX: scale, y: scale)))!
    }
}

extension XCUICoordinate {
    func moved(_ dx: CGFloat, _ dy: CGFloat) -> XCUICoordinate { withOffset(CGVector(dx: dx, dy: dy)) }
}
