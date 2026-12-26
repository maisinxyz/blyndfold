import Foundation

/// The numbers of the break (engineering-spec 3.10, ui-spec 4.15; the last one is [P]). The ones the user sees are in minutes.
struct BreakSettings {
    var length = 5.0...30.0
    var step = 2.5                    // of minus, plus and "+ 2:30"
    var start = 10.0
    var quick = [5.0, 10, 15, 20]
    var overFor = 1.5                 // seconds "Break is over" shows before the app goes to Study
    var clockMoved = 1.0              // seconds the two clocks may differ before the end moves along [P]
}

/// The break timer. It has no clock, saves nothing, plays nothing and plans no notification: the app does, from what it says here.
///
/// Every `now` is the wall clock, because the end must hold when the app is closed. Every `steady` is seconds of a clock that nobody
/// can set and that goes on while the phone sleeps: ContinuousClock. Not systemUptime, the clock of a session: that one stands still
/// in sleep, so every locked phone would look as if someone had set the clock.
struct BreakTimer {
    enum Phase: Equatable {
        case ready                       // the user chooses how long
        case running(until: Date)
        case paused(left: TimeInterval)
        case over(since: TimeInterval)   // on the steady clock. It ended in front of the user: "Break is over", with the sound
        case finished                    // go to Study without a sound, then call end(). Also when it ended while nobody looked
    }
    /// What the app remembers. Empty when there is no break.
    struct Saved: Equatable {
        var ends: Date?          // while it runs
        var left: TimeInterval?  // while it is paused
        var total: TimeInterval?
    }

    let settings: BreakSettings
    private(set) var phase = Phase.ready
    /// Seconds of the whole break, with every + 2:30. Before the start: the chosen length.
    private(set) var total: TimeInterval
    /// Both clocks at one moment. While nobody sets the wall clock, both have moved equally far since then.
    private var moment = (now: Date.distantPast, steady: 0.0)

    init(settings: BreakSettings = BreakSettings()) {
        self.settings = settings
        total = settings.start * 60
    }

    // MARK: Before the start

    var canBeShorter: Bool { phase == .ready && total > shortest }
    var canBeLonger: Bool { phase == .ready && total < longest }
    mutating func shorter() { choose(minutes: total / 60 - settings.step) }
    mutating func longer() { choose(minutes: total / 60 + settings.step) }
    /// The quick button that is chosen, if any.
    func isChosen(minutes: Double) -> Bool { phase == .ready && total == minutes * 60 }
    /// At 5 or 30 minutes, where minus or plus ends: a firmer tick.
    var isAtAnEnd: Bool { total <= shortest || total >= longest }
    mutating func choose(minutes: Double) {
        guard phase == .ready, minutes.isFinite else { return }
        total = min(longest, max(shortest, minutes * 60))
    }

    // MARK: The buttons

    /// Takes the place of a break that still runs.
    mutating func start(now: Date, steady: TimeInterval) { run(for: total, now, steady) }

    mutating func pause(now: Date, steady: TimeInterval) {
        tick(now: now, steady: steady)  // it may have ended, or the clock was set, since the last one
        if case .running = phase { phase = .paused(left: left(at: now)) }
    }

    mutating func keepGoing(now: Date, steady: TimeInterval) {
        if case .paused(let left) = phase { run(for: left, now, steady) }
    }

    var canAdd: Bool {
        switch phase {
        case .running, .paused: total < longest
        case .ready, .over, .finished: false
        }
    }
    /// + 2:30, or what still fits.
    mutating func add(now: Date, steady: TimeInterval) {
        tick(now: now, steady: steady)
        guard canAdd else { return }
        let more = min(settings.step * 60, longest - total)
        total += more
        switch phase {
        case .running(let ends): phase = .running(until: ends + more)
        case .paused(let left): phase = .paused(left: left + more)
        case .ready, .over, .finished: break
        }
    }

