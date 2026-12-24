import AVFAudio
import Combine
import MediaPlayer
import UIKit

/// Everything iOS tells the app that is not a reading: stem presses, a lock, the pocket, the sound going elsewhere. Each becomes a name.
@MainActor
final class Signals {
    private var watching: Set<AnyCancellable> = []

    static let onePress: Set<String> = ["stem: play", "stem: pause", "stem: toggle"]
    static let twoPresses: Set<String> = ["stem: next"], threePresses: Set<String> = ["stem: previous"]

    init(_ send: @escaping @MainActor (_ time: Double, _ name: String) -> Void) {
        func watch(_ name: Notification.Name, _ words: @escaping (Notification) -> String?) {
            NotificationCenter.default.publisher(for: name)
                .compactMap { note in words(note).map { (Clock.now, $0) } }   // the moment is taken before the change of thread
                .receive(on: DispatchQueue.main)
                .sink { time, name in MainActor.assumeIsolated { send(time, name) } }
                .store(in: &watching)
        }
        watch(UIApplication.willResignActiveNotification) { _ in "app not active" }
        watch(UIApplication.didEnterBackgroundNotification) { _ in "app in background" }
        watch(UIApplication.didBecomeActiveNotification) { _ in "app active" }
        watch(UIApplication.protectedDataWillBecomeUnavailableNotification) { _ in "locked" }
        watch(UIApplication.protectedDataDidBecomeAvailableNotification) { _ in "unlocked" }
        watch(UIDevice.proximityStateDidChangeNotification) { _ in
            MainActor.assumeIsolated { UIDevice.current.proximityState ? "covered" : "clear" }   // UIKit posts this one on the main thread
        }
        watch(AVAudioSession.interruptionNotification) {
            $0.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue ? "sound interrupted" : "sound interruption over"
        }
        watch(AVAudioSession.routeChangeNotification) {
            let reason = $0.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? 0
            return "sound route changed, reason \(reason), now \(AVAudioSession.sharedInstance().currentRoute.outputs.first?.portType.rawValue ?? "nothing")"
        }
        watch(AVAudioApplication.inputMuteStateChangeNotification) {
            $0.userInfo?[AVAudioApplication.muteStateKey] as? Bool == true ? "microphone muted" : "microphone unmuted"
        }

        let center = MPRemoteCommandCenter.shared()
        for (command, name) in [(center.playCommand, "play"), (center.pauseCommand, "pause"), (center.togglePlayPauseCommand, "toggle"),
                                (center.nextTrackCommand, "next"), (center.previousTrackCommand, "previous")] {
            command.addTarget { @Sendable _ in
                let time = Clock.now
                DispatchQueue.main.async { send(time, "stem: \(name)") }
                return .success
            }
        }
    }

    /// Presses go to the app that is Now Playing. It becomes that by playing sound and having a title.
    func becomeNowPlaying() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [MPMediaItemPropertyTitle: "Blyndfold Recorder", MPNowPlayingInfoPropertyPlaybackRate: 1.0]
    }
}
