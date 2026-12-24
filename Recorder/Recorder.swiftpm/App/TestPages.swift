import Foundation

/// One page: what Vince must do, and the script that does the rest and gives back the result.
@MainActor
struct TestPage: Identifiable {
    var mode: String                 // also the name in the file
    var title: String
    var todo: String
    var time: String
    var choices: [String] = []
    var isRide = false               // also saves GPS and vehicle
    var needsHead = true
    var usesCamera = false
    var usesSpeech = false
    var script: (Recorder, _ choice: String) async throws -> String

    nonisolated var id: String { title }

    static let recordings = [prompts, noPrompts]
    static let tests = [t01, t02, t03, t06, t13, t05]   // in the order of engineering-spec 6, A2

    private static func verdict(_ passes: Bool) -> String { passes ? "PASS" : "FAIL" }

    // MARK: Recordings

    static let prompts = TestPage(
        mode: "prompts", title: "Record with prompts",
        todo: "Press Start and tap the phone against your head once. Then sit still and do each movement once when you hear it.",
        time: "About 13 minutes at home, 17 on a bus. You can stop early.",
        choices: ["home", "bus"], isRide: true
    ) { r, choice in
        var random = SystemRandomNumberGenerator()
        let plan = PromptPlan.mixed(choice == "bus" ? PromptPlan.busMovements : PromptPlan.movements,
                                    each: r.settings.promptsOfEach, pause: r.settings.pause, using: &random)
        try await r.run(plan)
        try await r.announce("Done")
        return "All \(plan.says.count) prompts are recorded."
    }

    static let noPrompts = TestPage(
        mode: "no prompts", title: "Record without prompts",
        todo: "Behave as always: look around, talk, eat, laugh. Press Stop when the time is over.",
        time: "10 minutes at home.",
        isRide: true
    ) { r, _ in
        r.show("Recording")
        while true { try await r.wait(60) }
    }

    // MARK: T-01

    private static let locked = "Locked, with sound", lockOrLeave = "Lock or leave"

    static let t01 = TestPage(
        mode: "T-01", title: "T-01 Screen off",
        todo: "Pick one, press Start and do what the voice says until it says Done. For the pocket ones, do not lock the phone. The lock ones need a passcode on the phone.",
        time: "10 minutes each. Lock or leave takes about 5.",
        choices: ["Pocket, top up", "Pocket, upside down", "Pocket, screen facing out", locked, lockOrLeave]
    ) { r, choice in
        var random = SystemRandomNumberGenerator()
        let s = r.settings
        if choice == lockOrLeave {
            // The sound keeps the app awake, so it can notice both.
            try r.tone.start()
            let lock = "lock the phone", leave = "go to the home screen", back = "open the recorder again"
            try await r.run(.inOrder(Array(repeating: [lock, back, leave, back], count: s.lockRounds).flatMap { $0 }, pause: s.lockPause, using: &random))
            try await r.announce("Done")
            let (prompts, events) = (r.recording.prompts, r.recording.events)
            let right = Score.hits(lock, ["locked"], prompts: prompts, events: events)
            let wrong = Score.hits(leave, ["locked"], prompts: prompts, events: events)
            let left = Score.hits(leave, ["app in background"], prompts: prompts, events: events)
            // How long the app was in the background before it knew why.
            let delays = events.filter { $0.name == "locked" }.compactMap { lock in
                events.last { $0.name == "app in background" && $0.time <= lock.time }.map { lock.time - $0.time }
            }
            return "The app noticed a lock \(right) of \(s.lockRounds) times. Leaving looked like a lock \(wrong) of \(s.lockRounds) times. It noticed leaving \(left) of \(s.lockRounds) times. \(delays.max().map { "It took up to \($0.short) s to know it was a lock. " } ?? "")\(right == s.lockRounds && wrong == 0 && left == s.lockRounds ? "It can tell them apart." : "It cannot tell them apart every time.")"
        }
        if choice == locked { try r.tone.start() }
        try await r.announce(choice == locked ? "Lock the phone now, and leave it locked until I say done" : "Put the phone in your pocket now. \(choice)")
        r.show("Recording for \(Int(s.pocketMinutes)) minutes")
        let from = r.recording.nowWithSleep, start = r.recording.now
        try await r.wait(s.pocketMinutes * 60)
        let gap = Score.largestGap(r.recording.arrivals, from: from, to: r.recording.nowWithSleep)
        let end = r.recording.now
        try await r.announce("Done")
        let dark = Score.timeOn(choice == locked ? "locked" : "covered", choice == locked ? "unlocked" : "clear", events: r.recording.events, from: start, to: end)
        return "\(verdict(gap <= s.gapLimit)): largest gap \(gap.short) s, the limit is \(s.gapLimit.short) s. \(choice == locked ? "Locked" : "Screen dark") for \((dark / 60).short) of \(((end - start) / 60).short) minutes. If that is much less, the test does not count."
    }

