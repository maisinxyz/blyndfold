import SwiftUI

/// shortcut: a stand-in, the real Break screen replaces it.
struct BreakTabView: View {
    let model: TabsModel

    var body: some View {
        VStack(spacing: 0) {
            TopRow(facts: model.topRow)
            PlainPage(problems: model.problems) {
                Text("Break").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            }
        }
    }
}
