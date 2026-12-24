# Plan for task 16 (lead)

**This was the plan at the start. Some rules changed after the check and review (missed cards, picked rounds, flipping back, `afterAnswer`). `brains-report.md` says what was built.**

How the parts fit, so coders can work at the same time. The specs win over this file. Choices here that no spec gives are [P].

## Who writes what
| Part | Files |
| --- | --- |
| A, shared types | `Logic/SessionTypes.swift`, `Logic/AppSettings.swift`, `Logic/SessionPorts.swift`, `LogicTests/Sources/Store` (link to `../../My App.swiftpm/Store`), tests |
| B, engine | `Logic/SessionEngine*.swift`, `Logic/SessionState.swift`, `Logic/LiveClock.swift`, tests `SessionEngine*Tests.swift`, `SessionFakes.swift` |
| C1, picker and score | `Logic/CardPicker.swift`, `Logic/Score.swift`, `Logic/StudyDays.swift`, `Logic/Stats.swift`, `Logic/Flipping.swift`, their tests |
| C2, store | `Store/*.swift` (`Store`, `JSONFile`, `SessionKeeper`), tests `Store*Tests.swift`, `SessionKeeperTests.swift` |

No existing file changes. Everything compiles with Foundation only, in Swift 5 language mode (tools 5.9), also in the app. No SwiftUI, no `Combine`, no `Observation` in `Logic/` or `Store/`.
Tests that import Foundation see two `Progress` types (Foundation has a class with that name). Swift.Result by its full name where Swift's own is meant.

## A: contents
- 4.3 exactly: `Result, AnswerMode, AnswerRecord, RoundKind, SessionRecord, QueuedCard, Place, CardProgress, Progress, Strictness, AppSettings, AppState`. Not now: `Folder, DraftCard, Draft, Move, HeadProfile, PhoneSample`. Start values as the specs give them (`optionCount` 3, normal strictness and speed, vibration on). `Strictness` carries the limits factor and cut-off of 4.5.
- The rules for `CardProgress` (3.4 Card order, Score): one function that counts a list of first-try `AnswerRecord`s into `Progress`. Difficulty start 0.5, right -0.15, wrong +0.25, skipped +0.1, kept between 0 and 1. Missed = wrong or skipped; right removes it. Numbers in a settings struct.
- `SessionPorts.swift`, protocols and values between the parts:

```swift
@MainActor protocol SessionClock: AnyObject {
    var now: TimeInterval { get }      // same clock as GestureEvent.start and .end
    func after(_ seconds: TimeInterval, _ action: @escaping () -> Void) -> any SessionTimer
}
@MainActor protocol SessionTimer: AnyObject { func cancel() }

protocol CardPicking {
    /// A new round. In set order the first time, else shuffled with hard cards spaced.
    mutating func queue(for cards: [Card], inSetOrder: Bool, difficulty: [UUID: Double], optionCount: Int) -> [QueuedCard]
    /// The queue after the card at `position` was answered. Takes out practice of that card still waiting, then adds one if the result asks for it.
    /// So it can be called again when an answer is corrected.
    mutating func afterAnswer(_ result: Result, at position: Int, in queue: [QueuedCard]) -> [QueuedCard]
    /// A saved place made to fit the cards as they are now (deleted, edited, broken numbers).
    mutating func repaired(_ place: Place, cards: [Card], optionCount: Int) -> Place
}

struct RoundRequest {            // what a round starts from. C builds it, the engine plays it
    var set: UUID?; var name: String; var kind: RoundKind; var cards: [Card]
    var missed: Set<UUID>; var inSetOrder: Bool; var difficulty: [UUID: Double]; var optionCount: Int
    var place: Place?            // not nil: Continue. Never asks for the scope
}
struct RoundSnapshot {           // everything C needs to save, complete every time
    var session: UUID            // one sitting: from start or Continue until left or finished
    var set: UUID?; var kind: RoundKind
    var queue: [QueuedCard]; var position: Int   // the card to ask next, if the app closes now
    var answers: [AnswerRecord]  // first tries of the whole round, in the order asked, also from earlier sittings
    var roundSeconds, sessionSeconds: Double
}
enum SessionEvent { case started, answered(AnswerRecord), moved, paused, left, finished }
@MainActor protocol SessionKeeping: AnyObject {
    func keep(_ round: RoundSnapshot, because event: SessionEvent)
    /// For Study missed, Study again and the nod in pocket mode.
    func nextRound(after round: RoundSnapshot, onlyMissed: Bool) -> RoundRequest?
}
```

## Rules all parts share [P]
- `position` is an index into `queue`. "Question 7 of 15" counts only entries that are not practice.
- **Previous question** goes back one entry in the queue: `position - 1`. `usedPrevious` is set on the question it was used from and on the one it goes to. After the new answer the position goes up by one, so the session is back where it was. If the app closes in between, it opens on the card being corrected and the old answer still stands.
- A corrected answer replaces the old one at the same place in `answers`, with `corrected` true. A replaced practice answer changes no answers.
- Practice answers are never put in `answers` and never sent as `.answered`; they send `.moved`. `AnswerRecord` has no room to mark them, and practice may not change the score.
- The last new card answered or skipped: `.answered`, then `.finished` at once, before feedback plays. So closing the app during that feedback loses nothing. A finished round has no place.
- Card difficulty and missed lists change when a round ends (finished, or a picked round that is left), from the final answers. So a corrected answer needs no undo.
- A picked round has no place. The others keep one per set and kind.
- Score comes from `answers` alone: percent is right out of `answers.count`. Cards passed by flipping have no answer, so they are left out by themselves.
- `SessionRecord` has no field for "this round was finished", and the streak and "first time through" need it. The type stays as in 4.3. `sessions.json` holds the ids of finished sessions next to the sessions. Question for Vince.
- The engine knows no dates. `SessionKeeper` gets the date and the calendar from outside.
- Tunable numbers sit in one struct per part, not in the code.

## C2 details
- `Store(folder:starterSets:)` holds sets, progress, sessions and finished ids, settings, app state. Missing sets file: the starter sets. Files: `sets.json, progress.json, sessions.json, settings.json, app-state.json`. A list of problems for the screen to tell the user, in plain words.
- A file with a newer version than the app knows is treated as unreadable: copy kept, never overwritten without a copy. If no copy can be made, that file is not written.
- `SessionKeeper: SessionKeeping` upserts one `SessionRecord` per sitting, with only that sitting's answers. A correction of an answer from an earlier sitting changes that earlier record. It sets `lastStudied` and `currentSet` when a round starts. It builds `RoundRequest`s: a new round, Continue (the newest place), picked cards. Reset stats as in 3.9.
- First time through: no finished whole-set or flipping session of that set.

## Tools
`swift` on this machine is 6.1.3. Agents that work at the same time each have their own git worktree. Run `swift test` in its `LogicTests/`; a filter (`--filter Name`) is quicker while working. Finish with the full run. Do not commit: the lead does.