    // MARK: T-02

    /// The voice asks, so the answer is never in its own words: the microphone may hear the voice too.
    private static let questions: [(ask: String, answer: [String])] = [
        ("What day comes after Monday?", ["tuesday"]), ("What is the opposite of hot?", ["cold"]), ("What colour is grass?", ["green"]),
        ("What is two plus two?", ["four", "4"]), ("What do bees make?", ["honey"]), ("What is frozen water called?", ["ice"]),
        ("Which animal says meow?", ["cat", "cats"]), ("What is the opposite of left?", ["right"]), ("Which star gives us daylight?", ["sun"]),
        ("What month comes after March?", ["april"]),
    ]

    static let t02 = TestPage(
        mode: "T-02", title: "T-02 Microphone on",
        todo: "Answer each question out loud with one word. Move your head a little all the time, and listen whether the voice sounds worse.",
        time: "About 90 seconds each.",
        choices: [MicChoice.phone, .airPods, .airPodsHigh].flatMap { ["\($0.rawValue) / in the hand", "\($0.rawValue) / in a pocket"] },
        usesSpeech: true
    ) { r, choice in
        let s = r.settings, mic = MicChoice(rawValue: choice.components(separatedBy: " / ")[0])!
        try await r.announce("The microphone is off. This is the normal sound.")
        try await r.wait(s.micQuietBefore)

        let opened = r.recording.nowWithSleep
        let route = try await r.microphone.open(mic, wait: s.micRouteWait)
        r.recording.add(event: "microphone on: \(route)")
        var heard: Set<Int> = []
        for (i, question) in questions.enumerated() {
            try await r.ask(question.ask)
            if r.microphone.canRecognize {
                try r.microphone.listen { if !Score.heard([question.answer], in: $0).isEmpty { heard.insert(i) } }
            }
            try await r.wait(s.answerTime)
            try r.microphone.stopListening()
        }

        let closed = r.recording.nowWithSleep
        r.microphone.close()
        try r.playOnly()
        r.recording.add(event: "microphone off")
        r.show("The microphone is off again")
        try await r.wait(s.micQuietAfter)
        let end = r.recording.nowWithSleep
        try await r.announce("Done. This is the normal sound again.")

        let gapOn = Score.largestGap(r.recording.arrivals, from: opened, to: closed)
        let gapAfter = Score.largestGap(r.recording.arrivals, from: closed, to: end)
        let words = r.microphone.canRecognize ? "Heard \(heard.count) of \(questions.count) answers." : "This device has no speech to text without the internet, so answers were not counted."
        return "\(verdict(gapOn <= s.gapLimit || gapAfter <= s.gapLimit)): largest gap with the microphone on \(gapOn.short) s, after it closed \(gapAfter.short) s. One of them must stay under \(s.gapLimit.short) s. \(words) Sound: \(route)."
    }

    // MARK: T-03

    static let t03 = TestPage(
        mode: "T-03", title: "T-03 Stem presses",
        todo: "Press the stem of one AirPod as often as the voice says. Do not press at any other time.",
        time: "About 3 minutes each.",
        choices: [MicChoice.off, .phone, .airPods, .airPodsHigh].map(\.rawValue),
        needsHead: false
    ) { r, choice in
        let s = r.settings, mic = MicChoice(rawValue: choice)!
        if mic != .off { r.recording.add(event: "microphone on: \(try await r.microphone.open(mic, wait: s.micRouteWait))") }
        try r.tone.start()
        var random = SystemRandomNumberGenerator()
        let presses = [("press once", Signals.onePress), ("press twice", Signals.twoPresses), ("press three times", Signals.threePresses)]
        try await r.run(.mixed(presses.map(\.0), each: s.tries, pause: s.pause, using: &random))
        try await r.announce("Done")
        return presses.map { say, names in
            let hits = Score.hits(say, names, prompts: r.recording.prompts, events: r.recording.events)
            return "\(verdict(hits == s.tries)): \(say), \(hits) of \(s.tries) reached the app."
        }.joined(separator: "\n")
    }

    // MARK: T-05

