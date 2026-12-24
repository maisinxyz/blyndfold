import Foundation

/// The real clock of a session: seconds since the phone started, the same as the times of the movements.
@MainActor
final class LiveClock: SessionClock {
    private final class Timer: SessionTimer {
        private let task: Task<Void, Never>
        init(_ task: Task<Void, Never>) { self.task = task }
        func cancel() { task.cancel() }
    }

    var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    func after(_ seconds: TimeInterval, _ action: @escaping () -> Void) -> any SessionTimer {
        Timer(Task {
            try? await Task.sleep(for: .seconds(max(0, seconds)))
            if !Task.isCancelled { action() }  // a cancelled sleep ends early
        })
    }
}
