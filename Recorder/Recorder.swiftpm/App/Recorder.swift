import AVFAudio
import SwiftUI

/// Runs one recording at a time. Every page uses this same recorder and its one clock.
@MainActor @Observable
final class Recorder {
    // What the screens show
    private(set) var head: HeadSample?                       // nil when there are no readings
    private(set) var faces: [String: HeadSample] = [:]
    private(set) var isRunning = false
    private(set) var showing = ""                            // the prompt, or what is happening now
    private(set) var since = Date.now
    private(set) var result = ""
    private(set) var file: URL?

    // What the pages use
    @ObservationIgnored let settings = RecorderSettings()
    @ObservationIgnored let signals: Signals
    @ObservationIgnored let microphone = Microphone()
    @ObservationIgnored let tone: Tone
    @ObservationIgnored private(set) var recording: Recording!   // there from the first line of a page's script to the last

    @ObservationIgnored private let sensors = Sensors()
    @ObservationIgnored private let camera = FaceCamera()
    @ObservationIgnored private let voice = Voice()
    @ObservationIgnored private var lastHead = 0.0
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var failure: Error?

    init() {
        tone = Tone(hz: settings.toneHz, level: settings.toneLevel)
        weak var me: Recorder?
        signals = Signals { time, name in me?.recording?.add(event: name, at: time) }
        me = self
        let event: (String) -> Void = { [weak self] in self?.recording?.add(event: $0) }
        sensors.onEvent = event
        camera.onEvent = event
        tone.onEvent = event
        microphone.onEvent = event
        sensors.onHead = { [weak self] in self?.gotHead($0) }
        sensors.onDisconnect = { [weak self] in self?.lostHead() }
        sensors.onLine = { [weak self] in self?.recording?.write(at: $0, $1) }
        camera.onFace = { [weak self] source, face in
            self?.faces[source] = face
            self?.recording?.add(camera: source, face)
        }
        camera.onFailure = { [weak self] in self?.fail($0) }
    }

    /// Live head angles, from the moment the app opens. Also notices when the readings stop without a word from iOS.
    func watchHead() async {
        sensors.startHead()
        // Readings asked for before Vince allowed them may never come, so ask again after his answer.
        if (try? await sensors.allowMotion()) != nil { sensors.startHead() }
        while !Task.isCancelled {
            if Clock.now - lastHead > settings.lostAfter { lostHead() }
            try? await Task.sleep(for: .seconds(0.2))
        }
    }

    private func gotHead(_ sample: HeadSample) {
        if head == nil { recording?.back(at: sample.time) }
        lastHead = Clock.now
        head = sample
        recording?.add(head: sample)
    }

    private func lostHead() {
        if head != nil { recording?.lost() }
        head = nil
    }

    // MARK: Start and stop

    func start(_ page: TestPage, choice: String, headphones: String, notes: String) {
        isRunning = true
        result = ""
        file = nil
        failure = nil
        showing = "Getting ready"
        task = Task {
            do {
                try await prepare(page, choice: choice)
                let mode = choice.isEmpty ? page.mode : "\(page.mode): \(choice)"
                recording = try Recording(mode: mode, headphones: headphones, notes: notes)
                recording.onFailure = { self.fail($0) }   // the recording goes away at the end, and this with it
                file = recording.url
                since = .now
                sensors.startPhone(rate: settings.phoneRate)
                if page.isRide {
                    sensors.startActivity()
                    sensors.startLocation()
                }
                result = try await page.script(self, choice)
            } catch {
                let words = failure ?? (error is CancellationError ? nil : error)
                result = words.map { "Stopped: \($0.localizedDescription)" } ?? "Stopped by hand."
            }
            if let recording {
                result += "\n" + summary(of: recording)
                recording.finish(result)
            }
            recording = nil
            cleanUp()
        }
    }

    func stop() { task?.cancel() }

    /// The disk is full, or the camera gave up. What was saved so far stays.
    private func fail(_ error: Error) {
        guard isRunning, failure == nil else { return }
        failure = error
        stop()
    }

    private func prepare(_ page: TestPage, choice: String) async throws {
        try await sensors.allowMotion()
        if page.isRide { try await sensors.allowLocation() }
        if page.usesCamera { try await FaceCamera.allow() }
        if let mic = MicChoice(rawValue: choice.components(separatedBy: " / ")[0]), mic != .off { try await Microphone.allow(speech: page.usesSpeech) }
        if page.needsHead {
            let end = Clock.now + settings.firstReadingWait
            while head == nil {
                guard Clock.now < end else { throw Problem.other("No readings from the AirPods. Put both in, wait until they are connected, and try again.") }
                try await Task.sleep(for: .seconds(0.1))
            }
        }
        try playOnly()
        UIApplication.shared.isIdleTimerDisabled = true
        UIDevice.current.isProximityMonitoringEnabled = !page.usesCamera   // the pocket turns the screen off, as Blyndfold will do
        if page.usesCamera { camera.start() }
        signals.becomeNowPlaying()
    }

    private func cleanUp() {
        sensors.stopRecording()
        camera.stop()
        tone.stop()
        microphone.close()
        try? playOnly()   // gives the microphone back. If iOS says no, the next Start tries again and tells
        UIApplication.shared.isIdleTimerDisabled = false
        UIDevice.current.isProximityMonitoringEnabled = false
        faces = [:]
        showing = ""
        isRunning = false
    }

    private func summary(of recording: Recording) -> String {
        let seconds = recording.now, gap = Score.largestGap(recording.arrivals, from: 0, to: recording.nowWithSleep)
        guard !recording.heads.isEmpty else { return "No head readings in this recording." }
        return "Whole recording: \(Int(seconds)) s, \(recording.prompts.count) prompts, \(Int((Double(recording.heads.count) / seconds).rounded())) head readings a second, largest gap \(gap.short) s, lost \(recording.timesLost) times."
    }

    // MARK: Steps for the pages

    /// Sound out, no microphone.
    func playOnly() throws {
        try AVAudioSession.sharedInstance().setCategory(.playback)
        try AVAudioSession.sharedInstance().setActive(true)
    }

    func wait(_ seconds: Double) async throws { try await Task.sleep(for: .seconds(seconds)) }

    func show(_ words: String) { showing = words }

    /// Says something that is not a movement. Nothing has to be heard for the recording to go on.
    func announce(_ words: String) async throws {
        showing = words
        recording.add(event: "said: \(words)")
        _ = await voice.say(words, limit: settings.voiceLimit)
        try Task.checkCancellation()
    }

    /// Says a prompt and writes it down. A call can cut it off: then it is said again until it was heard.
    func ask(_ say: String) async throws {
        showing = say
        while true {
            let spoken = await voice.say(say, limit: settings.voiceLimit)
            if let start = spoken.start, spoken.isComplete || Task.isCancelled { recording.add(prompt: say, from: start, to: spoken.end) }
            try Task.checkCancellation()
            if spoken.isComplete { return }
            recording.add(event: "prompt cut off: \(say)")
            try await wait(settings.pause.lowerBound)
            try? AVAudioSession.sharedInstance().setActive(true)   // still in the call: the next try is cut off too
        }
    }

    func run(_ plan: PromptPlan) async throws {
        for (say, pause) in zip(plan.says, plan.pauses) {
            try await wait(pause)
            try await ask(say)
        }
        try await wait(settings.pause.upperBound)   // time for the last movement
    }
}

extension Double {
    var short: String { formatted(.number.precision(.fractionLength(2))) }
}
