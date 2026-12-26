import SwiftUI

/// shortcut: a stand-in, the real Stats screen replaces it and the page Numbers.
struct StatsTabView: View {
    let model: TabsModel
    @State private var showsNumbers = false

    var body: some View {
        VStack(spacing: 0) {
            TopRow(facts: model.topRow)
            PlainPage(problems: model.problems) {
                Text("Stats").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                PlainButton { showsNumbers = true } words: { Text("Numbers") }
            }
        }
        .sheet(isPresented: $showsNumbers) { NumbersView(model: model.session) }
    }
}
