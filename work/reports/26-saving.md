# Task 26, item 3, first half: Store, JSONFile, SessionKeeper

December 24, 2026. Linux, Swift 6.1.3, commit ae4ca62. Nothing in the app was changed.

**Result: 7 new findings: 0 serious, 2 medium, 5 small.** Normal use, with exits and many sittings, is right. All seven need a full disk, a file that cannot be opened, or a kill in the few milliseconds between two writes. Most of them lose or change saved data, so by kind they would be serious. They are weighed lower because they are so rare.
All 371 tests pass (366 old, 5 new).

## Checks
"Kill" means: the folder was copied just before every file write, so each copy is what a kill at that moment leaves. Each copy was opened and played to the end, then compared with a kill before and after the whole step. The write order is sets, app-state, sessions, progress.

| # | Check | Result |
| --- | --- | --- |
| 1 | Kill at 95 points between writes. Whole round: start, answers, practice, Previous question, pause, exit, Continue, last answer, reset. Also: new round in place of an open one, missed round, picked round | **fail**. 69 of 95 give the same as a kill before or after the step. 16 are the known one (last card asked again, twice in Stats). New: 3 times finding 3, twice finding 4, 3 times finding 5. The last 2 are harmless: the round is finished, and its difficulty is counted when the next round of that kind starts |
| 2 | Killed at every write of a round in two sittings with a correction: score, missed cards in the right order, no answer missing | pass |
| 3 | Kill during a correction of a card from an earlier sitting | pass, after Continue the correction can be done again |
| 4 | Kill while a new round takes the place of an open one | pass, old round or new round, never a mix |
| 5 | Leftover half `.new` file next to each of the five files | pass, ignored and later replaced |
| 6 | Empty file, zeros, bad letters, cut off at about 60 places, text behind the end, 200,000 open brackets, version 0, 1.5, 3 and a huge one. For all five files | pass: no crash, user told, the kept copy is the same byte for byte. A file with an invisible mark in front (BOM) is simply read |
| 7 | One value replaced by one of 21 bad ones, removed, or doubled. Files `progress`, `sessions`, `sets`, `settings`, `app-state`, and `sessions` version 1. Then every set was played. 2,920 files played out of 5,017 made (the long files were sampled) | pass, one remark below |
| 8 | In 7: huge, negative and NaN numbers, doubled ids, position before or past the queue, answers for cards not in the queue, two places of one kind, a place whose set is gone, version 1 with a broken finished list | pass, no crash, saving still worked afterwards |
| 9 | Full disk during a round (a real 2 MB disk, full to 0, 4, 37 and 119 KB free), then space again | pass: told, old files stay whole, the next answer saves everything. But see 2 and 7 |
| 10 | App killed while the disk is full | pass as designed: old files open, the answers since then are gone, the user was told |
| 11 | A broken file opened on a full disk | pass, renaming works, copy kept |
| 12 | A folder that cannot be made (its path goes through a normal file), then free again | pass: told, nothing is written in that run, as the words say |
| 13 | `sets.json` or `sessions.json` cannot be opened for one run | **fail**, 1 and 6 |
| 14 | 28,000 random steps in 400 runs against a simple model: whole, missed and picked rounds of one set through each other, exits, kills, cards deleted, added or changed in between. 1,356 corrections, 111 of a card answered two or more sittings ago, 522 replaced rounds, 2,210 finished. After every step: history, missed list and difficulty. At the end of a round: the score | pass, 0 differences |
| 15 | A real iPhone disk, a locked phone, an empty battery during a write | not testable here |
| 16 | Killing the running process with a signal | not run. The folder copies stand for it |
| 17 | Every bad value in every place of the long files in 7 | not run, sampled |

Remark on 7: a place of kind `flipping` in `progress.json` is offered by Continue for ever. The app never writes that kind (`Store/SessionKeeper+Progress.swift:24`), so it is no finding. Module 9 must not start writing it.

## Findings
The tests are in one block at the end. Each fails today. The fixes were not tried.

