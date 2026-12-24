import Foundation
import Testing
@testable import Logic

struct LoudnessTests {
    private let settings = PhononSettings()
    /// A steady tone with quiet before and after it, as in a short answer.
    private func tone(_ height: Float) -> [Float] {
        let quiet = [Float](repeating: 0, count: 4800)
        return quiet + (0..<9600).map { height * sin(Float($0) * 0.1) } + quiet
    }
    private func level(_ samples: [Float]) throws -> Float { try #require(Loudness.level(of: samples, settings)) }

    @Test func quietAndLoudTextsGetTheSameLevel() throws {
        for height in [Float(0.02), 0.1, 0.5] {
            let even = Loudness.even(tone(height), settings)
            #expect(abs(try level(even) / settings.level - 1) < 0.01)
            #expect(even.count == tone(height).count)
        }
    }

    @Test func theQuietAroundTheWordsDoesNotCount() throws {
        #expect(abs(try level(tone(0.1)) / level(Array(tone(0.1)[4800..<14400])) - 1) < 0.01)
    }

    @Test func aHighPeakNeverClips() {
        var samples = tone(0.02)
        samples[9000] = 0.8
        let even = Loudness.even(samples, settings)
        #expect(even.allSatisfy { abs($0) <= settings.loudest + 0.0001 })
        #expect(even[9000] > 0.8)
    }

    @Test func silenceStaysSilence() {
        let none = [Float](repeating: 0, count: 2000), hiss = [Float](repeating: 0.001, count: 2000)
        #expect(Loudness.even(none, settings) == none)
        #expect(Loudness.even(hiss, settings) == hiss)
        #expect(Loudness.even([], settings) == [])
    }
}
