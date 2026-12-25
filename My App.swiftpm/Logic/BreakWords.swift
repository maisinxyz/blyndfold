import Foundation

/// The words of the break (ui-spec 4.15) and what its notification needs (engineering-spec 3.10).
extension BreakTimer {
    /// "6:53". Rounded up, so it never says 0:00 while time is left.
    func clock(at now: Date) -> String {
        let seconds = Int(left(at: now).rounded(.up))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    /// Under the clock.
    var line: String {
        switch phase {
        case .ready: "minutes"
        case .running: "left of \(Self.minutes(total)) min"
        case .paused: "Paused"
        case .over, .finished: "Break is over"
        }
    }

    /// The button at the end. `set` is the name of the current set, nil without one.
    static func back(to set: String?) -> String {
        let name = (set ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return "Back to " + (name.isEmpty ? "Study" : name)
    }

    static func notification(set: String?) -> String { "Break is over. \(back(to: set))." }

    /// When the notification must come, nil for none. If it differs from the last time: take the planned one away, and plan this one.
    /// nil too when the time has passed, because iOS refuses that.
    func notificationTime(at now: Date) -> Date? {
        guard case .running(let ends) = phase, ends > now else { return nil }
        return ends
    }

    /// "10" or "12.5"
    private static func minutes(_ seconds: TimeInterval) -> String {
        let minutes = (seconds / 6).rounded() / 10
        return minutes == minutes.rounded() ? "\(Int(minutes))" : "\(minutes)"
    }
}