    static let t05 = TestPage(
        mode: "T-05", title: "T-05 Camera",
        todo: "Stand the phone upright on a desk, an arm's length away, with your face in front of it. Nod or shake once when you hear it.",
        time: "About 4 minutes.",
        needsHead: false, usesCamera: true
    ) { r, _ in
        let s = r.settings
        var random = SystemRandomNumberGenerator()
        try await r.run(.mixed(["nod", "shake"], each: s.cameraTries, pause: s.pause, using: &random))
        try await r.announce("Done")
        let prompts = r.recording.prompts
        return ["arkit", "vision"].map { source in
            let faces = r.recording.cameras[source] ?? []
            let hits = ["nod", "shake"].map { say in
                prompts.indices.count { i in
                    prompts[i].say == say && Score.movement(in: faces.filter { Score.window(i, prompts).contains($0.time) }, settings: s) == say
                }
            }
            return "\(verdict(hits.allSatisfy { $0 >= s.cameraPass })): \(source == "arkit" ? "ARKit" : "Vision") read \(hits[0]) of \(s.cameraTries) nods and \(hits[1]) of \(s.cameraTries) shakes. \(s.cameraPass) of each are needed. \(Int(Double(faces.count) / r.recording.now)) readings a second."
        }.joined(separator: "\n")
    }

    // MARK: T-06

    static let t06 = TestPage(
        mode: "T-06", title: "T-06 Spatial audio",
        todo: "Sit, look straight ahead and keep your head still until the voice says Done. You hear a tone on the left and on the right.",
        time: "About 80 seconds."
    ) { r, _ in
        let s = r.settings
        try await r.announce("Look straight ahead and keep still")
        var inside: [Double] = [], changes: [Double] = []
        for round in 0..<s.soundRounds {
            try await r.wait(s.silenceTime)
            let on = r.recording.now
            r.recording.add(event: "tone on, \(round % 2 == 0 ? "left" : "right")")
            r.show(round % 2 == 0 ? "Tone on the left" : "Tone on the right")
            try r.tone.start(round % 2 == 0 ? .spatialLeft : .spatialRight)
            try await r.wait(s.soundTime)
            let off = r.recording.now
            // No readings at all in a window is no proof, so it counts as a jump.
            inside.append(Score.largestJump(r.recording.heads, from: on + s.settleTime, to: off) ?? .infinity)
            changes.append(Score.largestJump(r.recording.heads, from: on - s.settleTime, to: on + s.settleTime) ?? .infinity)
            r.tone.stop()
            r.recording.add(event: "tone off")
            r.show("Silence")
        }
        try await r.announce("Done")
        return "\(verdict(inside.allSatisfy { $0 <= s.jumpLimit })): the angles moved at most \(inside.max()!.short) rad while a tone played, the limit is \(s.jumpLimit.short). Around the moment a tone started: \(changes.max()!.short) rad."
    }

    // MARK: T-13

    static let t13 = TestPage(
        mode: "T-13", title: "T-13 One AirPod out",
        todo: "Take out the AirPod the voice names, hold it in your open hand, and put it back when it says so.",
        time: "About 2 minutes."
    ) { r, _ in
        let s = r.settings
        try r.tone.start()
        var random = SystemRandomNumberGenerator()
        let outs = ["take the left one out", "take the right one out"], backs = ["put the left one back", "put the right one back"]
        try await r.run(.inOrder((0..<s.tries).flatMap { [outs[$0 % 2], backs[$0 % 2]] }, pause: s.pause, using: &random))
        try await r.announce("Done")
        let (prompts, events) = (r.recording.prompts, r.recording.events)
        func hits(_ says: [String], _ name: String) -> Int { says.map { Score.hits($0, [name], prompts: prompts, events: events) }.reduce(0, +) }
        // Nobody knows yet which sign iOS gives, so every sign is counted.
        let signs = Set(events.map(\.name)).filter { !$0.hasPrefix("said") }.map { ($0, hits(outs, $0), hits(backs, $0)) }
            .filter { $0.1 > 0 }.sorted { ($0.1, $1.0) > ($1.1, $0.0) }
        let passes = signs.contains { $0.1 == s.tries && $0.2 == 0 }
        let list = signs.map { "\($0.0): \($0.1) of \(s.tries) when one was taken out, \($0.2) of \(s.tries) when it was put back." }
        return (["\(verdict(passes)): a sign must come \(s.tries) of \(s.tries) times when one is out, and never when it is put back."]
                + (list.isEmpty ? ["No sign at all."] : list)).joined(separator: "\n")
    }
}
