import Foundation

// What the break needs from the app around it. Protocols, so a fake can stand in during tests.

@MainActor
protocol BreakClock: AnyObject {
    var now: Date { get }              // the wall clock, which the user can set
    var steady: TimeInterval { get }   // seconds of a clock that nobody can set and that goes on in sleep: ContinuousClock
    /// As in SessionClock: runs `action` once, later, unless it is cancelled.
    func after(_ seconds: TimeInterval, _ action: @escaping () -> Void) -> any SessionTimer
}

/// The one notification of the break. The app works the same when the user refused it.
@MainActor
protocol BreakNotifying: AnyObject {
    /// Shows the question of iOS, the first time only. `whenDone` runs later, whatever the answer is, also when there was no question.
    func askOnce(whenDone: @escaping () -> Void)
    /// Takes the place of the one that was planned. `seconds` is always more than 0.
    func plan(_ text: String, in seconds: TimeInterval)
    /// Takes it away, planned or already shown.
    func remove()
}

/// The store.
@MainActor
protocol BreakSaving: AnyObject {
    var currentSetName: String? { get }
    func openBreak(now: Date, steady: TimeInterval) -> BreakTimer
    func keep(_ timer: BreakTimer)
}
