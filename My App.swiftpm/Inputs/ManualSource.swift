import Foundation

/// Turns the finger on the head into samples for the detector (engineering-spec 3.2, 4.2).
/// It knows only what the finger asks for, never the springing head.
@MainActor
final class ManualSource {
    var onMovement: (GestureEvent) -> Void = { _ in }
    private(set) var angles: (pitch: Double, yaw: Double, roll: Double) = (0, 0, 0)
    private(set) var touching = false
    private var isUpOrDown = false
    private var sideways = Sideways.turn
    private var detector: GestureDetector
    private let now: () -> TimeInterval  // seconds since the phone started, the same clock as the time on a touch
    private var latest = -Double.infinity  // when the last sample was

    init(settings: DetectorSettings = DetectorSettings(), now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        detector = GestureDetector(settings: settings, counting: [], question: UUID())
        self.now = now
    }

    /// A finger that is down now counts for nothing until it lifts: the detector sees that the question changed.
    /// shortcut: a new question id each time, the session engine sends the real one from module 5.
    func setUp(for kind: CardKind) {
        sideways = kind.sideways
        detector.counting = kind.counting
        detector.question = UUID()
    }

    /// The finger is down, this far from where it landed. Sent at once, so a flick between two frames is not lost.
    /// `time` is when the finger was there, which can be a while ago if the app was busy.
    func drag(dx: Double, dy: Double, headWidth: Double, at time: TimeInterval) {
        touching = true
        // From the points, not the angles: those flatten near their limits, so a long drag down would look slanted.
        isUpOrDown = abs(dx) < detector.settings.sidewaysShare * abs(dy)
        angles = DragAngle.angles(dx: dx, dy: dy, headWidth: headWidth, sideways: sideways)
        send(at: time)
    }

    /// Call every frame. A finger held still sends nothing, so its last angle is sent again: that is how a hold is found.
    func frame() {
        if touching { send(at: now()) }
    }

    /// The user lifted the finger: one clean return to the middle, and the detector may answer.
    func letGo(at time: TimeInterval) {
        touching = false
        angles = (0, 0, 0)
        send(at: time)
    }

    /// iOS took the touch away. The head goes back, and the detector forgets the drag, so nothing is answered.
    func cancel() {
        touching = false
        angles = (0, 0, 0)
        detector.forgetDrag()
    }

    private func send(at time: TimeInterval) {
        latest = max(latest, time)  // a touch can be a little older than the frame before it: time never runs back
        // Only the main direction. The drawn head keeps both.
        let sample = HeadSample(time: latest, pitch: isUpOrDown ? angles.pitch : 0,
                                yaw: isUpOrDown ? 0 : angles.yaw, roll: isUpOrDown ? 0 : angles.roll)
        if let event = detector.add(sample, touching: touching) { onMovement(event) }
    }
}
