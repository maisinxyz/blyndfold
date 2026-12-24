import CoreHaptics

/// The vibration for right and wrong. Does nothing on iPad and on every device without the hardware.
@MainActor
final class Haptics: Vibrating {
    var isOn = true {
        didSet { if !isOn { stop() } }
    }
    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?

    init() {
        engine = Self.makeEngine()
        engine?.start(completionHandler: nil)  // awake before the first answer
    }

    func right(inARow: Int) { play(HapticRecipe.right(inARow: inARow)) }
    func wrong() { play(HapticRecipe.wrong()) }
    func stop() { try? player?.stop(atTime: CHHapticTimeImmediate) }

    private func play(_ events: [HapticEvent]) {
        guard isOn else { return }
        stop()
        if engine == nil { engine = Self.makeEngine() }
        guard let engine else { return }
        do {
            // Every time: iOS stops the engine after a while, in a call and when the app is left. It is quick when it runs already.
            try engine.start()
            // A new player every time, because the old ones are dead after iOS restarted its vibration system.
            player = try engine.makePlayer(with: CHHapticPattern(events: events.map(Self.event), parameters: []))
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            AudioSession.log.error("No vibration: \(error.localizedDescription)")
            self.engine = nil  // the next one tries again with a new engine
        }
    }

    private static func makeEngine() -> CHHapticEngine? {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return nil }
        let engine = try? CHHapticEngine()
        engine?.playsHapticsOnly = true  // it has no part in the sound
        engine?.isAutoShutdownEnabled = true  // saves the battery between answers
        return engine
    }

    private static func event(_ event: HapticEvent) -> CHHapticEvent {
        CHHapticEvent(eventType: event.length > 0 ? .hapticContinuous : .hapticTransient,
                      parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(event.strength)),
                                   CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(event.sharpness))],
                      relativeTime: event.start, duration: event.length)
    }
}
