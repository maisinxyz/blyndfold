import SwiftUI

/// shortcut: a stand-in with every set as a button, the real Study screen replaces it.
struct StudyTabView: View {
    let model: TabsModel

    var body: some View {
        VStack(spacing: 0) {
            TopRow(facts: model.topRow)
            PlainPage(problems: model.problems) {
                Text("Study").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                if let message = model.message { Text(message) }
                ForEach(SetList(sets: model.store.sets, folders: model.store.folders).sets) { set in
                    if let request = model.keeper.continueRound(of: set.id) ?? model.keeper.newRound(of: set.id) {
                        PlainButton { model.start(request) } words: {
                            VStack(alignment: .leading) {
                                Text(set.name).font(.headline)
                                Text(request.startWords).font(.subheadline).foregroundStyle(PlainLook.muted)
                            }
                        }
                        .accessibilityAddTraits(.startsMediaSession)  // VoiceOver is silent then, so the question can be heard
                    }
                }
            }
        }
    }
}
