import Testing
@testable import Logic

/// The promises of the Phonon voice, in any order of what can happen. The same seeds every time.
@MainActor
struct PhononRandomTests {
    @Test func everyTextReportsOnceAndNothingIsLeftBehind() async {
        for seed in 1...UInt64(10) { await run(seed) }
    }

    private func run(_ seed: UInt64) async {
        var random = RepeatingRandom(state: seed)
        let maker = FakeMaker(), player = FakePlayer(), clock = FakeClock()
        let voice = PhononVoice(maker: maker, player: player, clock: clock)
        let texts = ["A", "B", "Which part of a cell releases energy?", "Which part of a cell makes proteins?"]
        let sound = [Float](repeating: 0.02, count: 20)
        var reports: [Int] = []  // for each text that was asked for
        for step in 1...40 {
            let played = player.added.count, starts = player.starts.count
            var isStopped = false
            switch Int.random(in: 0...10, using: &random) {
            case 0...2:
                let number = reports.count
                reports.append(0)
                voice.speak(texts.randomElement(using: &random)!, in: .both) { _ in reports[number] += 1 }
                #expect(reports[number] == 0, "seed \(seed), step \(step)")
                if Bool.random(using: &random) { voice.prepare(texts.randomElement(using: &random)!, pause: 0.5) }
            case 3:
                voice.stop()
                isStopped = true
            case 4:
                player.onLost(Bool.random(using: &random))
                isStopped = true
            case 5: maker.makings.randomElement(using: &random)?.yield(sound)
            case 6, 7:
                maker.making?.yield(sound)
                maker.making?.finish()
            case 8: clock.advance([0.1, 3, 31].randomElement(using: &random)!)
            default: player.hear()
            }
            if isStopped {
                await settle()
                #expect(maker.ended == maker.texts.count, "seed \(seed), step \(step)")
                maker.makings.forEach { $0.yield(sound) }
                await settle()
                #expect(player.added.count == played && player.starts.count == starts, "seed \(seed), step \(step)")
            } else if Bool.random(using: &random) { await settle() }
        }
        voice.stop()
        await settle()
        let played = player.added.count
        #expect(maker.ended == maker.texts.count, "seed \(seed)")
        maker.makings.forEach { $0.yield(sound) }
        await settle()
        #expect(player.added.count == played, "seed \(seed)")
        #expect(reports.allSatisfy { $0 == 1 }, "seed \(seed)")
    }
}
