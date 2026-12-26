import AVFAudio
import Combine
import Speech

/// The microphone and Apple's speech to text, on this device only. Nothing is sent or saved (D-73).
/// It keeps the promises of `Listening`. It never changes the sound session: `AudioSession.recordsToo` must be on before.
@MainActor
final class SpeechListener: Listening {
    /// One listen().
    private struct Listen {
        var heard = HeardText()
        var restarts = SpeechRestarts()
        var isReopened = false  // see routeChanged()
        let whenHeard: (String) -> Void
        let whenDone: (ListeningEnd) -> Void
    }

    private let settings = ListeningSettings()
    private lazy var recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))  // made late, so the app starts quickly
    private let sound = SoundToText()
    private var listen: Listen?  // nil when the microphone is closed
    private var input: (engine: AVAudioEngine, opened: TimeInterval)?
    private var task: SFSpeechRecognitionTask?
    /// Speech to text runs once or more in one listen(). What comes from any run but the newest is late and does nothing.
    private var run = 0
    private var runHeardText = false
    private var watching: Set<AnyCancellable> = []

    init() {
        AudioSession.causes.sink { [weak self] _ in self?.close(.cutOff) }.store(in: &watching)
        NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange)
            .receive(on: DispatchQueue.main)  // letting go of an engine inside its own message can hang the app
            .sink { [weak self] message in
                if let engine = message.object as? AVAudioEngine, engine === self?.input?.engine { self?.routeChanged() }
            }
            .store(in: &watching)
    }

    // MARK: Permission

    var access: ListeningAccess {
        guard recognizer?.supportsOnDeviceRecognition == true else { return .no }  // never a server
        let microphone = AVAudioApplication.shared.recordPermission, speech = SFSpeechRecognizer.authorizationStatus()
        if microphone == .granted, speech == .authorized { return .ready }
        let canAsk = (microphone == .undetermined || microphone == .granted) && (speech == .notDetermined || speech == .authorized)
        return canAsk ? .notAsked : .no
    }

    func askForAccess(whenDone: @escaping () -> Void) {
        Task {
            // After a no the second box would be for nothing. iOS shows no box for what it asked before.
            if await AVAudioApplication.requestRecordPermission() { await Self.askForSpeech() }
            whenDone()
        }
    }

    /// Not on the main actor, because iOS answers on any thread.
    private nonisolated static func askForSpeech() async {
        await withCheckedContinuation { (answer: CheckedContinuation<Void, Never>) in
            SFSpeechRecognizer.requestAuthorization { _ in answer.resume() }
        }
    }

    // MARK: Listening

    func listen(whenHeard: @escaping (_ text: String) -> Void, whenDone: @escaping (ListeningEnd) -> Void) {
        stop()
        listen = Listen(whenHeard: whenHeard, whenDone: whenDone)
        if openInput() { startRun() } else { close(.failed) }
    }

    func stop() { close(.stopped) }

    private func close(_ end: ListeningEnd) {
        guard let old = listen else { return }
        listen = nil
        run += 1
        closeInput()
        task?.cancel()
        task = nil
        sound.send(to: nil)
        Task { old.whenDone(end) }  // a moment later, never before listen() or stop() returns
    }

    // MARK: The microphone

    /// A new engine every time, because an old one can still have the format of another microphone.
    private func openInput() -> Bool {
        let engine = AVAudioEngine()
        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        // Without a microphone these are 0, and then installTap would crash the app. So it would when the two rates differ.
        guard format.channelCount > 0, format.sampleRate > 0, format.sampleRate == node.inputFormat(forBus: 0).sampleRate else {
            AudioSession.log.error("No microphone: \(format.channelCount) channels, \(format.sampleRate) samples a second")
            return false
        }
        sound.connect(to: node, format: format, bufferSize: settings.bufferSize)
        do {
            engine.prepare()
            try engine.start()
            input = (engine, ProcessInfo.processInfo.systemUptime)
            return true
        } catch {
            node.removeTap(onBus: 0)
            AudioSession.log.error("Could not open the microphone: \(error.localizedDescription)")
            return false
        }
    }

    private func closeInput() {
        input?.engine.inputNode.removeTap(onBus: 0)
        input?.engine.stop()
        input = nil
    }

    /// iOS stops an engine when the sound goes another way. Opening the microphone can do that itself. That may not pause the
    /// session, so it is opened again, once. Later or a second time it means that the microphone was taken away.
    private func routeChanged() {
        guard let input, let listen, !input.engine.isRunning else { return }
        let isOwn = !listen.isReopened && ProcessInfo.processInfo.systemUptime - input.opened < settings.ownChange
        closeInput()
        guard isOwn, openInput() else { return close(.cutOff) }
        self.listen?.isReopened = true
        self.listen?.heard.pieceIsOver()
        startRun()  // the sound may have another format now, and one request takes only one
    }

    // MARK: Speech to text

    /// The microphone stays open meanwhile. While this waits, the request keeps the sound, so nothing said is lost.
    private func startRun(after wait: Double = 0) {
        run += 1
        task?.cancel()
        runHeardText = false
        let number = run
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        sound.send(to: request)
        guard wait > 0 else { return start(request, number) }
        Task {
            try? await Task.sleep(for: .seconds(wait))
            start(request, number)  // does nothing if the microphone closed meanwhile
        }
    }

    private func start(_ request: SFSpeechAudioBufferRecognitionRequest, _ number: Int) {
        guard number == run else { return }
        guard let recognizer, recognizer.supportsOnDeviceRecognition else { return close(.failed) }
        let started = ProcessInfo.processInfo.systemUptime
        task = recognizer.recognitionTask(with: request, resultHandler: SpeechReport.handler { [weak self] report in
            self?.take(report, of: number, started: started)
        })
    }

    private func take(_ report: SpeechReport, of number: Int, started: TimeInterval) {
        guard number == run else { return }
        if !report.text.isEmpty { runHeardText = true }
        if listen?.heard.hear(report.text, at: report.time) == true, let listen {
            listen.whenHeard(listen.heard.text)
            guard number == run else { return }  // whoever listens may have closed the microphone just now
        }
        if report.isSentenceOver { listen?.heard.pieceMayBeOver() }
        if report.isEnd { runEnded(report, lasted: report.time - started) }
    }

    /// Apple gives up in silence, or fails. The engine decides how long to listen, so speech to text starts again.
    private func runEnded(_ report: SpeechReport, lasted: Double) {
        if let problem = report.problem { AudioSession.log.info("Speech to text ended: \(problem)") }
        listen?.heard.pieceIsOver()
        guard let wait = listen?.restarts.wait(afterText: runHeardText, lasted: lasted) else {
            // It does not work any more. What was heard before that is still the answer.
            return close(listen?.heard.text.isEmpty == false ? .finished : .failed)
        }
        startRun(after: wait)
    }
}
