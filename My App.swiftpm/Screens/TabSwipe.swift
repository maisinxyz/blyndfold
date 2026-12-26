import SwiftUI
import UIKit

extension View {
    /// For a part of a tab that uses a sideways swipe itself, such as the card stack or the cover: a swipe that starts on it
    /// does not change tabs (ui-spec 9.3 no. 1). Also for a whole page that goes back with a swipe, such as one session.
    ///
    ///     CardStackView(...).keepsSidewaysSwipes()
    func keepsSidewaysSwipes() -> some View { modifier(KeepsSidewaysSwipes()) }
}

extension EnvironmentValues {
    @Entry var ownSwipes: OwnSwipes?
}

/// Where on the screen the open tab uses sideways swipes itself. It lets a swipe between tabs begin only outside of those places.
@MainActor
final class OwnSwipes: NSObject, UIGestureRecognizerDelegate {
    var places: [UUID: CGRect] = [:]

    func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
        let speed = pan.velocity(in: nil), now = pan.location(in: nil), moved = pan.translation(in: nil)
        guard AppTab.isSwipe(x: Double(speed.x), y: Double(speed.y)) else { return false }
        let start = CGPoint(x: now.x - moved.x, y: now.y - moved.y)
        return !places.values.contains { $0.contains(start) }
    }

    // Or a button under the finger, which waits from the first touch, could keep the swipe from starting.
    func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}

/// Changes tabs with a sideways swipe. UIKit's own pan, because SwiftUI's drag cannot say before it begins that it only wants
/// to go sideways, and then the page under it would not scroll.
struct TabSwipe: UIGestureRecognizerRepresentable {
    let model: TabsModel
    let ownSwipes: OwnSwipes

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = ownSwipes
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        guard [.began, .changed, .ended].contains(pan.state) else { return }
        let next = model.tab.afterSwipe(moved: Double(pan.translation(in: nil).x))
        guard next != model.tab else { return }
        // One swipe, one tab: turning it off and on ends this one. The tab changes while the finger is still down. So the old page
        // is gone before the finger lifts, and a button the swipe began on does nothing.
        pan.isEnabled = false
        pan.isEnabled = true
        model.open(next)
    }
}

private struct KeepsSidewaysSwipes: ViewModifier {
    @Environment(\.ownSwipes) private var ownSwipes
    @State private var id = UUID()
    @State private var place = CGRect.zero
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { new in
                place = new
                if isShown { ownSwipes?.places[id] = new }
            }
            // A page under another one is still there, but its places must not count. When it comes back, they may not have moved.
            .onAppear {
                isShown = true
                ownSwipes?.places[id] = place
            }
            .onDisappear {
                isShown = false
                ownSwipes?.places[id] = nil
            }
    }
}
