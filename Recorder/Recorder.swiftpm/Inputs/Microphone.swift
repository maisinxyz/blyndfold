import AVFAudio
import Speech

nonisolated enum MicChoice: String, CaseIterable {
    case off = "No microphone", phone = "iPhone microphone", airPods = "AirPods microphone", airPodsHigh = "AirPods microphone, high quality"
}

/// The open microphone. The sound goes only to Apple's speech to text on this device, and is never kept.
@MainActor
final class Microphone {
    var onEvent: (String) -> Void = { _ in }
    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var tasks: [SFSpeechRecognitionTask] = []
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    var canRecognize: Bool { recognizer?.supportsOnDeviceRecognition == true }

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
        let session = AVAudioSession.sharedInstance()
        let options: AVAudioSession.CategoryOptions = switch choice {
        case .airPods: .allowBluetoothHFP
        case .airPodsHigh: .bluetoothHighQualityRecording
        case .phone, .off: .allowBluetoothA2DP   // the voice stays in the AirPods, the ear is the iPhone
        }
        try session.setCategory(.playAndRecord, options: options)
        try session.setActive(true)
        func fits(_ port: AVAudioSessionPortDescription) -> Bool { (port.portType == .builtInMic) == (choice == .phone) }
        if let port = session.availableInputs?.first(where: fits) { try session.setPreferredInput(port) }
        // The AirPods need a moment to change over.
        let end = Clock.now + wait
        while session.currentRoute.inputs.first.map(fits) != true {
            guard Clock.now < end else { throw Problem.other("iOS did not switch to this microphone: \(choice.rawValue). Are the AirPods in?") }
            try await Task.sleep(for: .seconds(0.1))
        }

        let engine = AVAudioEngine()   // a new one each time, because an old one remembers the old sound format
        self.engine = engine
        try tap(engine, into: nil)
        try engine.start()
        let input = session.currentRoute.inputs.first
        let high = input?.bluetoothMicrophoneExtension?.highQualityRecording.isEnabled == true
        return "in \(input?.portType.rawValue ?? "nothing")\(high ? " high quality" : ""), out \(session.currentRoute.outputs.first?.portType.rawValue ?? "nothing"), \(Int(session.sampleRate)) Hz"
    }

    /// From now on the sound goes to a new speech request. `heard` gets the whole text so far, again and again.
    func listen(_ heard: @escaping @MainActor (String) -> Void) throws {
        guard let engine, let recognizer else { return }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        try tap(engine, into: request)
        self.request = request
        tasks.append(recognizer.recognitionTask(with: request) { @Sendable result, error in
            let text = result?.bestTranscription.formattedString, problem = error?.localizedDescription
            DispatchQueue.main.async {
                if let text { heard(text) }
                if let problem { self.onEvent("speech to text: \(problem)") }   // also when nothing was said
            }
        })
    }

    /// The microphone stays open, but nobody listens. What was said last can still arrive.
    func stopListening() throws {
        request?.endAudio()
        request = nil
        if let engine { try tap(engine, into: nil) }
    }

    func close() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        request?.endAudio()
        request = nil
        tasks.removeAll { $0.state == .completed }
    }

    private func tap(_ engine: AVAudioEngine, into request: SFSpeechAudioBufferRecognitionRequest?) throws {
        let input = engine.inputNode, format = input.outputFormat(forBus: 0)
        // A tap with an empty format crashes the app.
        guard format.sampleRate > 0, format.channelCount > 0 else { throw Problem.other("The microphone gives no sound. Try again.") }
        nonisolated(unsafe) let request = request   // made for this: Apple's own example fills it from the sound thread
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { @Sendable buffer, _ in request?.append(buffer) }
    }
}
