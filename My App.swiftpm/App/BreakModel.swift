import Combine
import Foundation
import Observation
import UIKit

/// The one break of the app, for the Break screen. It connects BreakRunner, which decides everything, to the app around it.
/// It lives as long as the app, so the break goes on while another tab or a session is open.
@MainActor @Observable
final class BreakModel {
    private(set) var timer: BreakTimer
    /// The moment the clock on the screen shows. It changes once a second.
    private(set) var now: Date
    /// It ended during a session, and waits until the user goes back.
    private(set) var isWaiting = false

    @ObservationIgnored let runner: BreakRunner
    @ObservationIgnored private var watching: Set<AnyCancellable> = []

    init(store: Store, sounds: any SoundPlaying, isInSession: @escaping () -> Bool) {
        let runner = BreakRunner(store: store, clock: LiveBreakClock(), notice: BreakNotice())
        self.runner = runner
        timer = runner.timer
        now = runner.now
        runner.playSound = { sounds.play(.setFinished) }
        runner.isInSession = isInSession
        runner.onChange = { [weak self] in self?.show() }

        // Not scenePhase: that also changes when the user only pulls down the notifications, and then the break must go on.
        let center = NotificationCenter.default
        center.publisher(for: UIApplication.didEnterBackgroundNotification).sink { [weak self] _ in self?.runner.appLeft() }.store(in: &watching)
        center.publisher(for: UIApplication.willEnterForegroundNotification).sink { [weak self] _ in self?.runner.appCameBack() }.store(in: &watching)
    }

    private func show() {
        timer = runner.timer
        now = runner.now
        isWaiting = runner.isWaiting
    }
}
