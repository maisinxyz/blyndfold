import SwiftUI

/// The card stack: tap to flip, throw for the next card. For VoiceOver it is one element with one side.
struct StudyCards: View {
    /// A card on its way out. The stack under it has moved on already, so nothing is lost when Study is left meanwhile.
    private struct Flight: Identifiable {
        let id: Int
        let card: StackCard
        let isFlipped: Bool
        let start, end: CardSpot
    }

    let study: StudyModel
    let screenWidth: CGFloat
    @State private var drag = 0.0
    @State private var flights: [Flight] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let top = study.cards.first {
            stack
                .contentShape(Rectangle())
                .onTapGesture(perform: study.flip)
                .gesture(StudyDrag(moved: { drag = $0 }, ended: letGo))
                .keepsSidewaysSwipes()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(top.item.spoken(isFlipped: study.isFlipped))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { study.flip() }
                .accessibilityAction(named: "Flip card") { study.flip() }
                .accessibilityAction(named: "Next card") { throwCard(to: .left) }
        } else {
            // [P] A set where nothing can be asked: an empty card that says so.
            Text(StudyButtons.nothingToAsk)
                .look(.bodyLarge)
                .foregroundStyle(LookColors.softText)
                .multilineTextAlignment(.center)
                .padding(StudySizes.cardPadding)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .lookCard(fill: StudyColors.card, line: StudyColors.cardLine)
                .padding(.horizontal, StudySizes.cardInset)
                .padding(.bottom, StudySizes.underCard)
        }
    }

    private var stack: some View {
        ZStack {
            ZStack {
                ForEach(study.cards) { card in
                    let isTop = card.place == 0
                    StudyCard(card: card.item, isFlipped: isTop && study.isFlipped,
                              spot: CardMotion.spot(depth: card.place, drag: drag, reduceMotion: reduceMotion))
                        .zIndex(Double(-card.place))
                        // The one that was on top goes on as a flight, so here it is gone at once.
                        .transition(.asymmetric(insertion: .opacity, removal: .identity))
                }
            }
            .animation(reduceMotion ? StudySizes.fade : StudySizes.fly, value: study.cards.first?.id)
            ForEach(flights) { flight in
                StudyFlyingCard(card: flight.card, isFlipped: flight.isFlipped, start: flight.start, end: flight.end) {
                    flights.removeAll { $0.id == flight.id }
                }
            }
        }
        .padding(.horizontal, StudySizes.cardInset)
        .padding(.bottom, StudySizes.underCard)
    }

    private func letGo(at drag: Double) {
        if let side = CardMotion.thrown(by: drag) {
            throwCard(to: side)
        } else {
            withAnimation(reduceMotion ? nil : StudySizes.springBack) { self.drag = 0 }
        }
    }

    private func throwCard(to side: StudySide) {
        guard let top = study.cards.first else { return }
        let start = CardMotion.spot(depth: 0, drag: drag, reduceMotion: reduceMotion)
        let end = CardMotion.gone(from: start, to: side, width: Double(screenWidth), reduceMotion: reduceMotion)
        flights.append(Flight(id: top.id, card: top.item, isFlipped: study.isFlipped, start: start, end: end))
        drag = 0
        study.nextCard()
    }
}

/// Moves from its start to its end by itself, then says that it is done.
private struct StudyFlyingCard: View {
    let card: StackCard
    let isFlipped: Bool
    let start, end: CardSpot
    let isDone: () -> Void
    @State private var isGone = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        StudyCard(card: card, isFlipped: isFlipped, spot: isGone ? end : start)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(reduceMotion ? StudySizes.fade : StudySizes.fly) { isGone = true } completion: { isDone() }
            }
    }
}
