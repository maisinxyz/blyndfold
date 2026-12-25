import Foundation

extension SessionRound {
    /// The round a request asks for, new or from its place. The questions and the cards on Study both start here,
    /// so they always agree on the cards and their number.
    init(of request: RoundRequest, picker: inout any CardPicking) {
        // The first time through, no card may move to make room for practice.
        let difficulty = request.inSetOrder ? [:] : request.difficulty
        let cards = request.cards.filter(Self.canBeAsked)
        if let old = request.place {
            let place = picker.repaired(old, cards: cards, difficulty: difficulty, optionCount: request.optionCount)
            self.init(set: request.set, kind: request.kind, cards: cards, difficulty: difficulty,
                      queue: place.queue, position: place.position, answers: place.answers, seconds: place.activeSeconds)
        } else {
            let queue = picker.queue(for: cards, inSetOrder: request.inSetOrder, difficulty: difficulty, optionCount: request.optionCount)
            self.init(set: request.set, kind: request.kind, cards: cards, difficulty: difficulty, queue: queue)
        }
    }
}
