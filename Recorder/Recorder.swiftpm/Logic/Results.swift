import Foundation

/// Everything one recording knows, for its result. Times are seconds since the start.
nonisolated struct RunData {
    var prompts: [Prompt] = []
    var events: [(time: Double, name: String)] = []
    var heads: [HeadSample] = []                    // the saved lines
    var arrivals: [Double] = []                     // when each head reading reached the app, sleep counted
    var cameras: [String: [HeadSample]] = [:]
    var phoneShakes: [(time: Double, size: Double)] = []   // how hard the phone was shaken, in g
    var timesLost = 0
    var end = 0.0
    var endWithSleep = 0.0

    func hits(_ say: String, _ names: Set<String>) -> Int { Score.hits(say, names, prompts: prompts, events: events) }
}

/// The verdict of a page and the words Vince can read out.
nonisolated struct Outcome {
    enum Verdict: String { case pass = "PASS", fail = "FAIL", notCounted = "DOES NOT COUNT", ready = "READY TO RECORD", notReady = "NOT READY", none = "" }
    var verdict: Verdict
    var words: String
    var text: String { verdict == .none ? words : "\(verdict.rawValue): \(words)" }
}

/// Works out the result of every page against the pass lines of engineering-spec 5.
nonisolated enum Results {
    static func text(_ outcome: Outcome, page: Page, choice: String, data: RunData, settings: RecorderSettings) -> String {
        var reasons: [String] = [], warning = ""
        if page.needsHead {
            if data.heads.isEmpty {
                reasons.append("No head readings were saved.")
            } else if Double(data.heads.count) < settings.savedShare * Double(data.arrivals.count) {
                reasons.append("Only \(data.heads.count) of \(data.arrivals.count) head readings were saved, because their time does not fit our clock.")
            }
        }
        if choice != Page.locked, choice != Page.lockOrLeave, data.events.contains(where: { $0.name == "app in background" }) {
            let away = Score.timeOn("app in background", "app active", events: data.events, from: 0, to: data.end)
            let words = "The phone was locked or the app was left, for at least \(away.short) s."
            // The two recordings play silence to live through this. If the head readings went on, nothing is lost.
            if page.isRide, Score.largestGap(data.arrivals, from: 0, to: data.endWithSleep) <= settings.gapLimit {
                warning = "\nWarning: \(words) The head readings went on."
            } else { reasons.append(words) }
        }
        guard !reasons.isEmpty else { return outcome.text + warning }
        return "\(Outcome.Verdict.notCounted.rawValue): \(reasons.joined(separator: " ")) Record this again.\nWithout that: \(outcome.words)"
    }

    /// The numbers under every result.
    static func summary(_ data: RunData) -> String {
        guard !data.heads.isEmpty else { return "Whole recording: \(Int(data.end)) s, \(data.prompts.count) prompts, no head lines." }
        let gap = Score.largestGap(data.arrivals, from: 0, to: data.endWithSleep)
        return "Whole recording: \(Int(data.end)) s, \(data.prompts.count) prompts, \(data.heads.count) head lines, largest gap \(gap.short) s, lost \(data.timesLost) times."
    }

    // MARK: Recordings

    /// How many prompts have head readings all the way to the next one.
    static func goodPrompts(_ data: RunData, _ s: RecorderSettings) -> Int {
        let times = data.heads.map(\.time)
        return data.prompts.indices.count { i in
            let window = Score.window(i, data.prompts)
            return Score.largestGap(times, from: window.lowerBound, to: min(window.upperBound, data.end)) <= s.lostAfter
        }
    }

    static func prompts(_ data: RunData, planned: Int, _ s: RecorderSettings) -> Outcome {
        let good = goodPrompts(data, s)
        return Outcome(verdict: good == 0 ? .notCounted : .none,
                       words: "\(good) of \(data.prompts.count) prompts have head readings without a gap. \(data.prompts.count) of \(planned) prompts were said.")
    }

    static func noPrompts(_ data: RunData, _ s: RecorderSettings) -> Outcome {
        let gap = Score.largestGap(data.arrivals, from: 0, to: data.endWithSleep)
        return Outcome(verdict: .none, words: "Recorded \((data.end / 60).short) minutes. " + (gap <= s.gapLimit ? "The head readings have no gap." : "The head readings have a gap of \(gap.short) s."))
    }

    // MARK: Check first

    static func check(_ data: RunData, _ s: RecorderSettings) -> Outcome {
        var wrong: [String] = [], tapWrong: String?
        let good = goodPrompts(data, s)
        if good < data.prompts.count || data.prompts.isEmpty { wrong.append("Only \(good) of \(data.prompts.count) prompts have head readings without a gap.") }

        var clocks = ""
        if let i = data.prompts.firstIndex(where: { $0.say == PromptPlan.tap }) {
            let window = Score.window(i, data.prompts)
            let head = Score.strongest(data.heads.map { ($0.time, simdLength($0.accel)) }, in: window)
            // Only near the head's shake: putting the phone down afterwards can be harder than the tap.
            let phone = head.flatMap { Score.strongest(data.phoneShakes, in: $0.time - s.tapSearch..<$0.time + s.tapSearch) }
            let sizes = "The AirPods felt \((head?.size ?? 0).short) g and the phone \((phone?.size ?? 0).short) g."
            if let head, let phone, head.size >= s.tapSize, phone.size >= s.tapSize {
                clocks = "The tap was \(abs(head.time - phone.time).short) s apart. \(sizes)"
                if abs(head.time - phone.time) > s.tapLimit { tapWrong = "\(clocks) At most \(s.tapLimit.short) s is good." }
            } else {
                tapWrong = "The tap was not found. \(sizes) Each needs \(s.tapSize.short) g."
            }
        } else { wrong.append("The tap was not asked.") }

        let signs: [(say: String, name: String, angle: KeyPath<HeadSample, Double>, rate: Int, plus: Bool)] = [
            ("head down and hold", "pitch", \.pitch, 0, true),
            ("turn right and hold", "yaw", \.yaw, 1, true), ("turn left and hold", "yaw", \.yaw, 1, false),
            ("lean right", "roll", \.roll, 2, true), ("lean left", "roll", \.roll, 2, false),
        ]
        for sign in signs {
            guard let i = data.prompts.firstIndex(where: { $0.say == sign.say }) else { wrong.append("Not asked: \(sign.say)."); continue }
            let samples = data.heads.filter { Score.window(i, data.prompts).contains($0.time) }
            guard let went = Score.excursion(samples, sign.angle, rate: sign.rate), abs(went.angle) >= s.signTravel else {
                wrong.append("\(sign.say): \(sign.name) hardly moved. Move a little further.")
                continue
            }
            if (went.angle > 0) != sign.plus { wrong.append("\(sign.say): \(sign.name) went the wrong way.") }
            if !s.speedShare.contains(went.turned / went.angle) {
                wrong.append("\(sign.say): the angle and its speed do not agree. \(sign.name) went \(went.angle.short) rad, its speed adds up to \(went.turned.short).")
            }
        }
        if let tapWrong {
            wrong.append(tapWrong + (wrong.isEmpty ? " Everything else is good. Do this page once more. If the tap fails again, do not knock harder: share the file." : ""))
        }
        return wrong.isEmpty
            ? Outcome(verdict: .ready, words: "Every movement went the right way. \(clocks)")
            : Outcome(verdict: .notReady, words: wrong.joined(separator: "\n"))
    }

    private static func simdLength(_ v: SIMD3<Double>) -> Double { (v.x * v.x + v.y * v.y + v.z * v.z).squareRoot() }

    // MARK: T-01

    /// `from` and `to` as in the file, and the same moments with sleep counted.
    static func screenOff(_ data: RunData, locked: Bool, from: Double, to: Double, fromWithSleep: Double, toWithSleep: Double, _ s: RecorderSettings) -> Outcome {
        let gap = Score.largestGap(data.arrivals, from: fromWithSleep, to: toWithSleep)
        let dark = Score.timeOn(locked ? "locked" : "covered", locked ? "unlocked" : "clear", events: data.events, from: from, to: to)
        let enough = dark >= s.darkShare * (to - from)
        return Outcome(verdict: !enough ? .notCounted : gap <= s.gapLimit ? .pass : .fail,
                       words: "\(locked ? "Locked" : "Screen dark") for \((dark / 60).short) of \(((to - from) / 60).short) minutes\(enough ? "" : ", which is too short"). Largest gap \(gap.short) s, the limit is \(s.gapLimit.short) s.")
    }

    static func lockOrLeave(_ data: RunData, _ s: RecorderSettings) -> Outcome {
        let right = data.hits(PromptPlan.lock, ["locked"]), wrong = data.hits(PromptPlan.leave, ["locked"]), left = data.hits(PromptPlan.leave, ["app in background"])
        // How long the app was in the background before it knew why.
        let delays = data.events.filter { $0.name == "locked" }.compactMap { lock in
            data.events.last { $0.name == "app in background" && $0.time <= lock.time }.map { lock.time - $0.time }
        }
        return Outcome(verdict: right == s.lockRounds && wrong == 0 && left == s.lockRounds ? .pass : .fail,
                       words: "The app noticed a lock \(right) of \(s.lockRounds) times. Leaving looked like a lock \(wrong) of \(s.lockRounds) times. It noticed leaving \(left) of \(s.lockRounds) times.\(delays.max().map { " It took up to \($0.short) s to know it was a lock." } ?? "")")
    }

    // MARK: T-02 and T-03

    static let micDied = "The microphone stopped or changed during the test."

    /// `heard` is nil when the device cannot turn speech into text. `micGap` is the longest time without sound, nil when iOS changed the microphone.
    static func microphone(_ data: RunData, opened: Double, closed: Double, end: Double, heard: Int?, of asked: Int, route: String, micGap: Double?, _ s: RecorderSettings) -> Outcome {
        let on = Score.largestGap(data.arrivals, from: opened, to: closed), after = Score.largestGap(data.arrivals, from: closed, to: end)
        let isAlive = micGap.map { $0 <= s.micGapLimit } ?? false
        var words = "Largest gap with the microphone on \(on.short) s, after it closed \(after.short) s. One of them must stay under \(s.gapLimit.short) s. "
        words += heard.map { "Heard \($0) of \(asked) answers." } ?? "This device has no speech to text without the internet, so answers were not counted."
        words += " Sound: \(route)."
        let errors = Dictionary(grouping: data.events.map(\.name).filter { $0.hasPrefix("speech to text:") }) { $0 }
        for (name, all) in errors.sorted(by: { $0.key < $1.key }) { words += "\nProblem, \(all.count) times: \(name)" }
        return Outcome(verdict: !isAlive ? .notCounted : on <= s.gapLimit || after <= s.gapLimit ? .pass : .fail, words: (isAlive ? "" : micDied + " ") + words)
    }

    static let stems: [(say: String, names: Set<String>)] = [
        (PromptPlan.pressOnce, ["stem: play", "stem: pause", "stem: toggle"]),
        (PromptPlan.pressTwice, ["stem: next"]), (PromptPlan.pressThree, ["stem: previous"]),
    ]

    static func stemPresses(_ data: RunData, usesMic: Bool, micGap: Double?, _ s: RecorderSettings) -> Outcome {
        let isAlive = !usesMic || (micGap.map { $0 <= s.micGapLimit } ?? false)
        var lines = isAlive ? [] : [micDied], passes = true
        for (say, names) in stems {
            // A press that also sends a wrong command would do two things in the app, so it does not count as right.
            let right = data.prompts.indices.count { i in
                guard data.prompts[i].say == say else { return false }
                let came = data.events.filter { $0.name.hasPrefix("stem:") && Score.window(i, data.prompts).contains($0.time) }.map(\.name)
                return !came.isEmpty && names.isSuperset(of: came)
            }
            if right != s.tries { passes = false }
            lines.append("\(right == s.tries ? "pass" : "fail"), \(say): \(right) of \(s.tries) reached the app.")
            for (sign, count) in signs(data, [say]) where !names.contains(sign) { lines.append("Also came after \(say): \(sign), \(count) times.") }
        }
        return Outcome(verdict: !isAlive ? .notCounted : passes ? .pass : .fail, words: lines.joined(separator: "\n"))
    }

    /// Every sign that followed one of `says`, and how often. Not the ones the recorder makes itself.
    private static func signs(_ data: RunData, _ says: [String]) -> [(name: String, count: Int)] {
        Set(data.events.map(\.name)).filter { name in !["said:", "tone ", "microphone on", "microphone off"].contains { name.hasPrefix($0) } }
            .map { name in (name, says.map { data.hits($0, [name]) }.reduce(0, +)) }
            .filter { $0.1 > 0 }.sorted { ($1.1, $0.0) < ($0.1, $1.0) }
    }

    // MARK: T-05, T-06, T-13

    static func camera(_ data: RunData, _ s: RecorderSettings) -> Outcome {
        var passes = false, hasFaces = false
        let lines = [("arkit", "ARKit"), ("vision", "Vision")].map { source, name in
            let faces = data.cameras[source] ?? []
            guard !faces.isEmpty else { return "\(name): no readings, so it does not count." }
            hasFaces = true
            let hits = ["nod", "shake"].map { say in
                data.prompts.indices.count { i in
                    data.prompts[i].say == say && Score.movement(in: faces.filter { Score.window(i, data.prompts).contains($0.time) }, settings: s) == say
                }
            }
            let isGood = hits.allSatisfy { $0 >= s.cameraPass }
            if isGood { passes = true }
            return "\(name), \(isGood ? "pass" : "fail"): \(hits[0]) of \(s.cameraTries) nods and \(hits[1]) of \(s.cameraTries) shakes. \(s.cameraPass) of each are needed. \(Int(Double(faces.count) / max(data.end, 1))) readings a second."
        }
        return Outcome(verdict: !hasFaces ? .notCounted : passes ? .pass : .fail, words: lines.joined(separator: "\n"))
    }

    /// One stretch with a tone, and where the sound went.
    struct ToneTime { var on, off: Double; var output: String }

    static func spatialAudio(_ data: RunData, quiet: Range<Double>, tones: [ToneTime], _ s: RecorderSettings) -> Outcome {
        let times = data.heads.map(\.time)
        /// Nil when there are readings missing: no proof of anything.
        func jump(_ from: Double, _ to: Double) -> Double? {
            Score.largestGap(times, from: from, to: to) <= s.gapLimit ? Score.largestJump(data.heads, from: from, to: to) : nil
        }
        let silence = jump(quiet.lowerBound, quiet.upperBound)
        let inside = tones.map { jump($0.on + s.settleTime, $0.off) }
        let starts = tones.compactMap { jump($0.on - s.settleTime, $0.on + s.settleTime) }
        guard let silence, !tones.isEmpty, !inside.contains(nil), let most = inside.compactMap({ $0 }).max() else {
            return Outcome(verdict: .notCounted, words: "Head readings are missing during the test.")
        }
        let words = "The angles moved at most \(most.short) rad while a tone played, and \(silence.short) rad in silence. The limit is \(s.jumpLimit.short). Around the moment a tone started: \(starts.max()?.short ?? "unknown") rad."
        if let other = tones.first(where: { !$0.output.hasPrefix("Bluetooth") }) {
            return Outcome(verdict: .notCounted, words: "The sound went to \(other.output) and not to the AirPods. " + words)
        }
        if silence > s.jumpLimit { return Outcome(verdict: .notCounted, words: "The head already moved too much in silence. " + words) }
        return Outcome(verdict: most <= s.jumpLimit ? .pass : .fail, words: words)
    }

    /// Nobody knows yet which sign iOS gives, so every sign is counted. The left and the right AirPod may each have their own.
    static func oneOut(_ data: RunData, _ s: RecorderSettings) -> Outcome {
        let each = s.tries / 2
        var lines: [String] = [], passes = true
        for (out, ear) in zip(PromptPlan.outs, ["left", "right"]) {
            let found = signs(data, [out]).map { name, count in (name, count, PromptPlan.backs.map { data.hits($0, [name]) }.reduce(0, +)) }
            if !found.contains(where: { $0.1 == each && $0.2 == 0 }) { passes = false }
            if found.isEmpty { lines.append("The \(ear) one out: no sign at all.") }
            for (name, count, back) in found { lines.append("The \(ear) one out: \(name), \(count) of \(each). When one was put back: \(back) of \(s.tries).") }
        }
        return Outcome(verdict: passes ? .pass : .fail,
                       words: (["For each ear one sign must come \(each) of \(each) times, and never when one is put back."] + lines).joined(separator: "\n"))
    }
}

extension Double {
    nonisolated var short: String { String(format: "%.2f", self) }
}
