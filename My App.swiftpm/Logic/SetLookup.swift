import Foundation

/// The sets and cards that still exist, to find by id. Sessions only remember ids, and those can be deleted since.
struct SetLookup {
    private let sets: [UUID: StudySet]
    private let cards: [UUID: Card]
    let setOfCard: [UUID: UUID]
    private let askable: Set<UUID>

    init(_ all: [StudySet]) {
        // A damaged file can hold an id twice.
        sets = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        cards = Dictionary(all.flatMap(\.cards).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        setOfCard = Dictionary(all.flatMap { set in set.cards.map { ($0.id, set.id) } }, uniquingKeysWith: { first, _ in first })
        askable = Set(all.flatMap(\.cards).filter(SessionRound.canBeAsked).map(\.id))
    }

    func set(_ id: UUID) -> StudySet? { sets[id] }
    func card(_ id: UUID) -> Card? { cards[id] }

    /// Of a session. Without a set its cards came from several, and it is named as it was while it was played.
    func name(of set: UUID?) -> String {
        guard let set else { return "Missed cards" }
        return sets[set]?.name ?? "Deleted set"
    }
    /// nil when there is no single set to take it from.
    func cover(of set: UUID?) -> String? { set.flatMap { sets[$0]?.cover } }

    /// A button for those of the cards that a round can really ask, so its number is the number of questions. None: no button.
    func button(for cards: [UUID], words: (Int) -> String) -> CardsButton? {
        let cards = askable.intersection(cards)
        return cards.isEmpty ? nil : CardsButton(words: words(cards.count), cards: cards)
    }
}

/// A button that starts `SessionKeeper.pickedRound(of: cards)`.
struct CardsButton: Equatable {
    let words: String
    let cards: Set<UUID>
}
