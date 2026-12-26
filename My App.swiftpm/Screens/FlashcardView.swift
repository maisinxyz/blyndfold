import SwiftUI

/// Every tunable number of the flashcard question (ui-spec 4.25). Lines are measured from the top of the card.
enum FlashcardLook {
    // The card
    static let height: CGFloat = 216
    static let tilt = -1.2                       // degrees
    static let inside: CGFloat = 20              // left of the words, and right of a term
    static let insideRight: CGFloat = 14         // right of a definition, from the drawing
    static let eyeDistance: CGFloat = 1400       // how deep the turn looks, from the drawing
    static let flip = Animation.timingCurve(0.3, 0.75, 0.25, 1, duration: 0.55)
    static let paper = LookColors.hex(0xF7F6F1)
    static let ink = LookColors.hex(0x17181C)
    static let shadow = 0.6                      // from the drawing: 20 lower, 40 soft. SwiftUI counts half of that
    static let shadowRadius: CGFloat = 20
    static let shadowLower: CGFloat = 20
    static let behind: [(color: Color, turn: Double, lower: CGFloat)] = [  // the lowest first
        (LookColors.hex(0xB5B4AE), 3.2, 4), (LookColors.hex(0xD9D8D2), 1.3, 3),
    ]

    // Its lines
    static let redLine = LookColors.hex(0xE0888C)
    static let redLineTop: CGFloat = 44
    static let redLineHeight: CGFloat = 1.5
    static let blueLine = LookColors.hex(0xC3D0E6)
    static let lineGap: CGFloat = 34             // the first is this far under the red line: 78, 112, 146 and 180
    static let lineCount = 4
    static let termLine: CGFloat = 112

    // The writing. Spacing is a share of the size, from the drawing
    static let termSize: CGFloat = 54
    static let termSpacing: CGFloat = -0.01
    static let meaningSize: CGFloat = 27
    static let meaningSpacing: CGFloat = -0.005
    static let smallestSize: CGFloat = 20        // [P]

    // Under the card
    static let widest: CGFloat = 520             // [P] iPad (4.23)
    static let gap: CGFloat = 18                 // between the card's room and the part under it
    static let cardRoom: CGFloat = 240           // the least height for the card, with its corners that stick out
    static let under: CGFloat = 206
    static let leastUnder: CGFloat = 130         // [P] on a small phone: the bars and two lines of words
    static let statusHeight: CGFloat = 48
    static let statusGap: CGFloat = 20
    static let status = LookFont(26, .bold, spacing: -0.04)
    static let tick: CGFloat = 26
    static let tickGap: CGFloat = 10
    static let words = LookFont(22, .medium, spacing: -0.03, lineHeight: 1.4)
    static let wordsWidth: CGFloat = 330
    static let wordsTop: CGFloat = 2.3           // half of what line height 1.4 adds, SwiftUI leaves it out above the first line
    static let largestText = DynamicTypeSize.accessibility2  // [P] larger, a long word does not fit on a line
    static let buttonHeight: CGFloat = 58        // [P] both buttons as high as a main button

    // The bars. How high, how long once up and down takes, and how much later than the first it begins, from the drawing
    typealias Bar = (height: CGFloat, seconds: Double, delay: Double)
    static let bars: [Bar] = [(12, 0.9, 0), (22, 0.8, 0.15), (34, 1, 0.3), (44, 0.85, 0.1),
                              (30, 0.95, 0.25), (40, 0.9, 0.4), (24, 1.05, 0.05), (14, 0.8, 0.2)]
    static let barWidth: CGFloat = 5
    static let barGap: CGFloat = 5
    static let barLow = 0.35                     // the lowest share of its height, and [P] where it rests while the voice reads
}

/// A flashcard on the question screen: the card, then the bars or the result, then the words that were heard (ui-spec 4.25).
/// Give it all the room from 18 under the question (at least 84 high) to the bottom row, over the whole width of the screen:
/// it has its own margins, because the corners of the tilted cards stick out into them.
struct FlashcardView: View {
    let model: SessionModel
    @Environment(\.dynamicTypeSize) private var textSize

    private var state: SessionState { model.state }

