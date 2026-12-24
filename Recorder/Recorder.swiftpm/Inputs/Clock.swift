import Foundation

/// The one clock. Core Motion and ARKit stamp their readings with it, and everything else is written down in it.
nonisolated enum Clock {
    static var now: Double { Double(clock_gettime_nsec_np(CLOCK_UPTIME_RAW)) / 1e9 }

    /// The clock stands still while the phone sleeps. This one does not, so a gap cannot hide in a sleep.
    static var withSleep: Double { Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1e9 }

    /// A moment that iOS gives as a date, such as a GPS reading.
    static func time(of date: Date) -> Double { now + date.timeIntervalSinceNow }
}
