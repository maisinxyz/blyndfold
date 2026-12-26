import SwiftUI
import UIKit

/// A finger that moves a card or cover sideways. Up and down still scrolls the page. UIKit's own pan, for the reason in `TabSwipe`.
///
///     art.gesture(StudyDrag(moved: { drag = $0 }, ended: { letGo(at: $0) })).keepsSidewaysSwipes()
struct StudyDrag: UIGestureRecognizerRepresentable {
    let moved: (Double) -> Void
    /// Where the finger was let go. 0 when something else ended the drag, so the card goes back.
    let ended: (Double) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Rules { Rules() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let x = Double(pan.translation(in: nil).x)
        switch pan.state {
        case .began, .changed: moved(x)
        case .ended: ended(x)
        case .cancelled, .failed: ended(0)
        default: break
        }
    }

    @MainActor
    final class Rules: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let speed = pan.velocity(in: nil)
            return AppTab.isSwipe(x: Double(speed.x), y: Double(speed.y))
        }

        // The tap must not hold it back. But the page may not scroll while a card moves.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other.view is UIScrollView)
        }
    }
}
