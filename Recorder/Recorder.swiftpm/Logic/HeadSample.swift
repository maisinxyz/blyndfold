import Foundation
import simd

/// One reading of the head, the same shape as in Blyndfold (engineering-spec 4.3).
/// Radians, rad/s and g. Down, turning right and leaning right are plus. `rate` is pitch, yaw, roll.
nonisolated struct HeadSample {
    var time: TimeInterval
    var pitch, yaw, roll: Double
    var rate = SIMD3<Double>(), accel = SIMD3<Double>(), gravity = SIMD3<Double>()

    /// Every source counts differently, so each one is turned into our signs here and nowhere else.
    /// Core Motion: x points right, y forward, z up, and a turn is plus by the right-hand rule. So up and left are plus there.
    static func airPods(time: TimeInterval, pitch: Double, yaw: Double, roll: Double,
                        rate: SIMD3<Double>, accel: SIMD3<Double>, gravity: SIMD3<Double>) -> HeadSample {
        HeadSample(time: time, pitch: -pitch, yaw: -yaw, roll: roll, rate: [-rate.x, -rate.z, rate.y], accel: accel, gravity: gravity)
    }

    /// Vision: down is plus already, the other two are plus counterclockwise: turning left seen from above, leaning right seen from the front.
    static func vision(time: TimeInterval, pitch: Double, yaw: Double, roll: Double) -> HeadSample {
        HeadSample(time: time, pitch: pitch, yaw: -yaw, roll: roll)
    }

    /// ARKit gives the directions of the face in a world where y is up: x to the user's own left, y to the top of the head, z out of the nose.
    static func arKit(time: TimeInterval, x: SIMD3<Double>, y: SIMD3<Double>, z: SIMD3<Double>) -> HeadSample {
        HeadSample(time: time, pitch: asin(max(-1, min(1, -z.y))), yaw: -atan2(z.x, z.z), roll: atan2(x.y, y.y))
    }
}

/// Angles jump from +pi to -pi when the head turns past the back. This takes the jump out.
nonisolated func unwrapped(_ angles: [Double]) -> [Double] {
    var turns = 0.0
    return angles.indices.map { i in
        if i > 0 {
            let step = angles[i] - angles[i - 1]
            if step > .pi { turns -= 2 * .pi } else if step < -.pi { turns += 2 * .pi }
        }
        return angles[i] + turns
    }
}
