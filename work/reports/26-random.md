# Task 26: long random runs

2026-12-25. Linux, Swift 6.1.3. Nothing in the app was changed.

**Result: one new small finding.** No crash, no hang, no answer lost or counted twice, no way back to an answered question.

| Code | Seeds | Processes | Rounds finished | Answers | Practice | Kills (in a round) | Time |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fb69f87, before the saving fixes | 1001-2200 | 40 | 14,452 | 66,628 | 9,385 | 8,811 (6,466) | 5 min 9 s |
| 990bdd6, with 156f0c1, 95fdda2, b620d64 | 3001-3900 | 30 | 10,712 | 49,609 | 6,908 | 6,613 (4,935) | 3 min 31 s |

- No seed broke a rule in either run. In the first one, 4 of 40 processes still ended red: the pocket mode nod had not come up in their 30 seeds. It comes up more often now, so seeds do not play the same steps in the two rows.
- Both ran with 56 GB free. Runs from the minutes when the disk was full are not counted.

## How to run it
`RandomRunTests.swift`: 10 seeds in the suite, about 2 s. The long run, in `LogicTests/`, 30 seeds per process, at most 30 s each here:

```bash
swift build --build-tests
seq 3001 30 3900 | xargs -P 3 -I{} env BLYND_RANDOM_FROM={} BLYND_RANDOM_COUNT=30 swift test --skip-build --filter RandomRunTests
```

A failure prints the seed, the step, the rule and the last 30 steps. After a crash, the last "random seed" line is the seed.

**The checks can fail** (on fb69f87, each broken alone, then restored): practice counted as a first try; no pause after the second silence; three hard cards allowed. The short run caught all three.

## Finding 1. Only the missed cards, before the set was ever finished: hard cards are not spaced (small)
- **Steps:** a set that was never finished. Miss cards 1 to 3 and skip card 4 in a picked round. Start the set, choose only the missed.
- **Expected:** 3.4 Card order [S]: never more than two hard cards in a row if an easier one is left.
- **Actual:** the three hard cards come first, in the order of the set. After leaving and Continue, the same round is spaced.
- **Where:** `Logic/SessionEngineStartAndEnd.swift:39-42`. The round becomes `missedOnly` but keeps `inSetOrder` of the whole set.
- **Reach:** by reading, the app of today offers Continue there. It needs picked rounds from Stats.
- **Smallest fix:** `request.inSetOrder = false` after line 40. Tried on 990bdd6: the test below and the whole suite pass.
- **Seeds:** 23 (step 83) and 1427 (step 108) on fb69f87, with an earlier version of the test. The committed test leaves this case out (`isUnspaced`). Remove that after the fix.

Known and also left out: F3 of `26-rules.md`, the first card after Continue when cards or their difficulty changed.

## Not covered
- A kill between two file writes (`SavingUnderStressTests`), flipping on Study (module 9), flashcards being asked (module 6), Reset stats, dates and time zones (`26-days.md`).
- That practice comes after 3 to 5 other cards (`SessionGapTests`). Here only: at most twice, and only missed cards.

## The failing test
```swift
import Foundation
import Testing
@testable import Logic

@MainActor
struct ProbeTests {
    /// 3.4 Card order: only the missed cards is not the first time through the set, so hard cards are spaced.
    @Test func onlyTheMissedAreSpacedBeforeTheSetWasEverFinished() throws {
        let folder = try TestFolder(), set = testSet("Biology", cards: 5), clock = FakeClock(), log = OutputLog()
        let keeper = SessionKeeper(store: Store(folder: folder.url, starterSets: [set]), date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) },
                                   calendar: { Calendar(identifier: .gregorian) })
        let engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: 1)), keeper: keeper)
        let hard = Set(set.cards.prefix(3).map(\.id))
        // Picked in Stats: cards 1 to 3 wrong (0.75, hard), card 4 skipped (0.6, not hard). Card 5 is not touched.
        engine.start(try #require(keeper.pickedRound(of: Set(set.cards.prefix(4).map(\.id)))))
        while engine.state.phase != .finished {
            let isHard = hard.contains(engine.state.card!.id)
            if engine.state.isPractice || isHard { engine.tapAnswer(engine.state.isPractice ? 0 : 1) } else { engine.skip() }
            clock.advance(1.1)
        }
        engine.exit()
        // The first round of the set asks, and the user takes only the missed.
        engine.start(try #require(keeper.newRound(of: set.id)))
        engine.chooseScope(onlyMissed: true)
        var asked: [Bool] = []
        while engine.state.phase == .question {
            asked.append(hard.contains(engine.state.card!.id))
            engine.tapAnswer(0)
            clock.advance(1.1)
        }
        #expect(asked.firstIndex(of: false)! <= 2, "hard: \(asked)")
    }
}
```
