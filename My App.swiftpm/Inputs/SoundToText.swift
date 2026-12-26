import AVFAudio
import Speech

/// Hands the sound of the microphone to speech to text. iOS calls it on its own sound thread, so nothing here is on the main actor.
final class SoundToText: @unchecked Sendable {  // the lock keeps the threads apart
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?

    func connect(to node: AVAudioInputNode, format: AVAudioFormat, bufferSize: UInt32) {
        node.installTap(onBus: 0, bufferSize: bufferSize, format: format) { @Sendable [weak self] buffer, _ in
            self?.add(buffer)
        }
    }

    /// From now on the sound goes here, and the request before it gets no more.
    func send(to new: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock()
        let old = request
        request = new
        lock.unlock()
        old?.endAudio()
    }

    private func add(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }  // only after it is added, so a request never gets sound after its end
        request?.append(buffer)
    }
}

/// What speech to text says, in plain values that may go from its thread to the main one.
struct SpeechReport: Sendable {
    var text = ""  // all of it so far, or nothing
    var isSentenceOver = false
    var isEnd = false       // nothing more comes from this run
    var problem: String?
    var time: TimeInterval  // when it came, in seconds since the phone started

    /// Apple calls the handler on any thread.
    static func handler(_ tell: @escaping @MainActor @Sendable (SpeechReport) -> Void) -> @Sendable (SFSpeechRecognitionResult?, (any Error)?) -> Void {
        { result, error in
            var report = SpeechReport(time: ProcessInfo.processInfo.systemUptime)
            if let result {
                report.text = result.bestTranscription.formattedString
                report.isSentenceOver = result.speechRecognitionMetadata != nil  // Apple adds these numbers at the end of a sentence
                report.isEnd = result.isFinal
            }
            if let error {
                report.isEnd = true
                report.problem = error.localizedDescription
            }
            let news = report
            DispatchQueue.main.async { tell(news) }
        }
    }
}
