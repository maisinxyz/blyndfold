import SwiftUI

/// The sets to study.
struct StartView: View {
    let model: SessionModel
    @State private var showsSounds = false

    var body: some View {
        PlainPage(problems: model.problems) {
            Text("Study")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            if let message = model.message { Text(message) }
            ForEach(model.starts, id: \.set.id) { start in
                PlainButton { model.start(start.set.id) } words: {
                    VStack(alignment: .leading) {
                        Text(start.set.name).font(.headline)
                        Text(start.words).font(.subheadline).foregroundStyle(PlainLook.muted)
                    }
                }
                .accessibilityAddTraits(.startsMediaSession)  // VoiceOver is silent then, so the question can be heard
            }
            Text("Flashcards are left out for now. They come later.")
                .font(.footnote)
                .foregroundStyle(PlainLook.muted)
            // shortcut: opens the page to hear and feel module 4, remove when Vince has passed that module.
            PlainButton { showsSounds = true } words: { Text("Sounds and voice") }
        }
        .sheet(isPresented: $showsSounds) { SoundCheckView() }
    }
}
