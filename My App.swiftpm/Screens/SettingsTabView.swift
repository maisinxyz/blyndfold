import SwiftUI

/// shortcut: a stand-in, the real Settings screen replaces it. The row "Test pages" stays at the bottom until Vince has passed them.
struct SettingsTabView: View {
    let model: TabsModel
    @State private var showsTests = false

    var body: some View {
        VStack(spacing: 0) {
            TopRow(facts: model.topRow)
            PlainPage(problems: model.problems) {
                Text("Settings").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                PlainButton { showsTests = true } words: { Text("Test pages") }
            }
        }
        .sheet(isPresented: $showsTests) { TestPagesView(model: model.session) }
    }
}
