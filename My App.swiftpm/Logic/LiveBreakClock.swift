import Foundation

/// The two real clocks of the break. Its waiting is that of a session's clock: Task.sleep also uses ContinuousClock.
@MainActor
final class LiveBreakClock: BreakClock {
    private let opened = ContinuousClock.now
    private let waiting = LiveClock()

    var now: Date { Date() }
    var steady: TimeInterval { opened.duration(to: .now) / .seconds(1) }
    func after(_ seconds: TimeInterval, _ action: @escaping () -> Void) -> any SessionTimer { waiting.after(seconds, action) }
}
