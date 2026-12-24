import AVFAudio

/// Says one text at a time, and tells when it began and ended.
@MainActor
final class Voice: NSObject {
    /// Times on the one clock. No start: it was never heard.
    struct Spoken {
        var start: Double?
        var end: Double
        var isComplete: Bool
    }

    private var synthesizer = AVSpeechSynthesizer()
    private var utterance: AVSpeechUtterance?
    private var start: Double?
    private var done: CheckedContinuation<Spoken, Never>?

    /// Always comes back: after `limit` seconds, or when the task is cancelled, what was said counts as cut off.
    func say(_ text: String, limit: Double) async -> Spoken {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        self.utterance = utterance
        start = nil
        let timer = Task {
            try await Task.sleep(for: .seconds(limit))
            cutOff()
        }
        defer { timer.cancel() }
        return await withTaskCancellationHandler {
            await withCheckedContinuation {
                done = $0
                synthesizer.delegate = self
                synthesizer.speak(utterance)
            }
        } onCancel: {
            Task { @MainActor in self.cutOff() }
        }
    }

    /// A voice that was cut off can stay stuck, so the next text gets a new one.
    private func cutOff() {
        guard done != nil else { return }
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer = AVSpeechSynthesizer()
        finish(at: Clock.now, isComplete: false)
    }

    private func finish(at time: Double, isComplete: Bool) {
        done?.resume(returning: Spoken(start: start, end: time, isComplete: isComplete))
        done = nil
        utterance = nil
    }
}

extension Voice: AVSpeechSynthesizerDelegate {
    // iOS may call these on any thread, so the moment is taken first. The utterance is only compared, never read or changed.
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let time = Clock.now, id = ObjectIdentifier(utterance)
        DispatchQueue.main.async { if self.isCurrent(id) { self.start = time } }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let time = Clock.now, id = ObjectIdentifier(utterance)
        DispatchQueue.main.async { if self.isCurrent(id) { self.finish(at: time, isComplete: true) } }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let time = Clock.now, id = ObjectIdentifier(utterance)
        DispatchQueue.main.async { if self.isCurrent(id) { self.finish(at: time, isComplete: false) } }
    }

    private func isCurrent(_ id: ObjectIdentifier) -> Bool { utterance.map { ObjectIdentifier($0) } == id }
}
