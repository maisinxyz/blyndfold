import AVFAudio
import Combine
import UIKit
import os

/// The app's one place in the phone's sound, shared by the voice and the sounds.
@MainActor
enum AudioSession {
    static let log = Logger(subsystem: "Blyndfold", category: "Output")

    /// On for as long as a round with flashcards is played, so nothing changes between the voice and the microphone.
    /// Set it before the round starts. On counts at once: a player that still runs from before does not call activate() again.
    /// Off counts from the next activate(), so it never cuts off the last sound of the round.
    static var recordsToo = false {
        didSet {
            guard recordsToo, !oldValue else { return }
            do { try setCategory() } catch { log.error("Cannot record now: \(error.localizedDescription)") }  // activate() tries again
        }
    }

    // T-02 decides this line. A2DP keeps the voice in the AirPods in full quality, so the phone's own microphone listens and not theirs.
    // Without headphones the sound comes out of the speaker, not out of the part for the ear.
    private static let whileRecording: AVAudioSession.CategoryOptions = [.allowBluetoothA2DP, .defaultToSpeaker]

    /// Call it before playing. False if iOS says no, such as during a call.
    /// Both ways play with the silent switch on and pause other apps. It is never switched off again, so they stay paused (D-90).
    static func activate() -> Bool {
        do {
            try setCategory()
            try AVAudioSession.sharedInstance().setActive(true)
            return true
        } catch {
            log.error("No audio now: \(error.localizedDescription)")
            return false
        }
    }

    private static func setCategory() throws {
        if recordsToo {
            try AVAudioSession.sharedInstance().setCategory(.playAndRecord, options: whileRecording)
        } else {
            try AVAudioSession.sharedInstance().setCategory(.playback)
        }
    }

    /// Without headphones there are no ears, so the voice says "left" and "right". iOS cannot tell a Bluetooth speaker from headphones.
    static var hasHeadphones: Bool {
        let headphones: Set<AVAudioSession.Port> = [.headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio]
        return AVAudioSession.sharedInstance().currentRoute.outputs.contains { headphones.contains($0.portType) }
    }

    /// The sound goes another way now, such as to headphones that were just connected.
    static var routeChanges: AnyPublisher<Void, Never> {
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .map { _ in }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

    /// For the voice and the sounds, which do the same whatever the cause is.
    static var losses: AnyPublisher<Void, Never> { causes.map { _ in }.eraseToAnyPublisher() }

    /// Every moment iOS takes the sound away, and why. What was playing stops for good and never comes back by itself:
    /// only the user resumes (engineering-spec 3.5). The next play starts everything again.
    static var causes: AnyPublisher<PauseCause, Never> {
        let center = NotificationCenter.default
        // A call, Siri or an alarm, or another app starts to play.
        let interrupted = center.publisher(for: AVAudioSession.interruptionNotification)
            .filter { $0.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue }
            .map { _ in PauseCause.interruption }
        // The headphones are gone: the voice never jumps to the speaker.
        let unplugged = center.publisher(for: AVAudioSession.routeChangeNotification)
            .filter { $0.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue }
            .map { _ in PauseCause.headphonesLost }
        // iOS restarted its sound system. Everything made before is dead.
        let reset = center.publisher(for: AVAudioSession.mediaServicesWereResetNotification).map { _ in PauseCause.interruption }
        let left = center.publisher(for: UIApplication.didEnterBackgroundNotification).map { _ in PauseCause.leftApp }
        return Publishers.Merge4(interrupted, unplugged, reset, left)
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}
