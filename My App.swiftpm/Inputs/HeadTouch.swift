import SwiftUI
import UIKit.UIGestureRecognizerSubclass

/// Follows one finger on the head and passes it to the manual source.
struct HeadTouch: UIGestureRecognizerRepresentable {
    var source: ManualSource
    var headWidth: Double

    func makeUIGestureRecognizer(context: Context) -> OneFinger {
        OneFinger(source: source, headWidth: headWidth)
    }
}

/// UIKit, not SwiftUI's DragGesture, for two reasons:
/// - It says how a touch ended: the user let go, or iOS took it away (a call, Control Centre, the Home swipe).
/// - When the app was busy for a moment, it still has every place the finger went meanwhile, and when.
///   With only the newest place, a quick down and back made in that moment would look like no movement.
final class OneFinger: UIGestureRecognizer {
    private let source: ManualSource
    private let headWidth: Double
    private var finger: UITouch?  // a second finger is left out
    private var start = CGPoint.zero

    init(source: ManualSource, headWidth: Double) {
        self.source = source
        self.headWidth = headWidth
        super.init(target: nil, action: nil)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        for touch in touches {
            if finger == nil {
                finger = touch
                start = touch.location(in: view)
                state = .began
                follow(touch, event)
            } else {
                ignore(touch, for: event)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let finger, touches.contains(finger) else { return }
        state = .changed
        follow(finger, event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let finger, touches.contains(finger) else { return }
        follow(finger, event)  // where it was lifted
        source.letGo(at: finger.timestamp)
        self.finger = nil
        state = .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let finger, touches.contains(finger) else { return }
        state = .cancelled  // reset() tells the source
    }

    /// UIKit calls this after every touch. A finger that is still here was not let go, so it was taken away.
    override func reset() {
        super.reset()
        if finger != nil { source.cancel() }
        finger = nil
    }

    private func follow(_ touch: UITouch, _ event: UIEvent) {
        // "Coalesced" are all the places since the last call, oldest first, this one included.
        for place in event.coalescedTouches(for: touch) ?? [touch] {
            let point = place.location(in: view)
            source.drag(dx: point.x - start.x, dy: point.y - start.y, headWidth: headWidth, at: place.timestamp)
        }
    }
}
