import Foundation

/// Stopping and going on (engineering-spec 3.5).
extension SessionEngine {
    /// The one way to pause, for every cause.
    func stopFor(_ cause: PauseCause) {
        switch state.phase {
        case .idle: return
        case .finished:  // nothing to pause, but the voice may not talk on
            endPocketOffer()
            return sounds.stop()
        case .paused:  // stopped already. Now it is known why the voice was cut
            if state.pauseCause == .voiceCut, cause != .back { state.pauseCause = cause }
            if cause == .leftApp { sounds.stop() }
            return
        case .permissionBox:
            if cause == .leftApp { return }  // the box makes it look like that
        default: goesOnWithScope = state.phase == .askingScope
        }
        stopAll()
        state.phase = .paused
        state.toConfirm = nil
        state.pauseCause = cause
        state.showsExitCard = cause == .back
        if !isSavedAsFinished { save(.paused) }
        // Silent when only the phone speaker may be left, when a call has the sound, and when the app was left.
        if ![.leftApp, .headphonesLost, .interruption, .voiceCut].contains(cause) { sounds.play(.pause) }
    }

    func goOn() {
        guard state.phase == .paused else { return }
        state.pauseCause = nil
        state.showsExitCard = false
        if !isSavedAsFinished { sounds.play(.playAgain) }  // Set finished follows at once and would cut it off
        continueSession()
    }

    // MARK: A permission box of iOS

    func waitForBox() {
        guard ![.idle, .paused, .finished, .permissionBox].contains(state.phase) else { return }
        goesOnWithScope = state.phase == .askingScope
        stopAll()
        state.phase = .permissionBox
        state.toConfirm = nil
    }
    func boxClosed() {
        if state.phase == .permissionBox { continueSession() }
    }

    // MARK: Both

    private func stopAll() {
        hush()
        sounds.stop()
        vibration.stop()
        round?.time.stop(at: clock.now)
    }

    /// The same card from the start. After feedback the next one, because the position already moved on.
    private func continueSession() {
        silences = 0
        if goesOnWithScope { askScope() } else { nextCard() }
    }
}
