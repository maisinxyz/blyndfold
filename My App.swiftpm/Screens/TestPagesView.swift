import SwiftUI

/// The plain pages to hear and feel module 4 and to test the voice.
/// shortcut: remove it with its row in Settings when Vince has passed them.
struct TestPagesView: View {
    let model: SessionModel
    @State private var showsSounds = false
    @State private var showsVoiceTest = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PlainPage {
            Text("Test pages")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
                .padding(.top, PlainLook.margin)
            PlainButton { showsSounds = true } words: { Text("Sounds and voice") }
            PlainButton { showsVoiceTest = true } words: { Text("Voice test") }
            PlainButton { dismiss() } words: { Text("Done") }
        }
        .background(PlainLook.background)
        .preferredColorScheme(.dark)  // dark only (D-89)
        .sheet(isPresented: $showsSounds) { SoundCheckView() }
        .sheet(isPresented: $showsVoiceTest) {
            VoiceTestView(cards: model.store.sets.first { $0.name == "Biology" }?.cards ?? [], model: model.phonon)
        }
    }
}
