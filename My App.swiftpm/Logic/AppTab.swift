/// How far a finger must go to change tabs ([P]).
struct TabSwipeSettings {
    var sideways = 1.5    // this many times more sideways than up or down, or the page scrolls
    var distance = 60.0   // points
    var flick = 400.0     // points in a second. This fast, a shorter swipe is enough
}

/// The five tabs, in the order of the bar (D-49).
enum AppTab: CaseIterable, Identifiable {
    case settings, sets, study, stats, `break`

    /// The app opens here (D-60).
    static let first = AppTab.study

    var id: Self { self }

    var name: String {
        switch self {
        case .settings: "Settings"
        case .sets: "Sets"
        case .study: "Study"
        case .stats: "Stats"
        case .break: "Break"
        }
    }

    /// Whether a finger that begins to move this way wants another tab. If not, the page scrolls.
    static func isSwipe(x: Double, y: Double, settings: TabSwipeSettings = TabSwipeSettings()) -> Bool {
        abs(x) > settings.sideways * abs(y)
    }

    /// The tab after a swipe. To the left brings the next one, as if the pages lay next to each other. There is nothing past the ends.
    /// `moved` is in points and `speed` in points a second, both to the right.
    func afterSwipe(moved: Double, speed: Double, settings: TabSwipeSettings = TabSwipeSettings()) -> AppTab {
        // A finger that turned back at the end changed its mind.
        let turnedBack = moved * speed < 0 && abs(speed) >= settings.flick
        let isFlick = moved * speed > 0 && abs(speed) >= settings.flick
        guard !turnedBack, isFlick || abs(moved) >= settings.distance, let place = Self.allCases.firstIndex(of: self) else { return self }
        let next = place + (moved < 0 ? 1 : -1)
        return Self.allCases.indices.contains(next) ? Self.allCases[next] : self
    }
}
