import Accelerate

/// Makes short texts of the Phonon voice equally loud. By itself it says one short answer up to 9 dB quieter than the next.
enum Loudness {
    /// The same sound with one gain for all of it, so nothing in it changes but the level.
    static func even(_ samples: [Float], _ settings: PhononSettings) -> [Float] {
        guard let level = level(of: samples, settings) else { return samples }
        return vDSP.multiply(min(settings.level / level, settings.loudest / vDSP.maximumMagnitude(samples)), samples)
    }

    /// How loud the speaking is, without the quiet before, between and after the words. Nil if nobody speaks.
    static func level(of samples: [Float], _ settings: PhononSettings) -> Float? {
        let parts = stride(from: 0, to: samples.count, by: settings.part).map {
            vDSP.rootMeanSquare(samples[$0..<min($0 + settings.part, samples.count)])
        }
        guard let loudest = parts.max(), loudest > settings.silence else { return nil }
        return vDSP.rootMeanSquare(parts.filter { $0 > loudest * settings.speaking })
    }
}
