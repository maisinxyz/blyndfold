import AVFAudio
import Foundation

/// What each page does. The texts are in `Page`, the results in `Results`.
extension Recorder {
    func script(_ page: Page, choice: String) async throws -> Outcome {
        let s = settings
        var random = SystemRandomNumberGenerator()
        switch page.id {
        case .check:
            try await run(.check(s, using: &random))
            try await announce("Done")
            return Results.check(data, s)

        case .prompts:
            // Silence, so iOS does not put the app to sleep when the phone gets locked by mistake.
            try tone.start(.silent)
            let plan = PromptPlan.mixed(choice == Page.bus ? PromptPlan.busMovements : PromptPlan.movements, each: s.promptsOfEach, pause: s.pause, using: &random)
            plannedPrompts = plan.says.count
            try await run(plan)
            try await announce("Done")
            return Results.prompts(data, planned: plannedPrompts, s)

        case .noPrompts:
            try tone.start(.silent)
            show("Recording")
            while true { try await wait(60) }   // ends with Stop

        case .t01: return try await screenOff(choice)
        case .t02: return try await microphoneOn(choice)

        case .t03:
            let mic = MicChoice(rawValue: choice)!
            if mic != .off { recording.add(event: "microphone on: \(try await microphone.open(mic, wait: s.micRouteWait))") }
            let from = Clock.withSleep
            try tone.start(.middle)
            try await run(.mixed(Results.stems.map(\.say), each: s.tries, pause: s.pause, using: &random))
            let micGap = microphone.largestGap(from: from, to: Clock.withSleep)
            try await announce("Done")
            return Results.stemPresses(data, usesMic: mic != .off, micGap: micGap, s)

        case .t05:
            try await run(.mixed(["nod", "shake"], each: s.cameraTries, pause: s.pause, using: &random))
            try await announce("Done")
            return Results.camera(data, s)

        case .t06: return try await spatialAudio()

        case .t13:
            try tone.start(.middle)
            try await run(.oneOut(s, using: &random))
            try await announce("Done")
            return Results.oneOut(data, s)
        }
    }

    // MARK: T-01

    private func screenOff(_ choice: String) async throws -> Outcome {
        let s = settings, locked = choice == Page.locked
        if choice == Page.lockOrLeave {
            var random = SystemRandomNumberGenerator()
            try tone.start(.middle)   // the sound keeps the app awake, so it can notice both
            try await run(.lockOrLeave(s, using: &random))
            try await announce("Done")
            return Results.lockOrLeave(data, s)
        }
        if locked { try tone.start(.middle) }
        try await announce(locked ? "Lock the phone now, and leave it locked until I say done" : "Put the phone in your pocket now. \(choice)")
        show("Recording for \(Int(s.pocketMinutes)) minutes")
        let from = recording.now, fromWithSleep = recording.nowWithSleep
        try await wait(s.pocketMinutes * 60)
        let to = recording.now, toWithSleep = recording.nowWithSleep
        try await announce("Done")
        return Results.screenOff(data, locked: locked, from: from, to: to, fromWithSleep: fromWithSleep, toWithSleep: toWithSleep, s)
    }

    // MARK: T-02

    /// The voice asks, so the answer is never in its own words: the microphone may hear the voice too.
    private static let questions: [(ask: String, answer: [String])] = [
        ("What day comes after Monday?", ["tuesday"]), ("What is the opposite of hot?", ["cold"]), ("What colour is grass?", ["green"]),
        ("What is two plus two?", ["four", "4"]), ("What do bees make?", ["honey"]), ("What is frozen water called?", ["ice"]),
        ("Which animal says meow?", ["cat", "cats"]), ("What is the opposite of left?", ["right"]), ("Which star gives us daylight?", ["sun"]),
        ("What month comes after March?", ["april"]),
    ]

    private func microphoneOn(_ choice: String) async throws -> Outcome {
        let s = settings, mic = Page.microphone(in: choice)!
        try await announce("The microphone is off. This is the normal sound.")
        try await wait(s.micQuietBefore)

        let opened = recording.nowWithSleep
        let route = try await microphone.open(mic, wait: s.micRouteWait)
        recording.add(event: "microphone on: \(route)")
        let from = Clock.withSleep
        var heard: Set<Int> = []
        for (i, question) in Self.questions.enumerated() {
            try await ask(question.ask)
            microphone.listen { if !Score.heard([question.answer], in: $0).isEmpty { heard.insert(i) } }
            try await wait(s.answerTime)
            microphone.stopListening()
        }

        let micGap = microphone.largestGap(from: from, to: Clock.withSleep)
        let closed = recording.nowWithSleep
        microphone.close()
        try playOnly()
        recording.add(event: "microphone off")
        show("The microphone is off again")
        try await wait(s.micQuietAfter)
        let end = recording.nowWithSleep
        try await announce("Done. This is the normal sound again.")
        return Results.microphone(data, opened: opened, closed: closed, end: end, heard: microphone.canRecognize ? heard.count : nil,
                                  of: Self.questions.count, route: route, micGap: micGap, s)
    }

    // MARK: T-06

    private func spatialAudio() async throws -> Outcome {
        let s = settings
        try await announce("Look straight ahead and keep still")
        try await wait(s.settleTime)
        let quiet = recording.now
        try await wait(s.quietFirst)
        let silence = quiet..<recording.now
        var tones: [Results.ToneTime] = []
        for round in 0..<s.soundRounds {
            if round > 0 { try await wait(s.silenceTime) }
            let side = round % 2 == 0 ? "left" : "right", on = recording.now
            recording.add(event: "tone on, \(side)")
            show("Tone on the \(side)")
            try tone.start(round % 2 == 0 ? .spatialLeft : .spatialRight)
            try await wait(s.soundTime)
            tones.append(.init(on: on, off: recording.now, output: AVAudioSession.sharedInstance().currentRoute.outputs.first?.portType.rawValue ?? "nothing"))
            tone.stop()
            recording.add(event: "tone off")
            show("Silence")
        }
        try await announce("Done")
        return Results.spatialAudio(data, quiet: silence, tones: tones, s)
    }
}
