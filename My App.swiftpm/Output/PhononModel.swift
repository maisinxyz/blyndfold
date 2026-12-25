import Foundation
import Observation
import PhononTTS

/// The voice model on this device: loading it, choosing a voice, and making sound from text.
@MainActor @Observable
final class PhononModel: SpeechMaking {
    private(set) var voice: String
    private(set) var isLoaded = false
    private(set) var isBusy = false
    private(set) var status = "The voice is not loaded yet."
    private(set) var timesFaster: Double?  // seconds of sound made in one second, for the last whole text
    @ObservationIgnored private var phonon: Phonon?

    init(voice: String) { self.voice = voice }

    func load() {
        status = "Loading. The first time takes longer."
        work { [self] in
            let start = ContinuousClock.now
            let isFirst = try await loadModel()
            let seconds: Double = (ContinuousClock.now - start) / .seconds(1)
            status = "Loaded in \(seconds.formatted(.number.precision(.fractionLength(2)))) seconds. "
                + (isFirst ? "This was the first load." : "Not the first load.")
        }
    }

    func use(_ voice: String) {
        guard let phonon else { return self.voice = voice }  // load() takes the voice that is chosen then
        work { [self] in
            try await phonon.setVoice(voice)
            self.voice = voice
            status = "\(voice) is ready."
        }
    }

    private func work(_ action: @escaping () async throws -> Void) {
        isBusy = true
        Task {
            do { try await action() } catch {
                status = "That did not work. \(String(describing: error))"
                AudioSession.log.error("Phonon: \(String(describing: error))")
            }
            isBusy = false
        }
    }

    /// True if this was the first load, when the phone prepares the model for itself. That takes much longer.
    private func loadModel() async throws -> Bool {
        guard let shipped = AppFiles.url("VoiceModel", ext: ""),
              FileManager.default.fileExists(atPath: shipped.appending(path: "bundle.json").path) else {
            throw PhononError(description: "The voice model is missing from this copy of the app. On the Mac, run work/voice-test/get-model.sh and build again.")
        }
        // Away from the main thread: it copies 100 MB, because the phone writes the prepared model beside the copy.
        let (loaded, isFirst) = try await Task.detached {
            let folder = try PhononModels.install(bundled: shipped)
            let isFirst = Phonon.needsCompiling(folder)
            return (try await Phonon.load(models: folder, language: .english), isFirst)
        }.value
        try await loaded.setVoice(voice)
        phonon = loaded
        isLoaded = true
        return isFirst
    }

    func pieces(of text: String) -> AsyncThrowingStream<[Float], any Error>? {
        guard let phonon else { return nil }
        return AsyncThrowingStream { pieces in
            let making = Task {
                do {
                    let stats = try await phonon.speak(text) { pieces.yield($0) }
                    if !Task.isCancelled { timesFaster = stats.realtimeFactor }
                    pieces.finish()
                } catch {
                    AudioSession.log.error("Phonon could not read: \(String(describing: error))")
                    pieces.finish(throwing: error)
                }
            }
            pieces.onTermination = { _ in making.cancel() }
        }
    }
}
