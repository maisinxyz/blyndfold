import XCTest
@testable import Logic

final class ResultsTests: XCTestCase {
    private let s = RecorderSettings()

    /// A recording with 25 head readings a second, and one prompt every `every` seconds from second 5.
    private func run(_ says: [String], every: Double = 5, noHead: Range<Double>? = nil, head: (Double) -> HeadSample = { HeadSample(time: $0, pitch: 0, yaw: 0, roll: 0) }) -> RunData {
        var data = RunData()
        data.prompts = says.enumerated().map { Prompt(say: $0.element, time: 5 + Double($0.offset) * every, spokenUntil: 6 + Double($0.offset) * every) }
        data.end = 5 + Double(says.count) * every
        data.endWithSleep = data.end
        data.heads = stride(from: 0, to: data.end, by: 0.04).filter { noHead?.contains($0) != true }.map(head)
        data.arrivals = data.heads.map(\.time)
        return data
    }

    private func page(_ id: Page.Kind) -> Page { ([.check] + Page.recordings + Page.tests).first { $0.id == id }! }

    // MARK: Names

    func testEveryPageAndChoiceCanMakeItsFile() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        var names: Set<String> = []
        for page in [.check] + Page.recordings + Page.tests {
            for choice in page.choices.isEmpty ? [""] : page.choices {
                let name = page.fileName(choice: choice, date: Date(timeIntervalSince1970: 0), zone: .gmt)
                try Data().write(to: folder.appending(path: name))
                XCTAssertTrue(name.hasPrefix("1970-01-01 00.00.00 \(page.mode)") && name.hasSuffix(".jsonl"), name)
                names.insert(name)
            }
        }
        XCTAssertEqual(names.count, 1 + 2 + 1 + 5 + 6 + 4 + 1 + 1 + 1)
        XCTAssertTrue(names.contains("1970-01-01 00.00.00 T-02 iPhone microphone, in the hand.jsonl"))
    }

    func testModesAreAsInTheSpecAndMicrophonesAreFound() {
        XCTAssertEqual(Page.recordings.map(\.mode), ["prompts", "no prompts"])
        XCTAssertEqual(page(.prompts).notes(choice: "bus", notes: "seat 4"), "bus; seat 4")
        XCTAssertEqual(page(.noPrompts).notes(choice: "", notes: "home"), "home")
        for page in [page(.t02), page(.t03)] { for choice in page.choices { XCTAssertNotNil(Page.microphone(in: choice), choice) } }
    }

    // MARK: What spoils any page

    func testMissingHeadReadingsNeverPass() {
        let good = Outcome(verdict: .pass, words: "x")
        var data = run(["nod"])
        XCTAssertEqual(Results.text(good, page: page(.t13), choice: "", data: data, settings: s), "PASS: x")
        data.heads = []
        XCTAssertTrue(Results.text(good, page: page(.t13), choice: "", data: data, settings: s).hasPrefix("DOES NOT COUNT: No head"))
        XCTAssertEqual(Results.text(good, page: page(.t03), choice: "", data: data, settings: s), "PASS: x", "needs no head")
        data.heads = Array(run(["nod"]).heads.prefix(20))
        XCTAssertTrue(Results.text(good, page: page(.t01), choice: "", data: data, settings: s).hasPrefix("DOES NOT COUNT: Only 20 of 250"))
    }

    func testLeavingTheAppDoesNotCountExceptWhereAsked() {
        let good = Outcome(verdict: .pass, words: "x")
        var data = run(["nod"])
        data.events = [(2, "app in background"), (5, "app active")]
        for page in [.check] + Page.tests {
            XCTAssertTrue(Results.text(good, page: page, choice: page.choices.first ?? "", data: data, settings: s).hasPrefix("DOES NOT COUNT: The phone was locked or the app was left, for at least 3.00 s. Record this again."), page.mode)
        }
        for choice in [Page.locked, Page.lockOrLeave] { XCTAssertEqual(Results.text(good, page: page(.t01), choice: choice, data: data, settings: s), "PASS: x") }
    }

    /// The silent sound is there to save a recording from a short lock, so then only a gap spoils it.
    func testShortLockInARecordingIsAWarning() {
        for page in Page.recordings {
            func text(noHead: Range<Double>?) -> String {
                var data = run(Array(repeating: "nod", count: 140), noHead: noHead)
                data.events = [(100, "app in background"), (104, "app active")]
                let outcome = page.id == .prompts ? Results.prompts(data, planned: 140, s) : Results.noPrompts(data, s)
                return Results.text(outcome, page: page, choice: "", data: data, settings: s)
            }
            let good = text(noHead: nil)
            XCTAssertFalse(good.contains("DOES NOT COUNT"), good)
            XCTAssertTrue(good.contains("Warning: The phone was locked or the app was left, for at least 4.00 s."), good)
            XCTAssertTrue(text(noHead: 100..<104).hasPrefix("DOES NOT COUNT: The phone was locked"))
        }
    }

    // MARK: Recordings

    func testPromptsCountsOnlyThoseWithReadings() {
        XCTAssertEqual(Results.prompts(run(["nod", "shake", "nod"]), planned: 140, s).text, "3 of 3 prompts have head readings without a gap. 3 of 140 prompts were said.")
        XCTAssertTrue(Results.prompts(run(["nod", "shake", "nod"], noHead: 11..<13), planned: 3, s).text.hasPrefix("2 of 3 "))
        XCTAssertEqual(Results.prompts(run(["nod"], noHead: 0..<99), planned: 3, s).verdict, .notCounted)
    }

    func testNoPromptsNamesTheGap() {
        XCTAssertTrue(Results.noPrompts(run(["", ""]), s).text.contains("no gap"))
        XCTAssertTrue(Results.noPrompts(run(["", ""], noHead: 4..<8), s).text.contains("a gap of 4.0"))
    }

    // MARK: Check first

    private func checkRun(yawSign: Double = 1, rateSign: Double = 1, phoneTap: Double = 6, putDown: Double = 30) -> RunData {
        let says = [PromptPlan.tap] + PromptPlan.movements
        // Up for a second, held a second, back for a second: 0.5 rad.
        func shape(_ say: String, _ t: Double) -> (Double, Double) {
            let from = 5 + 5 * Double(says.firstIndex(of: say)!) + 1
            switch t - from {
            case 0..<1: return ((t - from) * 0.5, 0.5)
            case 1..<2: return (0.5, 0)
            case 2..<3: return ((3 - (t - from)) * 0.5, -0.5)
            default: return (0, 0)
            }
        }
        var data = run(says) { t in
            let down = shape("head down and hold", t), right = shape("turn right and hold", t), left = shape("turn left and hold", t)
            let leanR = shape("lean right", t), leanL = shape("lean left", t)
            return HeadSample(time: t, pitch: down.0, yaw: yawSign * (right.0 - left.0), roll: leanR.0 - leanL.0,
                              rate: [rateSign * down.1, yawSign * (right.1 - left.1), leanR.1 - leanL.1],
                              accel: abs(t - 6) < 0.03 ? [0, 1, 0] : .zero)
        }
        data.phoneShakes = [(phoneTap, 1.5), (putDown, 3)]
        return data
    }

    func testCheckIsReadyOrSaysWhatIsWrong() {
        let ready = Results.check(checkRun(), s)
        XCTAssertEqual(ready.verdict, .ready, ready.words)
        XCTAssertTrue(ready.words.contains("The tap was 0.0") && ready.words.contains("AirPods felt 1.00 g and the phone 1.50 g"))

        let swapped = Results.check(checkRun(yawSign: -1), s)
        XCTAssertEqual(swapped.text, "NOT READY: turn right and hold: yaw went the wrong way.\nturn left and hold: yaw went the wrong way.")
        // The wrong way, 3% of the right size as from a wrong axis, and twice the size.
        for share in [-1, 0.03, 2] {
            let speed = Results.check(checkRun(rateSign: share), s)
            XCTAssertEqual(speed.verdict, .notReady, "\(share)")
            XCTAssertTrue(speed.words.hasPrefix("head down and hold: the angle and its speed do not agree."), speed.words)
        }
        XCTAssertEqual(Results.check(checkRun(putDown: 8), s).verdict, .ready, "put down harder than the tap, 2 s later")
        let late = Results.check(checkRun(phoneTap: 6.5), s)
        XCTAssertEqual(late.verdict, .notReady)
        XCTAssertTrue(late.words.contains("The tap was 0.5") && late.words.contains("share the file"), late.words)
        XCTAssertTrue(Results.check(checkRun(phoneTap: 29), s).words.hasPrefix("The tap was not found. The AirPods felt 1.00 g and the phone 0.00 g."))
        XCTAssertFalse(Results.check(checkRun(yawSign: -1, phoneTap: 29), s).words.contains("share the file"), "more than the tap is wrong")
        XCTAssertTrue(Results.check(run([PromptPlan.tap] + PromptPlan.movements), s).words.contains("pitch hardly moved"))
        XCTAssertEqual(Results.check(run([]), s).verdict, .notReady)
    }

    // MARK: T-01

    func testScreenOff() {
        func result(_ events: [(time: Double, name: String)], noHead: Range<Double>? = nil, locked: Bool = false) -> Outcome.Verdict {
            var data = run(Array(repeating: "", count: 19), noHead: noHead)
            data.events = events
            return Results.screenOff(data, locked: locked, from: 0, to: 100, fromWithSleep: 0, toWithSleep: 100, s).verdict
        }
        XCTAssertEqual(result([(2, "covered")]), .pass)
        XCTAssertEqual(result([(2, "covered")], noHead: 40..<42), .fail)
        XCTAssertEqual(result([]), .notCounted, "on the table")
        XCTAssertEqual(result([(2, "covered"), (60, "clear")]), .notCounted)
        XCTAssertEqual(result([(2, "covered")], locked: true), .notCounted, "never locked")
        XCTAssertEqual(result([(9, "locked")], locked: true), .pass)
    }

    func testLockOrLeave() {
        var random = SystemRandomNumberGenerator()
        let plan = PromptPlan.lockOrLeave(s, using: &random)
        XCTAssertEqual(plan.says.count, 20)
        for (say, pause) in zip(plan.says, plan.pauses) { XCTAssertTrue((say == PromptPlan.reopen ? s.lockPause : s.swapPause).contains(pause)) }

        var data = run(plan.says, every: 25)
        for p in data.prompts where p.say != PromptPlan.reopen { data.events.append((p.time + 2, "app in background")) }
        XCTAssertEqual(Results.lockOrLeave(data, s).verdict, .fail, "no lock was ever noticed")
        for p in data.prompts where p.say == PromptPlan.lock { data.events.append((p.time + 12, "locked")) }
        data.events.sort { $0.time < $1.time }
        XCTAssertEqual(Results.lockOrLeave(data, s).verdict, .pass)
        XCTAssertTrue(Results.lockOrLeave(data, s).words.contains("up to 10.00 s"))
        data.events.append((data.prompts[2].time + 5, "locked"))
        XCTAssertEqual(Results.lockOrLeave(data, s).verdict, .fail)
    }

    // MARK: T-02 and T-03

    func testMicrophone() {
        func result(noHead: Range<Double>? = nil, micGap: Double? = 0.1, heard: Int? = 9) -> Outcome {
            var data = run(["a", "b", "c", "d"], noHead: noHead)
            data.events = [(6, "speech to text: broken"), (9, "speech to text: broken")]
            return Results.microphone(data, opened: 5, closed: 15, end: 25, heard: heard, of: 10, route: "in x", micGap: micGap, s)
        }
        XCTAssertEqual(result().verdict, .pass)
        XCTAssertTrue(result().words.contains("Heard 9 of 10"))
        XCTAssertTrue(result().words.contains("2 times: speech to text: broken"))
        XCTAssertEqual(result(noHead: 6..<14).verdict, .pass, "comes back after it closes")
        XCTAssertEqual(result(noHead: 6..<18).verdict, .fail)
        XCTAssertEqual(result(micGap: 8).verdict, .notCounted)
        XCTAssertEqual(result(micGap: nil).verdict, .notCounted)
        XCTAssertTrue(result(heard: nil).words.contains("not counted"))
    }

    func testStemPresses() {
        let sends = [PromptPlan.pressOnce: "stem: pause", PromptPlan.pressTwice: "stem: next", PromptPlan.pressThree: "stem: previous"]
        var data = run((0..<10).flatMap { _ in Results.stems.map(\.say) })
        data.events = data.prompts.map { ($0.time + 2, sends[$0.say]!) }
        XCTAssertEqual(Results.stemPresses(data, usesMic: false, micGap: nil, s).verdict, .pass)
        XCTAssertEqual(Results.stemPresses(data, usesMic: true, micGap: 0.1, s).verdict, .pass)
        XCTAssertEqual(Results.stemPresses(data, usesMic: true, micGap: 9, s).verdict, .notCounted)
        XCTAssertEqual(Results.stemPresses(data, usesMic: true, micGap: nil, s).verdict, .notCounted)

        var both = data
        both.events.append((data.prompts[0].time + 3, "stem: next"))
        XCTAssertEqual(Results.stemPresses(both, usesMic: false, micGap: nil, s).verdict, .fail)
        XCTAssertTrue(Results.stemPresses(both, usesMic: false, micGap: nil, s).words.contains("press once: 9 of 10"))

        data.events[0].name = "microphone muted"
        let muted = Results.stemPresses(data, usesMic: false, micGap: nil, s)
        XCTAssertEqual(muted.verdict, .fail)
        XCTAssertTrue(muted.words.contains("Also came after press once: microphone muted, 1 times."))
    }

    // MARK: T-05, T-06, T-13

    func testCamera() {
        var data = run((0..<40).map { $0 % 2 == 0 ? "nod" : "shake" })
        XCTAssertEqual(Results.camera(data, s).verdict, .notCounted)
        func faces(missing: Int) -> [HeadSample] {
            stride(from: 0, to: data.end, by: 1.0 / 30).map { t in
                let i = Int((t - 5) / 5), x = t - 5 - Double(i) * 5 - 1
                guard t >= 5, i >= missing, (0..<1).contains(x) else { return HeadSample(time: t, pitch: 0, yaw: 0, roll: 0) }
                return HeadSample(time: t, pitch: i % 2 == 0 ? 0.3 * sin(.pi * x) : 0, yaw: i % 2 == 0 ? 0 : 0.3 * sin(3 * .pi * x), roll: 0)
            }
        }
        data.cameras["vision"] = faces(missing: 4)
        XCTAssertEqual(Results.camera(data, s).verdict, .pass)
        XCTAssertTrue(Results.camera(data, s).words.contains("ARKit: no readings"))
        XCTAssertTrue(Results.camera(data, s).words.contains("Vision, pass: 18 of 20 nods and 18 of 20 shakes"))
        data.cameras["vision"] = faces(missing: 6)
        XCTAssertEqual(Results.camera(data, s).verdict, .fail)
    }

    func testSpatialAudio() {
        func result(output: String = "BluetoothA2DPOutput", noHead: Range<Double>? = nil, yaw: @escaping (Double) -> Double = { _ in 0 }) -> Outcome.Verdict {
            Results.spatialAudio(run(["a", "b", "c", "d"], noHead: noHead) { HeadSample(time: $0, pitch: 0, yaw: yaw($0), roll: 0) },
                                 quiet: 1..<8, tones: [.init(on: 10, off: 18, output: output)], s).verdict
        }
        XCTAssertEqual(result(), .pass)
        XCTAssertEqual(result { $0 > 14 ? 0.2 : 0 }, .fail)
        XCTAssertEqual(result { $0 > 10.2 ? 0.2 : 0 }, .pass, "a jump when the tone starts is outside the window")
        XCTAssertEqual(result { $0 > 4 ? 0.2 : 0 }, .notCounted, "moved in silence")
        XCTAssertEqual(result(output: "Speaker"), .notCounted)
        XCTAssertEqual(result(noHead: 12..<15), .notCounted)
        XCTAssertEqual(Results.spatialAudio(run(["a"]), quiet: 1..<8, tones: [], s).verdict, .notCounted)
    }

    /// The likeliest sign has another name for each ear.
    func testOneOut() {
        var random = SystemRandomNumberGenerator()
        let plan = PromptPlan.oneOut(s, using: &random)
        XCTAssertEqual(plan.says.prefix(4), [PromptPlan.outs[0], PromptPlan.backs[0], PromptPlan.outs[1], PromptPlan.backs[1]])
        XCTAssertTrue(plan.pauses.allSatisfy { s.swapPause.contains($0) })
        var data = run(plan.says, every: 9)
        XCTAssertEqual(Results.oneOut(data, s).verdict, .fail)
        XCTAssertTrue(Results.oneOut(data, s).words.contains("no sign at all"))
        let signs = [PromptPlan.outs[0]: "head sensor: right", PromptPlan.outs[1]: "head sensor: left"]
        data.events = data.prompts.compactMap { p in signs[p.say].map { (p.time + 3, $0) } }
        XCTAssertEqual(Results.oneOut(data, s).verdict, .pass)
        var missed = data
        missed.events.removeLast()
        XCTAssertEqual(Results.oneOut(missed, s).verdict, .fail)
        data.events.append((data.prompts[1].time + 2, "head sensor: right"))
        XCTAssertEqual(Results.oneOut(data, s).verdict, .fail, "also came when put back")
    }
}
