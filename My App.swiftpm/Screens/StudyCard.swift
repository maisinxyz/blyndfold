import SwiftUI

/// One card with its two sides, at its place in the stack.
struct StudyCard: View {
    let card: StackCard
    let isFlipped: Bool
    let spot: CardSpot
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        StudyTurn(angle: isFlipped ? 180 : 0, fades: reduceMotion, front: front, back: back)
            .animation(reduceMotion ? StudySizes.fade : StudySizes.flip, value: isFlipped)
            .scaleEffect(spot.scale, anchor: .bottom)
            .rotationEffect(.degrees(spot.tilt), anchor: .bottom)
            .offset(x: spot.x, y: spot.y)
            .opacity(spot.opacity)
    }

    private var front: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    kind
                    Spacer(minLength: 0)
                    number
                }
                VStack(alignment: .leading) {  // with larger text
                    kind
                    number
                }
            }
            StudyCardWords(words: card.words.front, font: LookType.flashcardQuestion.font)
            Text("Tap to flip, swipe for the next card").look(.streak).foregroundStyle(LookColors.mutedText)
        }
        .opacity(spot.showsWords ? 1 : 0)
        .modifier(StudyCardSide(fill: StudyColors.card, line: StudyColors.cardLine))
    }

    private var kind: some View { Text(card.words.type).look(.periodSwitch).foregroundStyle(LookColors.white) }
    private var number: some View { Text(card.numberWords).look(.streak).foregroundStyle(LookColors.mutedText) }

    private var back: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Answer").look(.periodSwitch).foregroundStyle(StudyColors.answerWord)
            StudyCardWords(words: card.words.back, font: LookFont(38, .heavy, spacing: -0.04))
            Text("Tap to flip back").look(.streak).foregroundStyle(LookColors.mutedText)
        }
        .modifier(StudyCardSide(fill: LookColors.cardBack, line: LookColors.cardBackLine))
    }
}

/// The question or the answer in the middle. It shrinks to 70% at most, then it scrolls (ui-spec 3.13).
private struct StudyCardWords: View {
    let words: String
    let font: LookFont

    var body: some View {
        ViewThatFits(in: .vertical) {
            ForEach(StudySizes.cardSteps, id: \.self) { text($0) }
            ScrollView { text(StudySizes.cardSteps.last ?? 1) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func text(_ share: CGFloat) -> some View {
        StudyText(words, font: font, share: share)
            .foregroundStyle(LookColors.white)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct StudyCardSide<Fill: ShapeStyle>: ViewModifier {
    let fill: Fill
    let line: Color

    func body(content: Content) -> some View {
        content
            .padding(StudySizes.cardPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                RoundedRectangle(cornerRadius: LookCorner.standard)
                    .fill(fill)
                    .strokeBorder(line, lineWidth: 1)
                    .shadow(color: .black.opacity(0.55), radius: 15, y: 14)
            }
    }
}

/// Turns the front over to the back. `angle` is animated itself, because only so the sides can change places exactly halfway:
/// SwiftUI shows a view from behind as its mirror image. With Reduce Motion the same number is a fade.
private struct StudyTurn<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let fades: Bool
    let front: Front
    let back: Back

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let turned = angle / 180, showsBack = angle >= 90
        ZStack {
            front
                .opacity(fades ? 1 - turned : (showsBack ? 0 : 1))
                .rotation3DEffect(.degrees(fades ? 0 : angle), axis: (x: 0, y: 1, z: 0), perspective: 0.3)
            back
                .opacity(fades ? turned : (showsBack ? 1 : 0))
                .rotation3DEffect(.degrees(fades ? 0 : angle - 180), axis: (x: 0, y: 1, z: 0), perspective: 0.3)
        }
    }
}
