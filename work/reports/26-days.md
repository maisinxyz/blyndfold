# Task 26, item 3, second half: days

December 25, 2026. Linux, Swift 6.1.3, commit fb69f87. Nothing in the app was changed. All paths are inside `My App.swiftpm/`.

**Result: days, months, weeks and streaks are counted right in every case tried. 2 new findings: 1 medium (saving an answer gets slower as the history grows), 1 small (not reachable yet).**
All 390 tests pass without warnings (384 old, 6 new in `DaysTests.swift`, 0.3 s on their own).

## Checks
"Suite" means a test stays in `LogicTests/`. "Probe" means it ran once and was removed.

| # | Check | Result |
| --- | --- | --- |
| 1 | Start at 23:59:59, round ends after midnight: one session, on the day it started, seconds right. Study again after midnight: the new day | pass, suite and probe |
| 2 | Pause overnight (10 hours, in the real engine and saving): no pause in the study time. The day is the old one, known question Q1 | pass, suite |
| 3 | Every clock change from June 2010 to 2028 in all 442 time zones: 5,938 changes, 1.2 million moments, against seconds counted by hand | pass, 0 wrong, probe |
| 4 | 23 and 25 hour days, no midnight: Sao Paulo 2018-11-04, Cairo, Beirut, Berlin, Lord Howe (half an hour), and Apia's skipped day | pass, suite |
| 5 | Clock set two days back during a sitting: same session and day, study time right, end never before start. Continue still finds the place | pass, suite and probe |
| 6 | Clock set back between sittings | **fail**, finding 2 |
| 7 | Travel: Tokyo to Honolulu in a pause. Old days never move | pass, suite. See question 2 |
| 8 | Numbers page word for word the same in 16 calendars (Buddhist, Japanese, Hebrew, four Islamic, Persian, Chinese and more), with Arabic digits, for each first weekday | pass, probe. Six of them in the suite |
| 9 | First weekday 1 to 7: letters, column of the 1st, and week, month and year against Apple's open-source Foundation | pass, suite |
| 10 | February 29, New Year, a week over New Year, a February of 28 days | pass, suite |
| 11 | 5,000 sessions: minutes, streak of 1,000 days, best streak, top sets | pass, suite |
| 12 | Numbers page open while midnight passes | not run (screen). It keeps the old day, as the comment in `NumbersView.swift` says |
| 13 | A real iPhone: its time zone data, its calendars, its speed | not testable here |

The new tests were tried on four planted mistakes in a copy: the phone's calendar used for the day, summer time ignored, end before start, week always from Sunday. Each was caught.

## Findings

### 1. Every answer writes the whole history again, so answering gets slower. Medium
- **Steps:** study with a long history. Answer a card.
- **Expected:** the sound comes at once and nothing stutters, however long the history is. No spec line gives a time for saving. The nearest: "The 3D head runs at the display's full frame rate with no visible lag (D-55). [S]" (engineering-spec 4.7).
- **Actual, on Linux:** one answer stops the main thread for 8 to 11 ms with 100 sessions, 76 to 116 ms with 1,000 and 370 to 390 ms with 5,000. The last answer of a round saves twice: about 0.2 s and 0.7 s. The saving comes before the Right or Wrong sound, so the sound is that much late. A frame of the head has 8 to 17 ms.
- **Where:** `Store/Store.swift:25` writes the whole list at each change, called from `Store/SessionKeeper.swift:82-86`. `Logic/SessionEngineAnswer.swift:77` saves before the sound. About three quarters of the time is turning 5,000 sessions into JSON.
- **Reachable today:** yes, but only after months: 1,000 sessions are 200 days of five sessions. Nobody judging the app gets there. **Not measured on an iPhone.**
- **Smallest fix:** keep the sitting being played in its own small file, and move it into `sessions.json` when the round ends or the app opens. That adds a file to the table in 4.3, so it needs Vince's yes. Not tried. Saving in the background is no small fix: "saved when this returns" is what keeps answers safe.
- **Test:** `anAnswerIsSavedAsFastWithALongHistory`

### 2. After the clock was set back, a card answered right still counts as missed in Stats. Small
- **Steps:** answer a card wrong. Set the phone's clock back two hours. Answer the same card right in a new round.
- **Expected:** "A card leaves the missed list when its first try is right in a later round" (engineering-spec 3.4 [P]).
- **Actual:** the start question and card order are right (`progress.json`), but `Stats.missedCards` still gives the card. It sorts by the time on the clock, so the older answer looks newer.
- **Where:** `Logic/Stats.swift:56`
- **Reachable today:** no. Nothing calls `missedCards` until module 9 ("Study the ones I missed"). Changing the time zone does not cause it, only setting the time by hand.
- **Smallest fix:** remove `.sorted { $0.start < $1.start }`. The list is already in the order played ("Oldest first", `Store.swift:24`). Tried in a copy: the test below passes. `StatsTests.theLatestFirstTryDecidesWhatIsMissed` then fails, because it gives the sessions in the wrong order on purpose, so it must give them in order.
- **Test:** `aClockSetBackDoesNotBringBackAnOldMiss`

