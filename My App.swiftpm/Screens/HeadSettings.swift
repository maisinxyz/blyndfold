import SwiftUI

/// Every tunable number for the drawn head (engineering-spec 3.1, 4.7, ui-spec 4.8, 5.4).
struct HeadSettings {
    var size: CGFloat = 360              // the head area, points (ui-spec 4.8)
    var drawnWidth: CGFloat = 420        // the 3D view is wider, so a turned head is never cut off
    var dragStiffness = 420.0            // while dragging (D-54)
    var dragMass = 1.0
    var dragDampingFraction = 0.8
    var releaseStiffness = 257.0         // when let go (D-56)
    var releaseMass = 1.0
    var releaseDamping = 12.2
    var restAngle = 0.0005               // radians: closer than this and slower than restSpeed is at rest
    var restSpeed = 0.005                // radians per second
    // Camera and lamps are measured from the drawing's own pictures of the head
    // (ui-kit/drawings/assets/head-turns.webp, nine poses), so the app shows the same head.
    var cameraDistance: Float = 8.45     // units from the bust's middle
    var cameraFieldOfView: Float = 23.25 // degrees, top to bottom
    var cameraHeight: Float = -0.018     // looks straight at this height of the bust
    var fadeStart = 0.74                 // share of the height where the shoulders start to fade,
    var fadeEnd = 0.97                   // and where they are gone (from ui-kit/drawings/AskHandThis.html)
    var fadeInTime = 0.2                 // seconds, when the head has loaded
    var lamps = [
        // Main light, front left.
        HeadLamp(from: [-2.3, 3.35, 2.9], color: UIColor(red: 0.98, green: 0.99, blue: 1, alpha: 1), brightness: 3120),
        // Left edge, from behind.
        HeadLamp(from: [-3.5, 1.7, -3.1], color: UIColor(red: 0.98, green: 0.99, blue: 1, alpha: 1), brightness: 1720),
        // Pale blue right edge, from behind.
        HeadLamp(from: [3.7, 1.8, -2.9], color: UIColor(red: 0.69, green: 0.75, blue: 1, alpha: 1), brightness: 1930),
        // Weak, from below, so the chin and the eyes are not black.
        HeadLamp(from: [2.1, -4.5, 0.25], color: UIColor(red: 0.94, green: 0.99, blue: 1, alpha: 1), brightness: 330),
    ]
}

/// One lamp, shining at the head from the direction of `from` (how far away does not matter).
/// x is screen right, y is up, z is toward the viewer.
struct HeadLamp {
    var from: SIMD3<Float>
    var color: UIColor
    var brightness: Float                // lux
}
