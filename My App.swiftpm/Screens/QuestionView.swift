import SwiftUI

/// One question: its answers as buttons, and the head to answer with. A flashcard has no answers to pick and no head.
struct QuestionView: View {
    let model: SessionModel
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { screen in
            let share = textSize.isAccessibilitySize ? PlainLook.headShareLargeText : PlainLook.headShare
            VStack(spacing: PlainLook.gap / 2) {
                topRow
                ScrollViewReader { page in
                    PlainPage(problems: model.problems) { question }
                        .onChange(of: model.state.question) { page.scrollTo("top", anchor: .top) }
                        // With large text the answers are further down. The one being read or picked comes into view by itself.
                        .onChange(of: marks) {
                            guard let marked = marks.firstIndex(where: { $0 != nil }) else { return }
                            withAnimation(reduceMotion ? nil : .default) { page.scrollTo(marked) }
                        }
                }
                if model.state.kind != .flashcard {
                    HeadPanel(model: model, size: min(HeadSettings().size, screen.size.width, (screen.size.height * share).rounded()))
                        .layoutPriority(1)  // or the words above the head shrink to make room for the scrolling part
                        .onDisappear(perform: model.putHeadAway)  // also when a flashcard comes, or a finger on it would never lift
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var marks: [AnswerMark?] { model.state.answers.indices.map(model.state.mark(ofAnswer:)) }

    private var topRow: some View {
        HStack {
            Button("Back", action: model.engine.back).accessibilityShowsLargeContentViewer()
            Button("Pause") { model.engine.pause(.button) }.accessibilityShowsLargeContentViewer()
            Spacer()
            Button("Skip", action: model.engine.skip).accessibilityShowsLargeContentViewer()
                .accessibilityAddTraits(.startsMediaSession)  // VoiceOver is silent then, so the next question can be heard
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)  // larger does not fit. Holding a button then shows its name large
        .buttonStyle(.bordered)
        .controlSize(.large)
        .tint(.white)
        .lineLimit(1)
        .minimumScaleFactor(PlainLook.smallest)
        .frame(maxWidth: PlainLook.widest)
        .padding(.horizontal, PlainLook.margin)
    }

    @ViewBuilder private var question: some View {
        let state = model.state
        Text(state.whereItIs)
            .id("top")
            .font(.subheadline)
            .foregroundStyle(PlainLook.muted)
        ProgressView(value: Double(state.bar.filter { $0 != nil }.count), total: Double(max(state.total, 1)))
            .tint(.white)
            .accessibilityLabel("Answered")
        if state.kind == .flashcard {
            PlainFlashcardView(state: state, engine: model.engine)
        } else {
            answers(state)
        }
    }

    @ViewBuilder private func answers(_ state: SessionState) -> some View {
        let marked = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        Text(state.card?.prompt ?? "")
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
        VStack(spacing: PlainLook.gap / 2) {
            ForEach(state.answers.indices, id: \.self) { answer in
                let mark = state.mark(ofAnswer: answer)
                PlainButton { model.engine.tapAnswer(answer) } words: {
                    marked {
                        Text(state.title(ofAnswer: answer))
                            .fontWeight(mark == nil ? .regular : .bold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if let mark { Label(mark.rawValue, systemImage: mark.icon).font(.subheadline.bold()) }
                    }
                }
                .accessibilityLabel(state.title(ofAnswer: answer))
                .accessibilityValue(mark?.rawValue ?? "")
                .id(answer)
            }
        }
        Text(state.hint)
            .font(.footnote)
            .foregroundStyle(PlainLook.muted)
            .accessibilityIdentifier("Hint " + state.kind.rawValue)  // never spoken. The drag tests find a card type by it
    }
}

private extension AnswerMark {
    var icon: String {
        switch self {
        case .reading: "speaker.wave.2.fill"
        case .current: "arrowtriangle.left.fill"
        case .right: "checkmark"
        case .wrong: "xmark"
        }
    }
}
