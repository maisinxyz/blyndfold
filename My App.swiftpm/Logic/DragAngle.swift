import Foundation

/// Every tunable number for drag to angle (engineering-spec 3.2, [P]).
struct DragAngleSettings {
    var sidewaysGain = 2.8   // per head width
    var upDownGain = 2.6     // per head width
    var yawLimit = 0.9       // radians, about 52 degrees (ui-spec 5.4)
    var pitchLimit = 0.5     // about 29 degrees
    var rollLimit = 0.45     // about 26 degrees
}

/// What a sideways drag means right now: the engine's hint (4.2).
enum Sideways { case turn, lean }

/// Turns a finger drag into head angles, in the signs of 4.3:
/// drag down = pitch plus, drag right = yaw plus (turn) or roll plus (lean).
enum DragAngle {
    /// dx, dy: drag in points, screen style (right and down are plus).
    static func angles(dx: Double, dy: Double, headWidth: Double, sideways: Sideways,
                       settings s: DragAngleSettings = DragAngleSettings())
        -> (pitch: Double, yaw: Double, roll: Double) {
        guard headWidth > 0 else { return (0, 0, 0) }  // layout not ready yet: no NaN
        // angle = L * tanh(d / L): gain 1 near the middle, never past L.
        func soft(_ d: Double, _ limit: Double) -> Double { limit * tanh(d / limit) }
        let side = dx / headWidth * s.sidewaysGain
        let pitch = soft(dy / headWidth * s.upDownGain, s.pitchLimit)
        switch sideways {
        case .turn: return (pitch, soft(side, s.yawLimit), 0)
        case .lean: return (pitch, 0, soft(side, s.rollLimit))
        }
    }
}
