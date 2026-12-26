import SwiftUI

/// The five tabs at the bottom (ui-spec 3.6).
struct TabBar: View {
    private enum Look {
        static let buttonHeight: CGFloat = 66
        static let buttonTop: CGFloat = 6        // the icon and the name are in the middle of what is left
        static let iconGap: CGFloat = 5
        static let icon: CGFloat = 24
        static let pill = CGSize(width: 34, height: 4)
        static let pillTop: CGFloat = 5
        static let divider = CGSize(width: 1, height: 30)
        static let dividerTop: CGFloat = 20
        static let emptyBelow: CGFloat = 12      // so much of a button is empty and may reach into the room of the home indicator
        static let glide = Animation.timingCurve(0.3, 1.25, 0.5, 1, duration: 0.5)  // the curve of the drawings, with a small overshoot
        static let recolor = Animation.easeInOut(duration: 0.3)
    }

    let chosen: AppTab
    /// How much of the bottom of the screen belongs to the home indicator. With 34 the bar is 88 high, as in the pictures.
    let bottomInset: CGFloat
    let open: (AppTab) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in button(tab) }
        }
        .background { GeometryReader { bar in marks(width: bar.size.width / CGFloat(AppTab.allCases.count)) } }
        .frame(maxWidth: TabsLook.widest)
        .padding(.bottom, max(0, bottomInset - Look.emptyBelow))
        .frame(maxWidth: .infinity)
        .background(LookColors.background)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }

    private func button(_ tab: AppTab) -> some View {
        let isChosen = tab == chosen
        return Button { open(tab) } label: {
            VStack(spacing: Look.iconGap) {
                ZStack {
                    Icon(tab.icon, size: Look.icon).opacity(isChosen ? 0 : 1)
                    Image(decorative: "tab-" + tab.icon.rawValue)  // the same icon in white, filled with dark blue
                        .resizable()
                        .frame(width: Look.icon, height: Look.icon)
                        .opacity(isChosen ? 1 : 0)
                }
                Text(tab.name)
                    .look(.tabName)
                    .lineLimit(1)
                    .dynamicTypeSize(...DynamicTypeSize.large)  // five names have no room for more, as in Apple's own tab bar
            }
            .foregroundStyle(isChosen ? LookColors.white : LookColors.mutedText)
            .animation(reduceMotion ? nil : Look.recolor, value: isChosen)
            .padding(.top, Look.buttonTop)
            .frame(maxWidth: .infinity, minHeight: Look.buttonHeight)
        }
        .buttonStyle(LookPress())
        .accessibilityLabel(tab.name)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityShowsLargeContentViewer {  // holding a tab shows its name large
            Icon(tab.icon, size: Look.icon)
            Text(tab.name)
        }
    }

    /// The pill over the chosen tab, and the dividers between the tabs. `width` is that of one tab.
    private func marks(width: CGFloat) -> some View {
        let place = CGFloat(AppTab.allCases.firstIndex(of: chosen) ?? 0)
        return ZStack(alignment: .topLeading) {
            ForEach(1..<AppTab.allCases.count, id: \.self) { tab in
                Rectangle()
                    .fill(LookColors.strongLine)
                    .frame(width: Look.divider.width, height: Look.divider.height)
                    .offset(x: width * CGFloat(tab), y: Look.dividerTop)
            }
            Capsule()
                .fill(LookColors.white)
                .frame(width: Look.pill.width, height: Look.pill.height)
                .offset(x: width * (place + 0.5) - Look.pill.width / 2, y: Look.pillTop)
                .animation(reduceMotion ? nil : Look.glide, value: chosen)
        }
        .accessibilityHidden(true)
    }
}

private extension AppTab {
    var icon: Icon.Name {
        switch self {
        case .settings: .settings
        case .sets: .sets
        case .study: .study
        case .stats: .stats
        case .break: .breakCup
        }
    }
}
