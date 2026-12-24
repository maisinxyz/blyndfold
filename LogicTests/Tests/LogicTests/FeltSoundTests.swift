import Foundation
import Testing
@testable import Logic

struct FeltSoundTests {
    private let felt = FeltSettings()
    private static let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized

    /// The samples of a 16-bit WAV with the plain 44-byte header the kit's files have.
    private func samples(of file: String) throws -> [Double] {
        let bytes = try [UInt8](Data(contentsOf: Self.root.appending(path: "ui-kit/sounds/felt/\(file).wav")).dropFirst(44))
        return stride(from: 0, to: bytes.count, by: 2).map { Double(Int16(bitPattern: UInt16(bytes[$0]) | UInt16(bytes[$0 + 1]) << 8)) / 32768 }
    }

    /// How strong one pitch is in the sound.
    private func strength(of pitch: Double, in sound: [Float]) -> Double {
        var a = 0.0, b = 0.0
        for (i, sample) in sound.enumerated() {
            let turn = 2 * Double.pi * pitch * Double(i) / felt.sampleRate
            a += Double(sample) * cos(turn)
            b += Double(sample) * sin(turn)
        }
        return (a * a + b * b).squareRoot()
    }

    @Test func theFirstNoteIsTheSameAsTheRealFile() throws {
        let real = try samples(of: "right")
        let made = FeltSound.right(inARow: 1).map(Double.init)
        #expect(made.count == real.count)
        let furthest = zip(made, real).map { abs($0 - $1) }.max() ?? 1
        #expect(furthest < 0.0001)  // about the smallest step a 16-bit file can hold
    }

    @Test(arguments: [(1, 1174.66), (2, 1318.51), (3, 1479.98), (4, 1760), (5, 1975.53), (6, 1975.53), (40, 1975.53)])
    func theNoteClimbsAndStaysAtB6(inARow: Int, pitch: Double) {
        let sound = FeltSound.right(inARow: inARow)
        let strongest = felt.climb.max { strength(of: $0, in: sound) < strength(of: $1, in: sound) }
        #expect(strongest == pitch)
        // The quick first note is there too, at 0.75 times the pitch, and not at another place.
        #expect(strength(of: 0.75 * pitch, in: sound) > 2 * strength(of: 0.65 * pitch, in: sound))
    }

    @Test func everyNoteIsAsLongAndAboutAsLoudAsTheFirst() {
        func loudness(_ sound: [Float]) -> Float { (sound.reduce(0) { $0 + $1 * $1 } / Float(sound.count)).squareRoot() }
        let first = FeltSound.right(inARow: 1)
        for n in 2...6 {
            let sound = FeltSound.right(inARow: n)
            #expect(sound.count == first.count)
            #expect(abs(loudness(sound) / loudness(first) - 1) < 0.1)
            #expect(sound.allSatisfy { abs($0) <= 0.9 })
            #expect(abs(sound.last ?? 1) < 0.001)  // no click at the end
        }
    }

    @Test func aNumberBelowOneIsTheFirst() {
        #expect(FeltSound.right(inARow: 0) == FeltSound.right(inARow: 1))
        #expect(FeltSound.right(inARow: -3) == FeltSound.right(inARow: 1))
    }

    @Test(arguments: [Sound.answerNow, .gotIt, .right(inARow: 1), .wrong, .pause, .playAgain, .setFinished])
    func theAppShipsTheKitsFilesUnchanged(sound: Sound) throws {
        let kit = try Data(contentsOf: Self.root.appending(path: "ui-kit/sounds/felt/\(sound.file).wav"))
        let app = try Data(contentsOf: Self.root.appending(path: "My App.swiftpm/Resources/\(sound.file).wav"))
        #expect(kit == app)
    }
}
