import SwiftUI

/// shortcut: a stand-in, the real Sets screen replaces it.
struct SetsTabView: View {
    let model: TabsModel

    var body: some View {
        VStack(spacing: 0) {
            TopRow(facts: model.topRow)
            PlainPage(problems: model.problems) {
                Text("Sets").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            }
        }
    }
}
