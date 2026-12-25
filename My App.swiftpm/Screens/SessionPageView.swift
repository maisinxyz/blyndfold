import SwiftUI

/// Whole set or missed, "Did you mean ...?", paused, the exit card and Set finished: a title, some words and buttons.
struct SessionPageView: View {
    let page: SessionPage
    let problems: [String]
    let press: (SessionAction) -> Void

    var body: some View {
        PlainPage(problems: problems) {
            Text(page.title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            ForEach(page.text, id: \.self) { Text($0).font(.title3) }
            ForEach(page.buttons, id: \.title) { button in
                PlainButton { press(button.action) } words: { Text(button.title).font(.headline) }
                    // VoiceOver is silent then, so the question can be heard. Exit reads nothing.
                    .accessibilityAddTraits(button.action == .exit ? [] : .startsMediaSession)
            }
        }
        .onChange(of: page.title, initial: true) { AccessibilityNotification.ScreenChanged().post() }  // VoiceOver goes to the new page
    }
}