## Measured times
Milliseconds, middle value of 5 runs (13 for one answer, 1 for the last answer). **A 4-core Linux machine, not an iPhone 13.** Swift's Foundation for Linux is also not the one on the iPhone, so these only show how the time grows. 15 answers per session, 10 sets.

| | 1,000 debug | 1,000 release | 5,000 debug | 5,000 release |
| --- | --- | --- | --- | --- |
| Save `sessions.json` (2.0 and 10.1 MB) | 80 | 80 | 361 | 400 |
| Load everything at launch | 79 | 78 | 479 | 347 |
| StudyDays: streak, best, month | 6 | 3 | 43 | 23 |
| Stats: top sets, all time | 9 | 5 | 63 | 25 |
| Stats: missed cards, all time | 10 | 5 | 44 | 20 |
| Numbers page | 41 | 27 | 161 | 107 |
| **One answer** (1 ms with no history) | 76 | 116 | 369 | 394 |
| **Last answer of a round** | 180 | 215 | 674 | 736 |

All of it grows evenly with the history, nothing faster than that. Release is not quicker at saving, because that time is inside Foundation.

## Questions for Vince
1. **Saving with a long history (finding 1).** Built now: every answer writes all past sessions again. First measure it on your iPhone with 1,000 sessions. If it can be felt, may the app get one more small file for the round being played?
2. **Flying over the date line.** You study on the 23rd in Los Angeles and next on the 25th in Tokyo. The 24th never happened for you, but the streak starts again at 1. Built as 3.9 says: days in a row on the local calendar. Keep it? I would.

If the answer to Q1 in `26-rules.md` changes the day after a pause, `aRoundThatStartsOneSecondBeforeMidnight` and `aClockThatJumpsNeverChangesTheStudyTime` must change with it.

## Failing tests
Both fail today. Do not put them in the suite before the fixes.

```swift
import Foundation
import Testing
@testable import Logic

@MainActor
struct DaysProofTests {
    private func session(_ set: StudySet, _ day: String, start: Date, _ result: Logic.Result) -> SessionRecord {
        SessionRecord(id: UUID(), set: set.id, kind: .wholeSet, start: start, end: start, day: day, activeSeconds: 60,
                      answers: set.cards.map { AnswerRecord(card: $0.id, result: result, seconds: 1.234567, peeled: false, mode: .manual) }, finished: true)
    }

    // Finding 2
    @Test func aClockSetBackDoesNotBringBackAnOldMiss() {
        let set = testSet("Biology", cards: 1), now = Date(timeIntervalSince1970: 1_798_113_600)  // 2026-12-24
        // In the order they were played: wrong, then the clock went back two hours, then right.
        let sessions = [session(set, "2026-12-24", start: now, .wrong), session(set, "2026-12-24", start: now - 7200, .right)]
        let stats = Stats(sessions: sessions, setOfCard: [set.cards[0].id: set.id], calendar: Calendar(identifier: .gregorian))
        #expect(stats.missedCards(in: .allTime, today: LocalDay(name: "2026-12-24")!).isEmpty)
    }

    // Finding 1
    @Test func anAnswerIsSavedAsFastWithALongHistory() throws {
        func timeOfAnAnswer(after history: Int) throws -> Duration {
            let folder = try TestFolder(), set = testSet("Biology", cards: 15), clock = FakeClock(), log = OutputLog()
            let store = Store(folder: folder.url, starterSets: [set]), now = Date(timeIntervalSince1970: 1_798_113_600)
            store.sessions = (0..<history).map { _ in session(set, "2026-12-01", start: now, .right) }
            let keeper = SessionKeeper(store: store, date: { now }, calendar: { Calendar(identifier: .gregorian) })
            let engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                                       picker: FakePicker(), keeper: keeper)
            engine.hasHeadphones = true
            engine.start(try #require(keeper.newRound(of: set.id)))
            return (0..<5).map { _ in
                defer { clock.advance(1.1) }
                return ContinuousClock().measure { engine.tapAnswer(0) }
            }.min()!  // the best of five
        }
        let new = try timeOfAnAnswer(after: 0), long = try timeOfAnAnswer(after: 5000)
        #expect(long < new + .milliseconds(100), "\(new) without history, \(long) with 5,000 sessions")
    }
}
```
