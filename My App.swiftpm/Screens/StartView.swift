import SwiftUI

/// The sets to study.
struct StartView: View {
    let model: SessionModel
    @State private var showsNumbers = false
    @State private var showsSounds = false
    @State private var showsVoiceTest = false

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
            // shortcut: opens a plain page, module 9 replaces it with Stats.
            PlainButton { showsNumbers = true } words: { Text("Numbers") }
            // shortcut: opens the page to hear and feel module 4, remove when Vince has passed that module.
            PlainButton { showsSounds = true } words: { Text("Sounds and voice") }
            // shortcut: opens a page to test the voice, remove when Vince has decided.
            PlainButton { showsVoiceTest = true } words: { Text("Voice test") }
        }
        .sheet(isPresented: $showsNumbers) { NumbersView(model: model) }
        .sheet(isPresented: $showsSounds) { SoundCheckView() }
        .sheet(isPresented: $showsVoiceTest) {
            VoiceTestView(cards: model.starts.first { $0.set.name == "Biology" }?.set.cards ?? [], model: model.phonon, sessionVoice: model.voice)
        }
    }
}
