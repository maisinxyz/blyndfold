import Foundation

/// One reading of the head, from any source (engineering-spec 4.3).
/// Radians, rad/s and g. Down, turning right and leaning right are plus.
struct HeadSample {
    var time: TimeInterval
    var pitch, yaw, roll: Double
    var rate = SIMD3<Double>(), accel = SIMD3<Double>(), gravity = SIMD3<Double>()  // a finger has none of these
}

/// The movements the app knows.
enum Gesture: String, Codable { case nod, shake, leanLeft, leanRight, turnRight, turnLeft, headDown }

/// One movement that was read.
struct GestureEvent {
    var gesture: Gesture
    var confidence: Double   // 0 to 1
    var start, end: TimeInterval
    var fromTouch: Bool
    var question: UUID       // the question it was meant for
}
