import SwiftUI

/// Follows one finger on the head and passes it to the manual source.
/// UIKit, not SwiftUI's DragGesture, because UIKit says how a touch ended: `.ended` is the user letting go,
/// `.cancelled` is iOS taking it away (a call, Control Centre, the Home swipe). DragGesture leaves that to be guessed.
struct HeadTouch: UIGestureRecognizerRepresentable {
    var source: ManualSource
    var headWidth: Double

    /// Remembers where the finger landed, and keeps a second finger out.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var start = CGPoint.zero

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            recognizer.numberOfTouches == 0
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let touch = UILongPressGestureRecognizer()
        touch.minimumPressDuration = 0  // a "long press" of no time at all: it starts when the finger lands
        touch.delegate = context.coordinator
        return touch
    }

    func handleUIGestureRecognizerAction(_ touch: UILongPressGestureRecognizer, context: Context) {
        let finger = context.converter.localLocation
        if touch.state == .began { context.coordinator.start = finger }
        let start = context.coordinator.start

        switch touch.state {
        case .began, .changed:
            source.drag(dx: finger.x - start.x, dy: finger.y - start.y, headWidth: headWidth)
        case .ended:
            source.drag(dx: finger.x - start.x, dy: finger.y - start.y, headWidth: headWidth)  // where it was lifted
            source.letGo()
        case .cancelled, .failed:
            source.cancel()
        default:
            break
        }
    }
}
