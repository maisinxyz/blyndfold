import SwiftUI

/// Shows the screen that fits the session, and tells the session when the app is left.
struct ContentView: View {
    let model: Swift.Result<SessionModel, any Error>

    var body: some View {
        Group {
            switch model {
            case .success(let model): SessionView(model: model)
            case .failure(let error): PlainPage { Text(error.localizedDescription).font(.headline) }
            }
        }
        .background(PlainLook.background)
        .preferredColorScheme(.dark)  // dark only (D-89)
    }
}

private struct SessionView: View {
    let model: SessionModel
    @State private var tabs: TabsModel  // it stays while a session runs, the tabs themselves do not
    @Environment(\.scenePhase) private var scenePhase

    init(model: SessionModel) {
        self.model = model
        _tabs = State(initialValue: TabsModel(session: model))
    }

    var body: some View {
        let page = model.state.page
        ZStack {
            if model.state.phase == .idle { TabsView(model: tabs) }
            if model.state.card != nil {
                // It stays under the pages, or the head would load again after every pause.
                QuestionView(model: model)
                    .allowsHitTesting(page == nil)
                    .accessibilityHidden(page != nil)
            }
            if let page {
                SessionPageView(page: page, problems: model.problems, press: model.engine.press)
                    .background(PlainLook.background)
            }
        }
        .environment(\.lookVibration, model.store.settings.vibration)
        .onChange(of: scenePhase) {
            if scenePhase != .active { model.engine.pause(.leftApp) }
        }
        .onChange(of: model.state.keepsScreenOn, initial: true) { _, keepsOn in
            UIApplication.shared.isIdleTimerDisabled = keepsOn
        }
    }
}
