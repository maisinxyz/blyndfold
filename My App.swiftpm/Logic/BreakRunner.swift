import Foundation

/// Runs the one break of the app, whatever tab is open: looks at the timer at the right moments, saves it, plans the notification,
/// and says when to play the sound and when to go to Study. The rules of the time itself are in BreakTimer.
@MainActor
final class BreakRunner {
    private(set) var timer: BreakTimer
    /// When the timer was last looked at. The clock on the screen shows this moment, so it changes once a second.
    private(set) var now: Date
    /// It ended during a session. Then there is no sound and no jump to Study: "Break is over" stays until the user goes back.
    private(set) var isWaiting = false

    /// After every look and every button.
    var onChange: () -> Void = {}
    var playSound: () -> Void = {}
    var openStudy: () -> Void = {}
    var isInSession: () -> Bool = { false }

    private let store: any BreakSaving
    private let clock: any BreakClock
    private let notice: any BreakNotifying
    private var next: (any SessionTimer)?
    private var isAway = false
    private var planned: Planned?
    private struct Planned: Equatable {
        var time: Date
        var text: String
    }
    private let shortestWait = 0.01  // seconds, or a rounding difference could make it look many times at the same moment

    /// When the app opens, which is always on Study. So a break that ended while it was closed is only put away.
    init(store: any BreakSaving, clock: any BreakClock, notice: any BreakNotifying) {
        (self.store, self.clock, self.notice) = (store, clock, notice)
        now = clock.now
        timer = store.openBreak(now: clock.now, steady: clock.steady)
        if timer.phase == .finished { timer.end() }
        // One can still be there from before the app was closed, planned or shown.
        notice.remove()
        planNotice()
        waitForNext()
    }

    // MARK: The buttons

    func shorter() { change { timer, _, _ in timer.shorter() } }
    func longer() { change { timer, _, _ in timer.longer() } }
    func choose(minutes: Double) { change { timer, _, _ in timer.choose(minutes: minutes) } }

    func start() {
        change { $0.start(now: $1, steady: $2) }
        // Before the answer iOS takes no notification, so it is planned anew after it.
        notice.askOnce { [weak self] in
            self?.planned = nil
            self?.look()
        }
    }

    func pause() { change { $0.pause(now: $1, steady: $2) } }
    func keepGoing() { change { $0.keepGoing(now: $1, steady: $2) } }
    func add() { change { $0.add(now: $1, steady: $2) } }
    func end() { change { timer, _, _ in timer.end() } }

    /// "Back to Biology".
    func goBack() {
        end()
        openStudy()
    }

    // MARK: Leaving the app and coming back

    /// Looking stops, or the last look could take away the notification just before iOS shows it.
    func appLeft() {
        guard !isAway else { return }
        look()
        isAway = true
        next?.cancel()
    }

    func appCameBack() {
        isAway = false
        look()
    }

    // MARK: Time

    private func look() {
        guard !isAway else { return }
        change { $0.tick(now: $1, steady: $2) }
    }

    /// Every change goes through here, so nothing is ever forgotten after one.
    private func change(_ action: (inout BreakTimer, _ now: Date, _ steady: TimeInterval) -> Void) {
        let before = timer.phase
        now = clock.now
        action(&timer, now, clock.steady)
        if timer.phase != before { phaseChanged() }
        store.keep(timer)
        planNotice()
        waitForNext()
        onChange()
    }

    private func phaseChanged() {
        switch timer.phase {
        case .over:
            isWaiting = isInSession()
            if !isWaiting { playSound() }
        case .finished:
            // A session can also have begun in the moment that "Break is over" showed.
            isWaiting = isWaiting || isInSession()
            guard !isWaiting else { return }
            timer.end()
            openStudy()
        case .ready, .running, .paused:
            isWaiting = false
        }
    }

    private func planNotice() {
        guard !isAway else { return }
        let new = timer.notificationTime(at: now).map { Planned(time: $0, text: BreakTimer.notification(set: store.currentSetName)) }
        guard new != planned else { return }
        planned = new
        if let new { notice.plan(new.text, in: new.time.timeIntervalSince(now)) } else { notice.remove() }
    }

    private func waitForNext() {
        next?.cancel()
        next = nil
        guard !isAway, let wait = timer.nextLook(now: now, steady: clock.steady) else { return }
        next = clock.after(max(shortestWait, wait)) { [weak self] in self?.look() }
    }
}
