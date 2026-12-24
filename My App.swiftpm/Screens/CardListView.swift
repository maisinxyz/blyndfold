import SwiftUI

/// Every tunable number and colour for the card list. It has no approved picture. Colours are from ui-spec 3.1.
struct CardListSettings {
    var margin: CGFloat = 24         // at the sides (ui-spec 3.4)
    var setGap: CGFloat = 32         // between sets
    var cardGap: CGFloat = 8         // between rows in a list (ui-spec 3.4)
    var lineGap: CGFloat = 6         // between the lines inside a card
    var cardPadding: CGFloat = 16
    var corner: CGFloat = 20         // list rows (ui-spec 3.4)
    var lineWidth: CGFloat = 1       // outline of list rows
    var background = Color(red: 10 / 255, green: 10 / 255, blue: 11 / 255)     // Background #0A0A0B
    var card = Color(red: 19 / 255, green: 20 / 255, blue: 23 / 255)           // Card #131417
    var line = Color(red: 43 / 255, green: 44 / 255, blue: 48 / 255)           // Line #2B2C30
    var muted = Color(red: 164 / 255, green: 168 / 255, blue: 178 / 255)       // Muted text #A4A8B2
    var wrong = Color(red: 231 / 255, green: 154 / 255, blue: 158 / 255)       // Wrong text in Stats #E79A9E
}

/// Every starter card with its answers, to read them through.
struct CardListView: View {
    // Swift.Result by its full name: the app gets its own Result type (engineering-spec 4.3), which would hide it.
    @State private var loaded: Swift.Result<[StudySet], any Error>?  // nil until the file is read, once
    private let look = CardListSettings()

    var body: some View {
        ScrollView {
            // Not a lazy stack: VoiceOver can only jump to set names that already exist, and 75 cards are few.
            VStack(alignment: .leading, spacing: look.setGap) {
                switch loaded {
                case .success(let sets)?:
                    ForEach(sets) { studySet in
                        section(for: studySet)
                    }
                case .failure(let error)?:
                    Text(error.localizedDescription)
                        .font(.headline)
                        .foregroundStyle(.white)
                case nil:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(look.margin)
        }
        .background(look.background)
        .preferredColorScheme(.dark)  // dark only (D-89)
        .onAppear {
            guard loaded == nil else { return }
            loaded = Swift.Result { try StarterSets.load(from: AppFiles.url("starter-sets", ext: "json")) }
        }
    }

    private func section(for studySet: StudySet) -> some View {
        VStack(alignment: .leading, spacing: look.cardGap) {
            Text(studySet.name)
                .font(.title.bold())
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(studySet.cards.enumerated()), id: \.element.id) { index, card in
                CardListRow(number: index + 1, card: card, look: look)
            }
        }
    }
}

/// One card. Right and wrong are said in words, so colour never carries it alone (D-51).
private struct CardListRow: View {
    let number: Int
    let card: Card
    let look: CardListSettings

    var body: some View {
        VStack(alignment: .leading, spacing: look.lineGap) {
            Text(verbatim: "\(number). \(card.kind.words)")
                .font(.footnote)
                .foregroundStyle(look.muted)
            Text(card.prompt)
                .font(.headline)
                .foregroundStyle(.white)
            Text(verbatim: "Right: \(answer)")
                .foregroundStyle(.white)
            ForEach(card.wrong, id: \.self) { wrong in
                Text(verbatim: "Wrong: \(wrong)")
                    .foregroundStyle(look.wrong)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(look.cardPadding)
        .background(look.card, in: RoundedRectangle(cornerRadius: look.corner))
        .overlay {
            RoundedRectangle(cornerRadius: look.corner)
                .strokeBorder(look.line, lineWidth: look.lineWidth)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    /// True or false is stored in lower case (engineering-spec 4.3).
    private var answer: String {
        card.kind == .trueFalse ? card.answer.capitalized : card.answer
    }

    /// The whole card for VoiceOver. Each part is on its own line, so it pauses between them.
    private var spoken: String {
        var parts = ["Card \(number), \(card.kind.words)", card.prompt, "Right: \(answer)"]
        if !card.wrong.isEmpty {
            parts.append("Wrong: " + card.wrong.joined(separator: ", "))
        }
        return parts.joined(separator: "\n")
    }
}

private extension CardKind {
    /// The same words as the card type picker.
    var words: String {
        switch self {
        case .multipleChoice: "Multiple choice"
        case .trueFalse: "True or false"
        case .thisOrThat: "This or that"
        case .flashcard: "Flashcard"
        }
    }
}
