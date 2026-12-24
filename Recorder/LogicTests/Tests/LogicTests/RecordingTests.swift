import XCTest
import simd
@testable import Logic

final class RecordingTests: XCTestCase {
    private func read(_ line: String) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
    }

    /// The lines of the spec, word for word, apart from always three decimals.
    func testLinesAreAsInTheSpec() throws {
        let zone = TimeZone(secondsFromGMT: -8 * 3600)!
        let date = try Date("2027-01-05T23:20:00Z", strategy: .iso8601)
        XCTAssertEqual(Line.header(device: "iPhone 13", headphones: "AirPods 4", date: date, zone: zone, mode: "prompts", notes: "home, sitting"),
            #"{ "type": "header", "version": 1, "device": "iPhone 13", "headphones": "AirPods 4", "date": "2027-01-05T15:20:00-08:00", "mode": "prompts", "notes": "home, sitting" }"#)
        XCTAssertEqual(Line.prompt(Prompt(say: "nod", time: 4.21, spokenUntil: 4.655)),
            #"{ "type": "prompt", "t": 4.210, "say": "nod", "spokenUntil": 4.655 }"#)
        XCTAssertEqual(Line.head(HeadSample(time: 4.702, pitch: 0.031, yaw: -0.004, roll: 0.01, rate: [0.42, 0.01, 0], accel: [0.01, 0.02, 0], gravity: [0.02, -0.99, 0.05])),
            #"{ "type": "head", "t": 4.702, "pitch": 0.031, "yaw": -0.004, "roll": 0.010, "rate": [0.420, 0.010, 0.000], "accel": [0.010, 0.020, 0.000], "gravity": [0.020, -0.990, 0.050] }"#)
        XCTAssertEqual(Line.phone(t: 4.705, rate: [0.01, 0, 0.02], accel: [0, 0.01, 0], gravity: [0.1, -0.95, 0.28], attitude: simd_quatd(ix: 0.02, iy: 0.01, iz: 0.1, r: 0.99)),
            #"{ "type": "phone", "t": 4.705, "rate": [0.010, 0.000, 0.020], "accel": [0.000, 0.010, 0.000], "gravity": [0.100, -0.950, 0.280], "attitude": [0.990, 0.020, 0.010, 0.100] }"#)
        XCTAssertEqual(Line.gps(t: 5, speed: 8.3, accuracy: 5), #"{ "type": "gps", "t": 5.000, "speed": 8.300, "accuracy": 5.000 }"#)
        XCTAssertEqual(Line.activity(t: 5.1, automotive: true, stationary: false, confidence: "medium"),
            #"{ "type": "activity", "t": 5.100, "automotive": true, "stationary": false, "confidence": "medium" }"#)
        XCTAssertEqual(Line.lost(t: 61.3), #"{ "type": "lost", "t": 61.300 }"#)
        XCTAssertEqual(Line.back(t: 62), #"{ "type": "back", "t": 62.000 }"#)
    }

    func testAddedLinesAndOddTextStayReadable() throws {
        XCTAssertEqual(try read(Line.camera("arkit", HeadSample(time: 1, pitch: 0.1, yaw: 0.2, roll: 0.3)))["source"] as? String, "arkit")
        XCTAssertEqual(try read(Line.event(t: 1, "covered"))["name"] as? String, "covered")
        let odd = "a \"quote\" \\ and\na new line"
        XCTAssertEqual(try read(Line.result(t: 1, odd))["text"] as? String, odd)
        XCTAssertFalse(Line.result(t: 1, odd).contains("\n"))
        XCTAssertTrue(try read(Line.gps(t: 1, speed: .nan, accuracy: .infinity))["speed"] is NSNull)
    }

    /// The check of engineering-spec 6, A1: a one-minute recording opens, and every prompt is in it.
    func testMadeUpMinuteReadsBackWithEveryPrompt() throws {
        var random = SystemRandomNumberGenerator()
        let settings = RecorderSettings()
        let plan = PromptPlan.mixed(PromptPlan.movements, each: settings.promptsOfEach, pause: settings.pause, using: &random)
        var prompts: [Prompt] = [], now = 0.0
        for (say, pause) in zip(plan.says, plan.pauses) where now + pause + 0.5 < 60 {
            now += pause
            prompts.append(Prompt(say: say, time: now, spokenUntil: now + 0.5))
            now += 0.5
        }
        XCTAssertGreaterThan(prompts.count, 7)

        var lines = [Line.header(device: "iPhone 13", headphones: "AirPods 4", date: .now, zone: .current, mode: "prompts", notes: "")]
        for i in 0..<60 * 25 { lines.append(Line.head(HeadSample(time: Double(i) / 25, pitch: sin(Double(i)), yaw: 0, roll: 0))) }
        for i in 0..<60 * 50 { lines.append(Line.phone(t: Double(i) / 50, rate: .zero, accel: .zero, gravity: [0, -1, 0], attitude: simd_quatd(ix: 0, iy: 0, iz: 0, r: 1))) }
        lines += prompts.map(Line.prompt)
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".jsonl")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: file)

        let back = try String(contentsOf: file, encoding: .utf8).split(separator: "\n").map { try read(String($0)) }
        XCTAssertEqual(back.count, 1 + 1500 + 3000 + prompts.count)
        let found = back.filter { $0["type"] as? String == "prompt" }
        XCTAssertEqual(found.map { $0["say"] as? String }, prompts.map(\.say))
        for (line, prompt) in zip(found, prompts) {
            XCTAssertEqual(try XCTUnwrap(line["t"] as? Double), prompt.time, accuracy: 0.0006)
            XCTAssertEqual(try XCTUnwrap(line["spokenUntil"] as? Double), prompt.spokenUntil, accuracy: 0.0006)
        }
    }

    func testPlanHasTwentyOfEachMixedAndThreeToSixSecondsApart() {
        var random = SystemRandomNumberGenerator()
        let plan = PromptPlan.mixed(PromptPlan.busMovements, each: 20, pause: 3...6, using: &random)
        XCTAssertEqual(plan.says.count, 180)
        XCTAssertEqual(plan.pauses.count, 180)
        for say in PromptPlan.busMovements { XCTAssertEqual(plan.says.count { $0 == say }, 20, say) }
        XCTAssertTrue(plan.pauses.allSatisfy { (3...6).contains($0) })
        XCTAssertGreaterThan(Set(plan.pauses).count, 100)
        XCTAssertNotEqual(plan.says, PromptPlan.mixed(PromptPlan.busMovements, each: 20, pause: 3...6, using: &random).says)
        XCTAssertEqual(PromptPlan.inOrder(["out", "in", "out"], pause: 3...6, using: &random).says, ["out", "in", "out"])
        XCTAssertEqual(PromptPlan.movements.count, 7)
    }
}
