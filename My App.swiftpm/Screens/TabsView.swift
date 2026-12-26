import SwiftUI

/// The numbers of the frame around the tabs.
enum TabsLook {
    static let widest: CGFloat = 520  // on an iPad, the phone's layout in the middle (ui-spec 4.23)
}

/// The open tab with the bar under it. Only one tab exists at a time, so each one is made anew when it opens.
/// The dots are drawn here, so a tab has no background of its own.
struct TabsView: View {
    let model: TabsModel
    @State private var ownSwipes = OwnSwipes()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { screen in
            VStack(spacing: 0) {
                page
                    .frame(maxWidth: TabsLook.widest, maxHeight: .infinity)
                    .frame(maxWidth: .infinity)
                TabBar(chosen: model.tab, bottomInset: screen.safeAreaInsets.bottom, open: model.open)
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .ignoresSafeArea(.keyboard)  // a sheet with a keyboard must not push the bar up behind it
        .background { LookBackground() }
        .contentShape(Rectangle())   // or a swipe between two parts of a page would not count
        .gesture(TabSwipe(model: model, ownSwipes: ownSwipes))
        .environment(\.ownSwipes, ownSwipes)
        .onAppear(perform: model.checkDay)
        .onChange(of: scenePhase) {
            if scenePhase == .active { model.checkDay() }
        }
        // It can come on any thread.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in model.checkDay() }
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
