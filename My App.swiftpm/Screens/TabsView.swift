import SwiftUI

/// The open tab with the bar under it. Only one tab exists at a time, so each one is made anew when it opens.
struct TabsView: View {
    let model: TabsModel

    var body: some View {
        GeometryReader { screen in
            VStack(spacing: 0) {
                page.frame(maxWidth: .infinity, maxHeight: .infinity)
                TabBar(chosen: model.tab, bottomInset: screen.safeAreaInsets.bottom, open: model.open)
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
    }

    @ViewBuilder private var page: some View {
        switch model.tab {
        case .settings: SettingsTabView(model: model)
        case .sets: SetsTabView(model: model)
        case .study: StudyTabView(model: model)
        case .stats: StatsTabView(model: model)
        case .break: BreakTabView(model: model)
        }
    }
}
