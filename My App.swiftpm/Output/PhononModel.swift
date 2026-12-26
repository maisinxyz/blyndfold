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
    var isCalmLoaded: Bool { calm != nil }
    @ObservationIgnored private var phonon: Phonon?
    /// A second copy, only for texts with a temperature. Phonon cannot tell or restore the model's own temperature,
    /// so the first copy never gets another one.
    private var calm: Phonon?
    @ObservationIgnored private var calmMaking: Task<Void, Never>?  // the last one

    init(voice: String) { self.voice = voice }

    func load() {
        guard !isBusy, !isLoaded else { return }  // a second load would work on the same files
        status = "Loading. The first time takes longer."
        work { [self] in
            let start = ContinuousClock.now
            let isFirst = try await loadModel()
            let seconds: Double = (ContinuousClock.now - start) / .seconds(1)
            status = "Loaded in \(seconds.formatted(.number.precision(.fractionLength(2)))) seconds. "
                + (isFirst ? "This was the first load." : "Not the first load.")
            let settings = PhononSettings()
            if settings.shortWay.temperature(settings) != nil { try await loadCalmCopy() }
        }
    }

    /// After load(). Until it is done, and when it fails, the first copy says the calm texts too, as it says all others.
    func loadCalm() {
        status = "Loading the calm copy."
        work { [self] in
            try await loadCalmCopy()
            status = "The calm copy is ready."
        }
    }

    func use(_ voice: String) {
        guard let phonon else { return self.voice = voice }  // load() takes the voice that is chosen then
        work { [self] in
            do {
                try await phonon.setVoice(voice)
                self.voice = voice
                try await calm?.setVoice(voice)
            } catch {
                calm = nil  // the two copies must never have different voices
                throw error
            }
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
        let first = voice
        // Away from the main thread: it copies 100 MB, because the phone writes the prepared model beside the copy.
        let (loaded, isFirst) = try await Task.detached {
            do { return try await Self.prepareAndLoad(shipped, voice: first) } catch {
                // If the app was closed while it prepared the model, half of it can be left, and Phonon never makes that again.
                // So once more with a new copy. Only Phonon's own files are in that folder.
                let log = await AudioSession.log  // it belongs to the main thread
                log.error("Phonon did not load, trying once more with a new copy: \(String(describing: error))")
                try? FileManager.default.removeItem(at: PhononModels.defaultDirectory)
                return try await Self.prepareAndLoad(shipped, voice: first)
            }
        }.value
        if voice != first { try await loaded.setVoice(voice) }  // another one was chosen while it loaded
        phonon = loaded
        isLoaded = true
        return isFirst
    }

    /// From the folder that the first copy uses. No second try as in loadModel(): that throws this folder away.
    private func loadCalmCopy() async throws {
        let copy = try await Phonon.load(models: PhononModels.defaultDirectory, language: .english)
        var given: String
        repeat {
            given = voice
            try await copy.setVoice(given)
        } while given != voice  // another one was chosen meanwhile
        calm = copy
    }

    private nonisolated static func prepareAndLoad(_ shipped: URL, voice: String) async throws -> (phonon: Phonon, isFirst: Bool) {
        let folder = try PhononModels.install(bundled: shipped)
        let isFirst = Phonon.needsCompiling(folder)  // also true when it is prepared again
        let phonon = try await Phonon.load(models: folder, language: .english)
        try await phonon.setVoice(voice)  // here, because a damaged copy can load and only fail at this
        return (phonon, isFirst)
    }

    func pieces(of text: String, temperature: Float?) -> AsyncThrowingStream<[Float], any Error>? {
        guard let phonon else { return nil }
        let calm = temperature == nil ? nil : calm
        let before = calmMaking
        return AsyncThrowingStream { pieces in
            let making = Task {
                do {
                    if let calm, let temperature {
                        // Setting it and speaking are two steps. Another calm text between them would change the temperature of this one.
                        await before?.value
                        guard !Task.isCancelled else { return }
                        try await calm.setTemperature(temperature)
                    }
                    let stats = try await (calm ?? phonon).speak(text) { pieces.yield($0) }
                    if !Task.isCancelled { timesFaster = stats.realtimeFactor }
                    pieces.finish()
                } catch {
                    AudioSession.log.error("Phonon could not read: \(String(describing: error))")
                    pieces.finish(throwing: error)
                }
            }
            if calm != nil { calmMaking = making }
            pieces.onTermination = { _ in making.cancel() }
        }
    }
}
