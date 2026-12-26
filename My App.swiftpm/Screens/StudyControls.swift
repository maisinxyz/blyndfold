import SwiftUI

/// Name, card number and bar: the same in every look, only the size of the name differs.
struct StudySetName: View {
    let study: StudyModel
    let font: LookFont
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let progress = study.progress  // once, because it goes through all sessions
        // With very large text the number goes under the name.
        let row = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                                               : AnyLayout(HStackLayout(alignment: .lastTextBaseline, spacing: 12))
        VStack(alignment: .leading, spacing: StudySizes.nameGap) {
            row {
                name(study.current?.name ?? "")
                    .foregroundStyle(LookColors.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                Text(progress?.words ?? "")
                    .look(.bodyLarge)
                    .foregroundStyle(LookColors.softText)
                    .fixedSize(horizontal: !textSize.isAccessibilitySize, vertical: true)
            }
            LookProgressBar(share: progress?.share ?? 0, label: "Progress through this set")
        }
    }

    /// Smaller until it is on one line. At half its size it may have more lines (ui-spec 3.13).
    private func name(_ words: String) -> some View {
        ViewThatFits(in: .horizontal) {
            ForEach(StudySizes.nameSteps, id: \.self) { share in
                StudyText(words, font: font, share: share).lineLimit(1)
            }
            StudyText(words, font: font, share: StudySizes.nameSteps.last ?? 1).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Previous set, Continue or Start, next set.
struct StudyButtons: View {
    let study: StudyModel
    let start: () -> Void

    var body: some View {
        let progress = study.progress, canStart = progress?.canStart ?? false, word = progress?.button ?? "Start"
        HStack(spacing: LookSpacing.buttons) {
            arrow("chevron.left", "Previous set", study.previous)
            Button(action: start) {
                HStack(spacing: 12) {
                    Image(systemName: "play.fill")
                    Text(word)
                }
            }
            .buttonStyle(LookButton(.main))
            .disabled(!canStart)
            .accessibilityLabel(word)
            .accessibilityHint(canStart ? "" : StudyButtons.nothingToAsk)
            .accessibilityAddTraits(.startsMediaSession)  // VoiceOver is silent then, so the question can be heard
            arrow("chevron.right", "Next set", study.next)
        }
    }

    /// The words the app already has for this.
    static let nothingToAsk = "There is nothing to study in this set yet."

    private func arrow(_ symbol: String, _ name: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(LookColors.white)
        }
        .buttonStyle(LookButton(.quiet, height: StudySizes.arrow))
        .frame(width: StudySizes.arrow)
        .disabled(!study.canChange)
        .accessibilityLabel(name)
    }
}

/// Text in a share of its size. It grows with the larger text setting as big text does, however small the share is.
struct StudyText: View {
    let words: String
    let font: LookFont
    let share: CGFloat
    @ScaledMetric(relativeTo: .largeTitle) private var percent: CGFloat = 100

    init(_ words: String, font: LookFont, share: CGFloat = 1) {
        self.words = words
        self.font = font
        self.share = share
    }

    var body: some View {
        let size = font.size * share * percent / 100
        Text(words)
            .font(.system(size: size, weight: font.weight))
            .tracking(size * font.spacing)
    }
}
