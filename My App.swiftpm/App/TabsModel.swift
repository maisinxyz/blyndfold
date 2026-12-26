import Foundation
import Observation

/// What the five tabs share: which one is open, what day it is, and the one way to start a session.
/// Everything else is asked from `store` and `keeper`, so nothing is kept twice.
@MainActor @Observable
final class TabsModel {
    let session: SessionModel
    private(set) var tab = AppTab.first
    private(set) var today: LocalDay
    /// The folder that shows on Sets. nil: Sets itself. Set it before `open(.sets)`.
    var folder: UUID?

    init(session: SessionModel) {
        self.session = session
        today = LocalDay(Date(), calendar: .current)
    }

    var store: Store { session.store }
    var keeper: SessionKeeper { session.keeper }
    var topRow: TopRowFacts { TopRowFacts(StudyDays(sessions: store.sessions), today: today) }
    /// About the files, in words for the user.
    var problems: [String] { store.problems.map(\.text) }
    /// Why a set did not start.
    var message: String? { session.message }

    func open(_ tab: AppTab) { self.tab = tab }

    /// A set was tapped, on Sets or in a folder: Study opens with it.
    func showSet(_ id: UUID) {
        store.choose(id)
        open(.study)
    }

    /// Every button that begins to study goes through here. `ContentView` then shows the session instead of the tabs.
    func start(_ request: RoundRequest) {
        session.start(request)
        // Exit, Back and Done all go to Study (ui-spec 4.9 to 4.11). A session that did not start leaves the user where they are.
        if session.state.phase != .idle { tab = .study }
    }

    /// After midnight, and when the user comes back to the app.
    func checkDay() {
        let now = LocalDay(Date(), calendar: .current)
        if now != today { today = now }  // the same day again would draw every tab anew
    }
}
