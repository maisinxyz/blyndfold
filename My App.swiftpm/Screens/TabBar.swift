import SwiftUI

/// The five tabs at the bottom (ui-spec 3.6).
struct TabBar: View {
    let chosen: AppTab
    /// How much of the bottom of the screen belongs to the home indicator.
    let bottomInset: CGFloat
    let open: (AppTab) -> Void

    var body: some View {
        HStack {
            ForEach(AppTab.allCases) { tab in
                Button(tab.name) { open(tab) }
                    .frame(maxWidth: .infinity, minHeight: 66)
                    .accessibilityAddTraits(tab == chosen ? .isSelected : [])
            }
        }
        .padding(.bottom, bottomInset)
    }
}
