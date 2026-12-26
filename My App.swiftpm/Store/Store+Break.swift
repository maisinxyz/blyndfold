import Foundation

extension AppState {
    /// The break in the file. One value, so a change writes the file once.
    var savedBreak: BreakTimer.Saved {
        get { BreakTimer.Saved(ends: breakEnds, left: breakLeft, total: breakTotal) }
        set { (breakEnds, breakLeft, breakTotal) = (newValue.ends, newValue.left, newValue.total) }
    }
}

extension Store: BreakSaving {
    /// The break when the app opens. One that ended meanwhile is `finished`, and already gone from the file.
    func openBreak(now: Date, steady: TimeInterval) -> BreakTimer {
        let timer = BreakTimer(saved: appState.savedBreak, now: now, steady: steady)
        keep(timer)
        return timer
    }

    /// Call it after every button and tick. It writes only when the break itself changed, not because time passed.
    func keep(_ timer: BreakTimer) {
        if appState.savedBreak != timer.saved { appState.savedBreak = timer.saved }
    }

    /// For "Back to Biology". nil without a current set, also when it was deleted.
    var currentSetName: String? { sets.first { $0.id == appState.currentSet }?.name }
}