    /// End break, Back to Biology, and after the app went to Study: the first state again.
    mutating func end() { self = BreakTimer(settings: settings) }

    // MARK: Time

    /// Call it at least every second while the app is open, and when it comes back.
    ///
    /// If someone sets the clock, the end moves along. Example: since the last look the wall clock moved 60 minutes and the steady
    /// one 1 second. Only 1 second passed, so the clock was set 59:59 ahead, and the end moves 59:59 too.
    mutating func tick(now: Date, steady: TimeInterval) {
        switch phase {
        case .running(var ends):
            let moved = now.timeIntervalSince(moment.now) - (steady - moment.steady)
            if abs(moved) > settings.clockMoved {
                ends += moved
                phase = .running(until: ends)
                moment = (now, steady)
            }
            let late = now.timeIntervalSince(ends)
            // That late means the app did not run at the end: the phone was locked or another app was open. The notification told it.
            if late >= settings.overFor { phase = .finished } else if late >= 0 { phase = .over(since: steady) }
        case .over(let since):
            if steady - since >= settings.overFor { phase = .finished }
        case .ready, .paused, .finished: break
        }
    }

    /// Seconds. Never more than the total and never negative.
    func left(at now: Date) -> TimeInterval {
        switch phase {
        case .ready: total
        case .running(let ends): min(total, max(0, ends.timeIntervalSince(now)))
        case .paused(let left): left
        case .over, .finished: 0
        }
    }

    /// Seconds until something changes on the screen: the next second on the clock, the end, or the moment to go to Study.
    /// nil while nothing moves by itself.
    func nextLook(now: Date, steady: TimeInterval) -> TimeInterval? {
        switch phase {
        case .running:
            let left = left(at: now)
            return left - max(0, left.rounded(.up) - 1)
        case .over(let since): return max(0, settings.overFor - (steady - since))
        case .ready, .paused, .finished: return nil
        }
    }

    /// Of the ring, 0 to 1.
    func share(at now: Date) -> Double { left(at: now) / total }

    private mutating func run(for seconds: TimeInterval, _ now: Date, _ steady: TimeInterval) {
        phase = .running(until: now + seconds)
        moment = (now, steady)
    }

    private var shortest: TimeInterval { settings.length.lowerBound * 60 }
    private var longest: TimeInterval { settings.length.upperBound * 60 }
}

// MARK: Closing and opening the app

extension BreakTimer {
    /// Empty from the moment it is over, so closing the app then does not bring it back.
    var saved: Saved {
        switch phase {
        case .running(let ends): Saved(ends: ends, total: total)
        case .paused(let left): Saved(left: left, total: total)
        case .ready, .over, .finished: Saved()
        }
    }

    /// The break as it is when the app opens. `finished` if it ended meanwhile. Damaged numbers give no break, or one of 30 minutes at most.
    init(saved: Saved, now: Date, steady: TimeInterval, settings: BreakSettings = BreakSettings()) {
        self.init(settings: settings)
        let isPaused = (saved.left ?? .nan).isPositiveNumber
        let ends = saved.ends?.timeIntervalSince(now) ?? .nan
        guard let left = isPaused ? saved.left : ends, left.isFinite else { return }
        guard left > 0 else {
            phase = .finished
            return
        }
        // Without a total, from an older app: the usual one, or longer if more than that is left.
        let known = saved.total.flatMap { $0.isFinite && $0 >= shortest ? $0 : nil }
        total = min(longest, known ?? max(total, left))
        guard !isPaused else {
            phase = .paused(left: min(total, left))
            return
        }
        run(for: min(total, left), now, steady)
        // More left than the total: someone set the clock back while the app was closed, so the end is new. Else it is the very same
        // date, not one with a rounding difference, so an unchanged break is not written again.
        if left <= total, let ends = saved.ends { phase = .running(until: ends) }
    }
}

private extension Double {
    var isPositiveNumber: Bool { isFinite && self > 0 }
}
