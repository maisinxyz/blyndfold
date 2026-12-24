import SwiftUI

/// Every tunable number and colour of the plain screens. They have no picture: module 8 replaces them. Colours are from ui-spec 3.1.
enum PlainLook {
    static let margin: CGFloat = 20
    static let gap: CGFloat = 12
    static let widest: CGFloat = 500       // on an iPad, the phone's layout in the middle
    static let smallest: CGFloat = 0.5     // text that must stay on one line shrinks this far
    static let touch: CGFloat = 44         // the least height of a button
    static let headShare: CGFloat = 0.45   // of the height of the screen
    static let headShareLargeText: CGFloat = 0.35  // the question needs more room then
    static let background = Color(red: 10 / 255, green: 10 / 255, blue: 11 / 255)  // Background #0A0A0B
    static let muted = Color(red: 164 / 255, green: 168 / 255, blue: 178 / 255)    // Muted text #A4A8B2
}

/// Words and buttons under each other, that scroll when they need more room. Problems with the files come first.
struct PlainPage<Content: View>: View {
    var problems: [String] = []
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PlainLook.gap) {
                ForEach(problems, id: \.self) { Label($0, systemImage: "exclamationmark.triangle") }
                content
            }
            .foregroundStyle(.white)
            .frame(maxWidth: PlainLook.widest, alignment: .leading)
            .padding(.horizontal, PlainLook.margin)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// A button as wide as the page.
struct PlainButton<Words: View>: View {
    let action: () -> Void
    @ViewBuilder var words: Words

    var body: some View {
        Button(action: action) {
            words
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: PlainLook.touch - 14, alignment: .leading)  // .bordered adds 7 above and below
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle)
        .tint(.white)
    }
}