    var body: some View {
        GeometryReader { space in
            let look = FlashcardLook.self
            let under = min(look.under, max(look.leastUnder, space.size.height - look.cardRoom - look.gap))
            let width = max(0, min(space.size.width, look.widest) - 2 * LookSpacing.narrowMargin)
            ScrollView {  // only moves when a small phone or large text needs more room
                VStack(spacing: look.gap) {
                    card(width: width)
                        .frame(height: max(look.cardRoom, space.size.height - under - look.gap))
                    VStack(spacing: look.statusGap) {
                        status.frame(minHeight: look.statusHeight)
                        if !heard.characters.isEmpty {
                            words.frame(height: under - look.statusHeight - look.statusGap)
                        }
                    }
                    .frame(width: width)
                }
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .dynamicTypeSize(...FlashcardLook.largestText)
        // The heard words are not announced one by one: the microphone would hear VoiceOver.
        .onChange(of: state.flashcard?.result) { _, result in
            guard result != nil, !state.flashcardStatus.isEmpty else { return }
            AccessibilityNotification.Announcement(state.flashcardStatus).post()
        }
    }

    @ViewBuilder private func card(width: CGFloat) -> some View {
        if let card = state.card, let flashcard = state.flashcard {
            FlashcardPaper(term: card.prompt, meaning: card.answer, showsTerm: flashcard.showsTerm, width: width, tap: model.engine.tappedCard)
                .id(state.question)
                .transition(.identity)  // the old card goes at once, also halfway a turn
        }
    }

    // MARK: Under the card

    @ViewBuilder private var status: some View {
        if let result = state.flashcard?.result {
            HStack(spacing: FlashcardLook.tickGap) {
                if result == .right { Tick() }
                if !state.flashcardStatus.isEmpty { Text(state.flashcardStatus).look(FlashcardLook.status) }
            }
            .foregroundStyle(result == .wrong ? LookColors.wrongText : LookColors.white)
        } else if state.flashcard?.canListen == true {
            ListeningBars(isMoving: state.phase == .listening)
        } else {
            buttons
        }
    }

    /// Without a microphone: Knew it and Missed it, under each other with very large text.
    private var buttons: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: LookSpacing.buttons))
            : AnyLayout(HStackLayout(spacing: LookSpacing.buttons))
        return layout {
            ForEach(state.flashcardButtons, id: \.title) { button in
                Button(button.title) { model.engine.press(button.action) }
                    .buttonStyle(LookButton(button.action == .knewIt ? .main : .quiet, height: FlashcardLook.buttonHeight))
                    .accessibilityAddTraits(.startsMediaSession)  // VoiceOver is silent then, so the answer or the next card can be heard
            }
        }
    }

    /// A long answer scrolls, with the newest words in view.
    private var words: some View {
        ScrollView {
            Text(heard)
                .look(FlashcardLook.words)
                .foregroundStyle(LookColors.mutedText)
                .multilineTextAlignment(.center)
                .frame(maxWidth: FlashcardLook.wordsWidth)
                .padding(.top, FlashcardLook.wordsTop)
                .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .defaultScrollAnchor(.top, for: .alignment)
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
    }

    /// "Listening" until the first word. A word that matches is white and bold.
    private var heard: AttributedString {
        guard let flashcard = state.flashcard else { return AttributedString() }
        if flashcard.heard.isEmpty { return AttributedString(flashcard.result == nil ? state.flashcardStatus : "") }
        var text = AttributedString()
        for word in flashcard.heard {
            var part = AttributedString(word.text)
            if word.matches {
                part.foregroundColor = LookColors.white
                part.inlinePresentationIntent = .stronglyEmphasized
            }
            if !text.characters.isEmpty { text += AttributedString(" ") }
            text += part
        }
        return text
    }
}

/// The tick of picture 51. It grows with the word next to it.
private struct Tick: View {
    @ScaledMetric(relativeTo: .largeTitle) private var size = FlashcardLook.tick

    var body: some View {
        TickLine()
            .stroke(style: StrokeStyle(lineWidth: size * 2.8 / 22, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Drawn on a square of 22, as in the drawing.
private struct TickLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 4.5, y: 11.5))
        path.addLine(to: CGPoint(x: 8.8, y: 15.8))
        path.addLine(to: CGPoint(x: 17.5, y: 6.5))
        return path.applying(CGAffineTransform(scaleX: rect.width / 22, y: rect.height / 22))
    }
}
