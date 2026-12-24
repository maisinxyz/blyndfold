import AVFAudio
import Combine
import UIKit
import os

/// The app's one place in the phone's sound, shared by the voice and the sounds.
@MainActor
enum AudioSession {
    static let log = Logger(subsystem: "Blyndfold", category: "Output")

    /// Call it before playing. False if iOS says no, such as during a call.
    /// Playback plays with the silent switch on and pauses other apps. It is never switched off again, so they stay paused (D-90).
    static func activate() -> Bool {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            return true
        } catch {
            log.error("No audio now: \(error.localizedDescription)")
            return false
        }
    }

    /// Every moment iOS takes the sound away. What was playing stops for good and never comes back by itself:
    /// only the user resumes (engineering-spec 3.5). The next play starts everything again.
    static var losses: AnyPublisher<Void, Never> {
        let center = NotificationCenter.default
        // A call, Siri or an alarm, or another app starts to play.
        let interrupted = center.publisher(for: AVAudioSession.interruptionNotification)
            .filter { $0.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue }
        // The headphones are gone: the voice never jumps to the speaker.
        let unplugged = center.publisher(for: AVAudioSession.routeChangeNotification)
            .filter { $0.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue }
        // iOS restarted its sound system. Everything made before is dead.
        let reset = center.publisher(for: AVAudioSession.mediaServicesWereResetNotification)
        let left = center.publisher(for: UIApplication.didEnterBackgroundNotification)
        return Publishers.Merge4(interrupted, unplugged, reset, left)
            .map { _ in }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}
