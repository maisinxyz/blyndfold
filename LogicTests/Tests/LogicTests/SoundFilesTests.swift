import Foundation
import Testing
@testable import Logic

struct SoundFilesTests {
    private static let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized
    private static let sounds = [Sound.answerNow, .gotIt, .wrong, .pause, .playAgain, .setFinished] + (1...RightStep.count).map { .right(inARow: $0) }

    private func kit(_ sound: Sound) throws -> Data {
        try Data(contentsOf: Self.root.appending(path: "ui-kit/sounds/felt/\(sound.file).wav"))
    }

    @Test(arguments: sounds)
    func theAppShipsTheKitsFilesUnchanged(sound: Sound) throws {
        let app = try Data(contentsOf: Self.root.appending(path: "My App.swiftpm/Resources/\(sound.file).wav"))
        #expect(try kit(sound) == app)
    }

    @Test func theFinalesHitIsFeltWhenItIsHeard() throws {
        // 16 bits, two channels, after the plain 44-byte header the kit's files have.
        let bytes = try [UInt8](kit(.right(inARow: 5)).dropFirst(44))
        let power = stride(from: 0, to: bytes.count - 3, by: 4).map { i -> Double in
            let left = Double(Int16(bitPattern: UInt16(bytes[i]) | UInt16(bytes[i + 1]) << 8))
            let right = Double(Int16(bitPattern: UInt16(bytes[i + 2]) | UInt16(bytes[i + 3]) << 8))
            return left * left + right * right
        }
        let window = 441  // 10 ms
        let starts = Array(stride(from: 0, to: power.count - window, by: 44))
        let loudness = starts.map { power[$0..<$0 + window].reduce(0, +).squareRoot() }
        // The hit stays about as loud for 50 ms, so look for the first moment it is nearly at the top.
        let hit = starts[loudness.firstIndex { $0 > 0.9 * loudness.max()! }!]
        let heard = Double(hit + window / 2) / 44_100  // seconds
        #expect(abs(heard - HapticSettings().hitTime) < 0.01)
    }
}
