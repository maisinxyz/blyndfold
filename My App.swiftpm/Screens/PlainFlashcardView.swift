import SwiftUI

/// A flashcard in a session: the card to tap, the heard words, and two buttons when there is no microphone.
/// It never reads `card.prompt` or `card.answer`, because one of them is the answer. `shownSide` is what may be seen and spoken.
/// shortcut: plain, module 8 replaces it with the screen of ui-spec 4.25.
struct PlainFlashcardView: View {
    let state: SessionState
    let engine: SessionEngine

    var body: some View {
        VStack(alignment: .leading, spacing: PlainLook.gap) {
            Text(state.flashcardLine)
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            PlainButton { engine.tapCard() } words: {
                Text(state.shownSide ?? "")
                    .font(.title2)
                    .padding(.vertical, PlainLook.margin)
            }
            .accessibilityHint("Turns the card over.")
            if !state.flashcardStatus.isEmpty { Text(state.flashcardStatus).font(.headline) }
            if let heard = state.flashcard?.heard, !heard.isEmpty {
                Text(line(of: heard))
                    .font(.title3)
                    .accessibilityLabel("You said: " + heard.map(\.text).joined(separator: " "))
            }
            ForEach(state.flashcardButtons, id: \.title) { button in
                PlainButton { engine.press(button.action) } words: { Text(button.title).font(.headline) }
                    .accessibilityAddTraits(.startsMediaSession)  // VoiceOver is silent then, so what follows can be heard
            }
        }
    }

    /// Words of the card are white and bold, the others gray.
    private func line(of heard: [HeardWord]) -> AttributedString {
        var line = AttributedString()
        for word in heard {
            var part = AttributedString(line.characters.isEmpty ? word.text : " " + word.text)
            part.foregroundColor = word.matches ? Color.white : PlainLook.muted
            if word.matches { part.inlinePresentationIntent = .stronglyEmphasized }
            line.append(part)
        }
        return line
    }
}
