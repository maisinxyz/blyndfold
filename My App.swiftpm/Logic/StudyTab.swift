import Foundation

/// The numbers of Study ([P] where ui-spec 4.1 says Proposed).
struct StudySettings {
    var tiles = 3                // sets under Recent sets
    var mostlyFlashcards = 0.5   // over this share of flashcards a set opens with the card stack
    var cardsBehind = 2          // that show under the card on top
}

/// The three looks of Study (ui-spec 4.1).
enum StudyLook: CaseIterable {
    case cards, cover, recent
}

/// Which set Study shows, and in which look. Made each time Study opens.
struct StudyTab {
    let look: StudyLook  // stays while the user goes through the sets
    /// In the order they had when Study opened. Studying a set moves it to the front of the lists, and with an order that
    /// moves along, the arrows would go back and forth between two sets.
    private(set) var sets: [StudySet] = []
    private var currentID: UUID?
    private let settings: StudySettings

    /// `sets` in the order of the lists, the one studied last first. `current` is the one the app remembers.
    /// `isWide` is iPad and Mac: only the cover there (D-168).
    init(sets: [StudySet], current: UUID?, isWide: Bool, settings: StudySettings = StudySettings(),
         random: inout some RandomNumberGenerator) {
        self.settings = settings
        let set = sets.first { $0.id == current } ?? sets.first
        let flashcards = set.map { $0.cards.filter { $0.kind == .flashcard }.count } ?? 0
        if isWide {
            look = .cover
        } else if Double(flashcards) > settings.mostlyFlashcards * Double(set?.cards.count ?? 0) {
            look = .cards
        } else {
            look = StudyLook.allCases.randomElement(using: &random) ?? .cover
        }
        update(sets: sets)
        select(current)
    }

    /// nil: there are no sets, so Study shows "Add your first set".
    var current: StudySet? { index.map { sets[$0] } }

    /// The next sets in the order, round and round, without the current one.
    var tiles: [StudySet] {
        guard let index else { return [] }
        return (1..<max(1, sets.count)).prefix(settings.tiles).map { sets[(index + $0) % sets.count] }
    }

    mutating func next() { move(by: 1) }
    mutating func previous() { move(by: -1) }

    /// A tile, or a row on Sets. A set that is gone changes nothing.
    mutating func select(_ set: UUID?) {
        if sets.contains(where: { $0.id == set }) { currentID = set }
    }

    /// The sets changed while Study is open. Deleted ones go, new ones come last [P], and the others stay where they are.
    mutating func update(sets new: [StudySet]) {
        let setOf = Dictionary(new.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var seen = Set<UUID>()
        sets = (sets.map(\.id) + new.map(\.id)).compactMap { seen.insert($0).inserted ? setOf[$0] : nil }
        if index == nil { currentID = sets.first?.id }
    }

    private var index: Int? { sets.firstIndex { $0.id == currentID } }
    private mutating func move(by step: Int) {
        guard let index else { return }
        currentID = sets[(index + step + sets.count) % sets.count].id
    }
}
