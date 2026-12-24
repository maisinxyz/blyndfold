import XCTest
@testable import Logic

final class ScoreTests: XCTestCase {
    func testLargestGapCountsTheStartAndTheEnd() {
        XCTAssertEqual(Score.largestGap([1, 2, 2.5], from: 0, to: 3), 1)
        XCTAssertEqual(Score.largestGap([2, 2.5], from: 0, to: 3), 2)
        XCTAssertEqual(Score.largestGap([0.5], from: 0, to: 9), 8.5)
        XCTAssertEqual(Score.largestGap([], from: 2, to: 9), 7)
        XCTAssertEqual(Score.largestGap([-5, 20], from: 2, to: 9), 7)   // readings outside do not help
    }

    func testHitsCountOnlyTheRightPromptOnce() {
        let prompts = [Prompt(say: "out", time: 1, spokenUntil: 2), Prompt(say: "in", time: 5, spokenUntil: 6), Prompt(say: "out", time: 9, spokenUntil: 10)]
        let events: [(time: Double, name: String)] = [(0.5, "pause"), (3, "pause"), (3.1, "pause"), (5, "play"), (20, "next")]
        XCTAssertEqual(Score.hits("out", ["pause"], prompts: prompts, events: events), 1)
        XCTAssertEqual(Score.hits("in", ["pause"], prompts: prompts, events: events), 0)
        XCTAssertEqual(Score.hits("in", ["play"], prompts: prompts, events: events), 1)
        XCTAssertEqual(Score.hits("out", ["pause", "next"], prompts: prompts, events: events), 2)
    }

    func testTimeOn() {
        let events: [(time: Double, name: String)] = [(1, "covered"), (2, "other"), (4, "clear"), (6, "covered"), (7, "covered")]
        XCTAssertEqual(Score.timeOn("covered", "clear", events: events, from: 0, to: 10), 7)
        XCTAssertEqual(Score.timeOn("covered", "clear", events: events, from: 3, to: 5), 1)
        XCTAssertEqual(Score.timeOn("covered", "clear", events: [], from: 0, to: 10), 0)
    }

    func testLargestJump() throws {
        let samples = [(0.0, 5.0), (1, 0.01), (2, 0.05), (3, 0.02), (4, 5)].map { HeadSample(time: $0.0, pitch: 0, yaw: $0.1, roll: 0) }
        XCTAssertEqual(try XCTUnwrap(Score.largestJump(samples, from: 1, to: 3)), 0.04, accuracy: 1e-9)
        XCTAssertNil(Score.largestJump(samples, from: 1, to: 1.5))
        let around = [3.14, -3.14].enumerated().map { HeadSample(time: Double($0.offset), pitch: 0, yaw: $0.element, roll: 0) }
        XCTAssertLessThan(try XCTUnwrap(Score.largestJump(around, from: 0, to: 1)), 0.01)
    }

    // MARK: Nods and shakes

    /// Straight lines between the points, 30 times a second. Each point is time, pitch, yaw. A little noise, as from a camera.
    private func path(_ points: [(Double, Double, Double)]) -> [HeadSample] {
        stride(from: 0, through: points.last!.0, by: 1.0 / 30).enumerated().map { n, t in
            let i = max(1, points.firstIndex { $0.0 >= t } ?? points.count - 1)
            let (a, b) = (points[i - 1], points[i]), part = (t - a.0) / (b.0 - a.0), noise = n % 2 == 0 ? 0.01 : -0.01
            return HeadSample(time: t, pitch: a.1 + (b.1 - a.1) * part + noise, yaw: a.2 + (b.2 - a.2) * part - noise, roll: 0)
        }
    }

    func testNodIsReadAndLookalikesAreNot() {
        XCTAssertEqual(Score.movement(in: path([(0, 0, 0), (1, 0, 0), (1.3, 0.35, 0), (1.6, 0, 0), (3, 0, 0)])), "nod")
        XCTAssertNil(Score.movement(in: path([(0, 0, 0), (3, 0, 0)])), "still")
        XCTAssertNil(Score.movement(in: path([(0, 0, 0), (1, 0, 0), (1.3, 0.1, 0), (1.6, 0, 0)])), "too small")
        XCTAssertNil(Score.movement(in: path([(0, 0, 0), (1.3, 0.35, 0), (3, 0.35, 0), (3.3, 0, 0)])), "held down")
        XCTAssertNil(Score.movement(in: path([(0, 0, 0), (1, 0, 0), (1.3, 0.35, 0.35), (1.6, 0, 0)])), "slanted")
        XCTAssertNil(Score.movement(in: path([(0, 0, 0), (1, 0, 0), (1.3, -0.35, 0), (3, -0.35, 0)])), "up")
        XCTAssertNil(Score.movement(in: []))
    }

    func testShakeIsReadAndATurnIsNot() {
        XCTAssertEqual(Score.movement(in: path([(0, 0, 0), (1, 0, 0), (1.2, 0, 0.3), (1.6, 0, -0.3), (1.8, 0, 0), (3, 0, 0)])), "shake")
        XCTAssertNil(Score.movement(in: path([(0, 0, 0), (1, 0, 0), (1.3, 0, 0.6), (2.5, 0, 0.6), (2.9, 0, 0)])), "turn")
        XCTAssertNil(Score.movement(in: path([(0, 0, 0), (1, 0, 0.3), (3, 0, -0.3), (4, 0, 0)])), "too slow")
    }

    /// Yaw starts anywhere, so a shake can cross the place where the angle jumps from +pi to -pi.
    func testShakeAcrossTheJump() {
        let samples = path([(0, 0, 0), (1, 0, 0), (1.2, 0, 0.3), (1.6, 0, -0.3), (1.8, 0, 0)]).map { s in
            var s = s
            s.yaw = atan2(sin(s.yaw + .pi), cos(s.yaw + .pi))
            return s
        }
        XCTAssertEqual(Score.movement(in: samples), "shake")
    }

    func testHeard() {
        let answers = [["tuesday"], ["4", "four"], ["honey"]]
        XCTAssertEqual(Score.heard(answers, in: "Um, Tuesday. It's four!"), [0, 1])
        XCTAssertEqual(Score.heard(answers, in: "14 honeybees"), [])
        XCTAssertEqual(Score.heard(answers, in: ""), [])
    }
}
