import AVFAudio
import Combine
import Speech
import os

/// The open microphone. The sound goes only to Apple's speech to text on this device, and is never kept.
@MainActor
final class Microphone {
    var onEvent: (String) -> Void = { _ in }
    private var engine: AVAudioEngine?
    private var choice = MicChoice.off
    private var wait = 0.0
    private let feed = SoundFeed()
    private var restarting: Task<Void, Never>?
    private var watching: Set<AnyCancellable> = []
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    var canRecognize: Bool { recognizer?.supportsOnDeviceRecognition == true }

    init() {
        // iOS stops the engine when the sound goes elsewhere or a call ends, and the AirPods microphone does change it.
        let changed = NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange).map { $0.object as? AVAudioEngine }
        let over = NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .filter { $0.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.ended.rawValue }
            .map { _ in AVAudioEngine?.none }
        changed.merge(with: over).receive(on: DispatchQueue.main).sink { [weak self] engine in
            MainActor.assumeIsolated {
                // The tone has an engine too, and its changes are not ours.
                if let self, self.engine != nil, engine == nil || engine === self.engine { self.goOn() }
            }
        }.store(in: &watching)
    }

    static func allow(speech: Bool) async throws {
        guard await AVAudioApplication.requestRecordPermission() else { throw Problem.refused("Microphone") }
        guard speech else { return }
        let status = await withCheckedContinuation { done in
            SFSpeechRecognizer.requestAuthorization { @Sendable in done.resume(returning: $0) }
        }
        guard status == .authorized else { throw Problem.refused("Speech Recognition") }
    }

    /// Opens it and returns what the sound goes through now, in words.
    func open(_ choice: MicChoice, wait: Double) async throws -> String {
        self.choice = choice
        self.wait = wait
        feed.reset()
        let session = AVAudioSession.sharedInstance()
        let options: AVAudioSession.CategoryOptions = switch choice {
        case .airPods: .allowBluetoothHFP
        case .airPodsHigh: .bluetoothHighQualityRecording
        case .phone, .off: .allowBluetoothA2DP   // the voice stays in the AirPods, the ear is the iPhone
        }
        try session.setCategory(.playAndRecord, options: options)
        try session.setActive(true)
        if let port = session.availableInputs?.first(where: { fits($0) }) { try session.setPreferredInput(port) }
        try await startEngine()
        let input = session.currentRoute.inputs.first
        let high = input?.bluetoothMicrophoneExtension?.highQualityRecording.isEnabled == true
        return "in \(input?.portType.rawValue ?? "nothing")\(high ? " high quality" : ""), out \(session.currentRoute.outputs.first?.portType.rawValue ?? "nothing"), \(Int(session.sampleRate)) Hz"
    }

    private func fits(_ port: AVAudioSessionPortDescription) -> Bool { (port.portType == .builtInMic) == (choice == .phone) }
    private var isRight: Bool { AVAudioSession.sharedInstance().currentRoute.inputs.first.map(fits) == true }

    /// Waits for the right microphone, because the AirPods need a moment to change over. The engine is new each time: an old one remembers
    /// the old sound format, and a tap that does not fit crashes the app.
    private func startEngine() async throws {
        let end = Clock.now + wait
        while !isRight {
            guard Clock.now < end else { throw Problem.other("iOS did not switch to this microphone: \(choice.rawValue). Are the AirPods in?") }
            try await Task.sleep(for: .seconds(0.1))
        }
        engine?.stop()
        let engine = AVAudioEngine()
        self.engine = engine
        let format = engine.inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw Problem.other("The microphone gives no sound. Try again.") }
        // One tap for as long as this engine lives. Without a format of ours it takes the one the microphone has.
        engine.inputNode.installTap(onBus: 0, bufferSize: 4096, format: nil) { @Sendable [feed] buffer, _ in feed.take(buffer) }
        try engine.start()
    }

    private func goOn() {
        restarting?.cancel()
        restarting = Task {
            do {
                try AVAudioSession.sharedInstance().setActive(true)
                try await startEngine()
                onEvent("microphone started again")
            } catch is CancellationError {
            } catch { onEvent("the microphone could not go on: \(error.localizedDescription)") }
        }
    }

    /// The longest time without sound between two moments on the clock that counts sleep. Nil when it is not the chosen microphone any more.
    func largestGap(from: Double, to: Double) -> Double? { isRight ? Score.largestGap(feed.arrivals, from: from, to: to) : nil }

    /// From now on the sound goes to a new speech request. `heard` gets the whole text so far, again and again.
    func listen(_ heard: @escaping @MainActor (String) -> Void) {
        guard canRecognize, let recognizer else { return }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        recognizer.recognitionTask(with: request) { @Sendable result, error in
            let text = result?.bestTranscription.formattedString, problem = error?.localizedDescription
            DispatchQueue.main.async {
                if let text { heard(text) }
                if let problem { self.onEvent("speech to text: \(problem)") }   // also when nothing was said
            }
        }
        feed.give(to: request)
    }

    /// The microphone stays open, but nobody listens. What was said last can still arrive.
    func stopListening() { feed.give(to: nil) }

    func close() {
        restarting?.cancel()
        engine?.stop()
        engine = nil
        feed.give(to: nil)
    }
}

/// Stands between the sound thread and the rest: notes when each piece of sound came, and passes it to whoever listens now.
nonisolated private final class SoundFeed: Sendable {
    private struct State {
        var request: SFSpeechAudioBufferRecognitionRequest?
        var arrivals: [Double] = []
    }
    private let state = OSAllocatedUnfairLock(uncheckedState: State())

    var arrivals: [Double] { state.withLock { $0.arrivals } }

    func reset() { state.withLockUnchecked { $0 = State() } }

    func take(_ buffer: AVAudioPCMBuffer) {
        state.withLockUnchecked {
            $0.arrivals.append(Clock.withSleep)
            $0.request?.append(buffer)
        }
    }

    func give(to request: SFSpeechAudioBufferRecognitionRequest?) {
        state.withLockUnchecked {
            $0.request?.endAudio()
            $0.request = request
        }
    }
}
