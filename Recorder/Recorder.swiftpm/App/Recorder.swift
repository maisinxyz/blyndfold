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
    private(set) var savedHeads = 0

    // What the pages use
    @ObservationIgnored let settings = RecorderSettings()
    @ObservationIgnored let signals: Signals
    @ObservationIgnored let microphone = Microphone()
    @ObservationIgnored let tone: Tone
    @ObservationIgnored private(set) var recording: Recording!   // there from the first line of a page's script to the last
    @ObservationIgnored var plannedPrompts = 0
    var data: RunData { recording.dataSoFar }

    @ObservationIgnored private let sensors = Sensors()
    @ObservationIgnored private let camera = FaceCamera()
    @ObservationIgnored private let voice = Voice()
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
        sensors.onHead = { [weak self] in self?.gotHead($0, arrival: $1) }
        sensors.onShake = { [weak self] in self?.recording?.add(phoneShake: $1, at: $0) }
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
            if Clock.now - sensors.lastArrival > settings.lostAfter { lostHead() }
            try? await Task.sleep(for: .seconds(0.2))
        }
    }

    private func gotHead(_ sample: HeadSample, arrival: Double) {
        if head == nil { recording?.back(at: sample.time) }
        head = sample
        if let recording {
            recording.add(head: sample, arrival: arrival)
            savedHeads = recording.data.heads.count
        }
    }

    private func lostHead() {
        if head != nil { recording?.lost() }
        head = nil
    }

    // MARK: Start and stop

    func start(_ page: Page, choice: String, headphones: String, notes: String) {
        isRunning = true
        result = ""
        file = nil
        savedHeads = 0
        failure = nil
        showing = "Getting ready"
        task = Task {
            do {
                try await prepare(page, choice: choice)
                recording = try Recording(page: page, choice: choice, headphones: headphones, notes: notes)
                recording.onFailure = { self.fail($0) }   // the recording goes away at the end, and this with it
                file = recording.url
                since = .now
                sensors.startPhone(rate: settings.phoneRate)
                if page.isRide {
                    sensors.startActivity()
                    sensors.startLocation()
                }
                let outcome = try await script(page, choice: choice)
                result = Results.text(outcome, page: page, choice: choice, data: data, settings: settings)
            } catch {
                let words = failure ?? (error is CancellationError ? nil : error)
                result = words.map { "Stopped: \($0.localizedDescription)" } ?? "Stopped by hand. "
                // These two may be stopped at any moment, so they still get a result.
                if words == nil, page.isRide, recording != nil {
                    let outcome = page.id == .prompts ? Results.prompts(data, planned: plannedPrompts, settings) : Results.noPrompts(data, settings)
                    result += Results.text(outcome, page: page, choice: choice, data: data, settings: settings)
                }
            }
            if let recording {
                result += "\n" + Results.summary(recording.dataSoFar)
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

    private func prepare(_ page: Page, choice: String) async throws {
        try await sensors.allowMotion()
        if page.isRide { try await sensors.allowLocation() }
        if page.usesCamera { try await FaceCamera.allow() }
        if let mic = Page.microphone(in: choice), mic != .off { try await Microphone.allow(speech: page.usesSpeech) }
        if page.needsHead {
            let end = Clock.now + settings.firstReadingWait
            while head == nil {
                guard Clock.now < end else { throw Problem.other("No readings from the AirPods. Put both in, wait until they are connected, and try again.") }
                try await Task.sleep(for: .seconds(0.1))
            }
            // A reading with a time far from our clock would be left out of the file, or land in the wrong place.
            let now = sensors.lastArrival
            if let head, abs(head.time - now) > settings.clockLimit {
                throw Problem.other("The clocks do not fit. The AirPods say \(head.time.short) s, the phone says \(now.short) s. Nothing was recorded. Tell Claude both numbers.")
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
        try await wait(max(plan.pauses.last ?? 0, settings.pause.upperBound))   // time for the last movement
    }
}
