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

    /// The clock for VoiceOver: "6 minutes 53 seconds left". Before the start "10 minutes", at the end only "Break is over".
    func spokenClock(at now: Date) -> String {
        switch phase {
        case .ready: Self.spoken(total)
        case .running: Self.spoken(left(at: now)) + " left"
        case .paused: Self.spoken(left(at: now)) + " left, paused"
        case .over, .finished: line
        }
    }

    /// "12 minutes 30 seconds". A part that is 0 is left out.
    private static func spoken(_ time: TimeInterval) -> String {
        let seconds = Int(time.rounded(.up))
        let parts = [(seconds / 60, "minute"), (seconds % 60, "second")].filter { $0.0 > 0 }
        return parts.isEmpty ? "0 seconds" : parts.map { "\($0.0) \($0.1)" + ($0.0 == 1 ? "" : "s") }.joined(separator: " ")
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