### 1. A correction can change the history of an older, finished round. Medium
False data, but rare.
- **Steps:** finish round 1. `sessions.json` cannot be opened in the next run (the user is told). Start round 2 in that run and answer a card, then leave. The run after that can open the file. Continue, Previous question, answer the card again.
- **Expected:** round 1 stays as it was. A corrected answer belongs to its own round (3.4 [P]: "A new answer after Previous question replaces it").
- **Actual:** the answer in finished round 1 is overwritten. Every record of round 2's first sitting is missing, so the search takes the newest one it finds with that card.
- **Where:** `Store/SessionKeeper.swift:82-86`. The comment "The newest record with this card is the one of this round" is not true when a record was not saved.
- **Smallest fix:** skip records with `finished`: a round that is still played has none. This does not cover an older round that was left open and replaced. For that, a record would need to know its round, a new field in 4.3 (Vince's yes).
- **Also:** a failed save of only `sessions.json`, followed by a kill, gives the same result. On my full disk both files failed together because of finding 2. **Fixing 2 alone makes 1 more likely, so fix 1 first.**
- **Test:** `aCorrectionNeverChangesAnEarlierRound`

### 2. A failed save keeps the last free space, so the place is not saved either. Medium
- **Steps:** a disk with 37 KB free, `sessions.json` is 279 KB. Answer a card.
- **Expected:** the history does not fit, but the place needs only 2 KB and fits. Both files are "saved at once".
- **Actual:** `sessions.json.new` stays behind with 36,864 bytes, 0 bytes are free, and `progress.json` fails too. If iOS closes the app now, the place and the score of these answers are lost as well. The piece stays until a save works.
- **Output on the 2 MB disk:** `full, answered: free 0 told ["Your past sessions", "Your places and missed cards"] | progress.json.new 0, sessions.json.new 36864`
- **Where:** `Store/JSONFile.swift:53-63`
- **Smallest fix:** when anything in `save` fails, delete the `.new` file, then pass the error on.
- **Test:** `aFailedWriteGivesItsSpaceBack`

### 3. Closed right after the last answer: the round never counts as finished. Small
- **Steps:** answer the last card. The app dies after that answer is saved, before "finished" is.
- **Expected:** all answers are there, so the round is finished and the day counts for the streak (3.9 [S]: "a day counts after one finished round").
- **Actual:** no finished round and no streak day, unless there were five active minutes. Continue is gone, so nothing can repair it, and Set finished never shows. A first round also counts as never done, so the next one is in set order again. The difficulty is counted only when a next round starts. This is worse than the known "asked again".
- **Where:** `Logic/SessionEngineAnswer.swift:123-130` hands over the last answer and the end as two saves. `Store/SessionKeeper+Rounds.swift:26-29` hides a place with nothing left, although the engine could finish it (`Logic/SessionEngineStartAndEnd.swift:67`).
- **Smallest fix:** in the keeper, treat an answer as the end when no new card is left behind it. Then the answer and "finished" are one write.
- **Test:** `closedRightAfterTheLastAnswerIsStillAFinishedRound`

### 4. Reset stats that is cut off looks done, but old misses stay. Small
- **Steps:** Reset stats. The app dies between its two writes.
- **Expected:** no old misses come back (3.9 [S]).
- **Actual:** minutes and streak are 0, so it looks done. The open rounds, the missed cards and the difficulty are still there, and the app asks about the old misses.
- **Where:** `Store/Store.swift:64-65`
- **Smallest fix:** swap the two lines. A cut-off reset then still shows the old numbers, so the user sees it and presses again.
- **Test:** `aResetThatWasCutOffDoesNotLookDone`

### 5. Picked round: a wrong answer can be in the history but never on the missed list. Small
- **Steps:** in a picked round, answer wrong. The app dies between the two writes.
- **Expected:** missed means wrong or skipped, everywhere (3.4 [P]).
- **Actual:** Stats knows the wrong answer, the missed list and the difficulty never do. The known text says "that card is asked again", but a picked round has no Continue, so it is not.
- **Where:** `Store/SessionKeeper.swift:54-55`
- **Smallest fix:** none that is small and good. For picked rounds, write progress first: then the history can miss one answer instead. Or leave it and correct the comment.
- **Test:** `aPickedAnswerInTheHistoryIsAlsoOnTheMissedList`

### 6. `sets.json` cannot be opened once: Continue then damages the place. Small
It cannot happen before module 10, because no set can be edited yet.
- **Steps:** add a card to a starter set, answer it and one more, leave. In the next run `sets.json` cannot be opened, so the app shows the plain starter sets. Press Continue and leave. In the run after that the file opens again.
- **Expected:** the place is as it was. The message says only that changes to the sets are not saved.
- **Actual:** the own card and its answer are gone from the round and its score. The place was repaired to fit the wrong set, and saved.
- **Where:** `Store/Store.swift:54` uses the starter sets, `Store/SessionKeeper+Progress.swift:34-36` saves the place.
- **Smallest fix:** while the sets could not be opened, save no places either. Settle it before module 10.
- **Test:** `setsThatCannotBeOpenedOnceDoNotChangeAPlace`

### 7. A round that ended while the disk was full is not saved when there is space again. Small
- **Steps:** the disk is full, finish a round. The user is told, leaves the app and makes space. They come back, press Done and start the next round, but leave before an answer.
- **Expected:** the app has the round in memory and there is space, so it is saved. No spec says when to try again. The message says "The app tries again at the next change" [P].
- **Actual:** only the next *answer* writes `sessions.json`. If iOS closes the app before that, the round and its streak day are lost.
- **Where:** `Store/Store.swift:77-84`
- **Smallest fix:** when the app is left and opened again, save once more every file that has a `notSaved` problem.
- **Test:** `aRoundThatEndedOnAFullDiskIsSavedWhenThereIsSpaceAgain`

## Questions for Vince
1. If your phone was full when you finished a round, should the app try to save it again as soon as you come back to the app? Built now: it tries again only at your next answer.

## New lasting tests
`LogicTests/Tests/LogicTests/SavingUnderStressTests.swift`: 5 tests, together 2.5 to 3.5 seconds in four of five runs, and 8.7 in one, while other agents used the machine. No mounts, no root.
- `closedBetweenAnyTwoWrites`: accepts the known double answer, and does not check finding 3.
- `aDiskThatIsFullForAWhile`, `oneDamagedValueNeverStopsTheApp`, `aCorrectionTwoSittingsLater`, `roundsOfManySittingsAgainstAModel`.

## Proofs
Output today, 7 tests, all fail:
```text
✘ Test aFailedWriteGivesItsSpaceBack() recorded an issue at ProbeSavingProofTests.swift:90:9: Expectation failed: try folder.names() == ["sessions.json"]
✘ Test aResetThatWasCutOffDoesNotLookDone() recorded an issue at ProbeSavingProofTests.swift:119:9: Expectation failed: !((looksReset → true) && (oldMisses → true) → true)
✘ Test aPickedAnswerInTheHistoryIsAlsoOnTheMissedList() recorded an issue at ProbeSavingProofTests.swift:133:9: Expectation failed: (answer.result == .wrong → true) && (app.store.progress.cards[answer.card]?.missed == true → false)
✘ Test aRoundThatEndedOnAFullDiskIsSavedWhenThereIsSpaceAgain() recorded an issue at ProbeSavingProofTests.swift:171:9: Expectation failed: (open().store.sessions.filter(\.finished).count → 0) == 1
✘ Test aCorrectionNeverChangesAnEarlierRound() recorded an issue at ProbeSavingProofTests.swift:70:9: Expectation failed: (app.store.sessions[0].answers.map(\.result) → [Logic.Result.wrong, Logic.Result.right, Logic.Result.right, Logic.Result.right]) == ([.right, .right, .right, .right] → [Logic.Result.right, Logic.Result.right, Logic.Result.right, Logic.Result.right])
✘ Test closedRightAfterTheLastAnswerIsStillAFinishedRound() recorded an issue at ProbeSavingProofTests.swift:102:9: Expectation failed: (app.store.sessions.last?.finished == true → false) || (app.keeper.continueRound(of: set.id) != nil → false)
✘ Test closedRightAfterTheLastAnswerIsStillAFinishedRound() recorded an issue at ProbeSavingProofTests.swift:103:9: Expectation failed: (StudyDays(sessions: app.store.sessions).bestStreak → 0) == 1
✘ Test setsThatCannotBeOpenedOnceDoNotChangeAPlace() recorded an issue at ProbeSavingProofTests.swift:155:9: Expectation failed: (app.store.progress.places[0].answers.map(\.card) → [0164ECE2-2C63-44A9-BB96-FA43FE60282D]) == ([own.id, set.cards[0].id] → [6DAD9D97-46BF-44DA-88BF-00E3E088056D, 0164ECE2-2C63-44A9-BB96-FA43FE60282D])
✘ Test setsThatCannotBeOpenedOnceDoNotChangeAPlace() recorded an issue at ProbeSavingProofTests.swift:156:9: Expectation failed: app.store.progress.places[0].queue.contains { $0.card == own.id }
✘ Test run with 7 tests failed after 0.251 seconds with 9 issues.
```
Put this in `LogicTests/Tests/LogicTests/`. Do not commit it before the fixes.
```swift
import Foundation
import Testing
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif
@testable import Logic

@MainActor
struct ProbeSavingProofTests {
    /// Every card is true or false, and its right answer is "true".
    @MainActor private final class App {
        let store: Store, keeper: SessionKeeper, engine: SessionEngine, clock: FakeClock
        init(_ folder: URL, _ sets: [StudySet], _ clock: FakeClock, through: (SessionKeeper) -> any SessionKeeping = { $0 }) {
            self.clock = clock
            let log = OutputLog()
            store = Store(folder: folder, starterSets: sets)
            keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: { .current })
            engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                   picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: through(keeper))
        }
        func start(_ request: RoundRequest?) throws { engine.start(try #require(request)) }
        func tap(_ isRight: Bool) {
            clock.advance(5)
            engine.tapAnswer(isRight ? 0 : 1)
            clock.advance(1.1)
        }
        func finish() { for _ in 0..<50 where engine.state.phase == .question { tap(true) } }
        func previous() {
            engine.movement(GestureEvent(gesture: .turnLeft, confidence: 1, start: clock.now, end: clock.now, fromTouch: true,
                                         question: engine.state.question))
        }
    }
    /// The app dies after the last answer is saved, just before `finished` is.
    @MainActor private final class DiesBeforeFinished: SessionKeeping {
        let keeper: SessionKeeper
        init(_ keeper: SessionKeeper) { self.keeper = keeper }
        func keep(_ round: RoundSnapshot, because event: SessionEvent) {
            if case .finished = event { return }
            keeper.keep(round, because: event)
        }
        func nextRound(after round: RoundSnapshot, onlyMissed: Bool) -> RoundRequest? { nil }
    }

    private let folder: TestFolder, clock = FakeClock(), set = testSet("Biology", cards: 4)
    init() throws { folder = try TestFolder() }
    private func open() -> App { App(folder.url, [set], clock) }

    /// Finding 1
    @Test func aCorrectionNeverChangesAnEarlierRound() throws {
        var app = open()
        try app.start(app.keeper.newRound(of: set.id))
        app.finish()  // round 1: all right
        let history = try folder.text("sessions.json")
        try folder.unblock("sessions.json")
        try folder.block("sessions.json")  // for one run it cannot be opened. progress.json can
        app = open()
        #expect(app.store.problems.map(\.kind) == [.notOpened])
        try app.start(app.keeper.newRound(of: set.id))
        app.tap(true)
        app.engine.exit()
        try folder.unblock("sessions.json")
        try folder.write(history, to: "sessions.json")
        app = open()
        try app.start(app.keeper.continueRound(of: set.id))
        app.previous()
        app.tap(false)
        #expect(app.store.sessions[0].finished)
        #expect(app.store.sessions[0].answers.map(\.result) == [.right, .right, .right, .right])
    }

    /// Finding 2. No file of this process may grow over 2,000 bytes, as on a disk with 2,000 bytes left.
    @Test func aFailedWriteGivesItsSpaceBack() throws {
        let file = JSONFile<[String]>(url: folder.file("sessions.json"))
        try file.save(["short"])
        signal(SIGXFSZ, SIG_IGN)
        #if canImport(Glibc)
        let kind = __rlimit_resource_t(1)  // RLIMIT_FSIZE
        #else
        let kind = RLIMIT_FSIZE
        #endif
        var old = rlimit()
        getrlimit(kind, &old)
        var small = rlimit(rlim_cur: 2000, rlim_max: old.rlim_max)
        setrlimit(kind, &small)
        #expect(throws: (any Error).self) { try file.save([String(repeating: "long", count: 1000)]) }
        setrlimit(kind, &old)
        #expect(try folder.text("sessions.json").contains("short"))
        #expect(try folder.names() == ["sessions.json"])
    }

    /// Finding 3
    @Test func closedRightAfterTheLastAnswerIsStillAFinishedRound() throws {
        do {
            let app = App(folder.url, [set], clock) { DiesBeforeFinished($0) }
            try app.start(app.keeper.newRound(of: set.id))
            app.finish()
        }
        let app = open()
        #expect(app.store.sessions.flatMap(\.answers).count == 4)  // every answer is there
        #expect(app.store.sessions.last?.finished == true || app.keeper.continueRound(of: set.id) != nil)
        #expect(StudyDays(sessions: app.store.sessions).bestStreak == 1)
    }

    /// Finding 4. progress.json is still the old one, because sessions.json is written first.
    @Test func aResetThatWasCutOffDoesNotLookDone() throws {
        do {
            let app = open()
            try app.start(app.keeper.newRound(of: set.id))
            app.tap(false)
            app.engine.exit()
            let old = try folder.text("progress.json")
            app.store.resetStats()
            try folder.write(old, to: "progress.json")
        }
        let app = open()
        let looksReset = app.store.sessions.isEmpty, oldMisses = app.store.progress.cards.values.contains(where: \.missed)
        #expect(!(looksReset && oldMisses))
    }

    /// Finding 5
    @Test func aPickedAnswerInTheHistoryIsAlsoOnTheMissedList() throws {
        do {
            let app = open()
            try app.start(app.keeper.pickedRound(of: [set.cards[0].id, set.cards[1].id]))
            let old = try folder.text("progress.json")
            app.tap(false)
            try folder.write(old, to: "progress.json")
        }
        let app = open(), answer = try #require(app.store.sessions.last?.answers.last)
        #expect(app.keeper.continueRound(of: set.id) == nil)  // so nothing repairs it
        #expect(answer.result == .wrong && app.store.progress.cards[answer.card]?.missed == true)
    }

    /// Finding 6
    @Test func setsThatCannotBeOpenedOnceDoNotChangeAPlace() throws {
        let own = Card(id: UUID(), kind: .trueFalse, prompt: "My own", answer: "true", wrong: [])
        var app = open()
        app.store.sets[0].cards.insert(own, at: 0)
        try app.start(app.keeper.newRound(of: set.id))
        app.tap(false)  // the own card
        app.tap(true)
        app.engine.exit()
        let sets = try folder.text("sets.json")
        try folder.unblock("sets.json")
        try folder.block("sets.json")
        app = open()
        #expect(app.store.problems.map(\.kind) == [.notOpened])
        try app.start(app.keeper.continueRound(of: set.id))
        app.engine.exit()
        try folder.unblock("sets.json")
        try folder.write(sets, to: "sets.json")
        app = open()
        #expect(app.store.progress.places[0].answers.map(\.card) == [own.id, set.cards[0].id])
        #expect(app.store.progress.places[0].queue.contains { $0.card == own.id })
    }

    /// Finding 7
    @Test func aRoundThatEndedOnAFullDiskIsSavedWhenThereIsSpaceAgain() throws {
        let app = open()
        try app.start(app.keeper.newRound(of: set.id))
        try folder.block("sessions.json.new")
        app.finish()
        #expect(app.store.problems.map(\.kind) == [.notSaved])
        try folder.unblock("sessions.json.new")  // the user leaves the app and makes space
        app.engine.pause(.leftApp)
        app.engine.exit()
        try app.start(app.keeper.newRound(of: set.id))
        app.engine.exit()
        #expect(open().store.sessions.filter(\.finished).count == 1)
    }
}
```
