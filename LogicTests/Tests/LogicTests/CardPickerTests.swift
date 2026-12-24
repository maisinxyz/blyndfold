import Foundation
import Testing
@testable import Logic

/// Random numbers that are the same every time for one seed.
private struct Seeded: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct CardPickerTests {
    private let seeds = UInt64(1)...300

    private func picker(_ seed: UInt64) -> CardPicker { CardPicker(random: Seeded(state: seed)) }
    private func card(_ kind: CardKind = .multipleChoice) -> Card {
        switch kind {
        case .multipleChoice: Card(id: UUID(), kind: kind, prompt: "?", answer: "A", wrong: ["B", "C", "D"])
        case .trueFalse: Card(id: UUID(), kind: kind, prompt: "?", answer: "false", wrong: [])
        case .thisOrThat: Card(id: UUID(), kind: kind, prompt: "?", answer: "A", wrong: ["B"])
        case .flashcard: Card(id: UUID(), kind: kind, prompt: "Term", answer: "Meaning", wrong: [])
        }
    }
    private func cards(_ count: Int) -> [Card] { (0..<count).map { _ in card() } }
    private func queue(_ cards: [Card], seed: UInt64 = 1, inSetOrder: Bool = true, difficulty: [UUID: Double] = [:], options: Int = 3) -> [QueuedCard] {
        var picker = picker(seed)
        return picker.queue(for: cards, inSetOrder: inSetOrder, difficulty: difficulty, optionCount: options)
    }
    private func place(_ queue: [QueuedCard], at position: Int, answers: [AnswerRecord] = []) -> Place {
        Place(set: UUID(), kind: .wholeSet, queue: queue, position: position, answers: answers, activeSeconds: 60, saved: Date(timeIntervalSince1970: 0))
    }
    private func answer(_ card: UUID, _ result: Logic.Result = .right) -> AnswerRecord {
        AnswerRecord(card: card, result: result, seconds: 1, peeled: false, corrected: false, mode: .manual)
    }
    /// Where the practice of this card waits.
    private func practice(of card: UUID, in queue: [QueuedCard]) -> [Int] {
        queue.indices.filter { queue[$0].isPractice && queue[$0].card == card }
    }

    // MARK: Order

    @Test func theFirstTimeKeepsTheOrderOfTheSet() {
        let cards = cards(15)
        let difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, 1.0) })
        #expect(queue(cards, difficulty: difficulty).map(\.card) == cards.map(\.id))
    }

    @Test func laterRoundsAreShuffledAndHoldEveryCardOnce() {
        let cards = cards(15)
        var orders = Set<[UUID]>()
        for seed in seeds {
            let queue = queue(cards, seed: seed, inSetOrder: false)
            #expect(queue.count == 15)
            #expect(Set(queue.map(\.card)) == Set(cards.map(\.id)))
            #expect(queue.allSatisfy { !$0.isPractice && !$0.usedPrevious && !$0.isCorrecting })
            orders.insert(queue.map(\.card))
        }
        #expect(orders.count > 290)
    }

    @Test func neverThreeHardCardsInARowWhileAnEasierOneIsLeft() {
        let cards = cards(15)
        for seed in seeds {
            // From no hard cards to only hard ones.
            let hard = Set(cards.prefix(Int(seed % 16)).map(\.id))
            let difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, hard.contains($0.id) ? 0.61 : 0.6) })
            let isHard = queue(cards, seed: seed, inSetOrder: false, difficulty: difficulty).map { hard.contains($0.card) }
            #expect(isHard.filter { $0 }.count == hard.count)
            for index in isHard.indices.dropFirst(2) where isHard[index - 2...index].allSatisfy({ $0 }) {
                #expect(isHard[index...].allSatisfy { $0 }, "An easier card was left, seed \(seed)")
            }
        }
    }

    @Test func aCardThatWasNeverAnsweredIsNotHard() {
        let cards = cards(9)
        let hard = cards.prefix(6).map(\.id)
        let queue = queue(cards, inSetOrder: false, difficulty: Dictionary(uniqueKeysWithValues: hard.map { ($0, 0.9) }))
        #expect(queue.prefix(3).contains { !hard.contains($0.card) })
    }

    @Test func noCardsAndTheSameCardTwiceAreFine() {
        let one = card()
        #expect(queue([], inSetOrder: false).isEmpty)
        #expect(queue([one, one]).count == 1)
    }

    // MARK: Shown answers

    @Test func multipleChoiceShowsTheRightOneAndRandomWrongOnes() {
        let card = card()
        var three = Set<[String]>(), four = Set<[String]>()
        for seed in seeds {
            three.insert(queue([card], seed: seed)[0].shownAnswers)
            four.insert(queue([card], seed: seed, options: 4)[0].shownAnswers)
        }
        #expect(three.allSatisfy { $0.count == 3 && Set($0).count == 3 && $0.contains("A") })
        #expect(four.allSatisfy { $0.sorted() == ["A", "B", "C", "D"] })
        // Every pair of wrong ones in every order: 3 pairs, 6 orders. And 24 orders of four.
        #expect(three.count == 18)
        #expect(four.count == 24)
    }

    @Test func aBrokenOptionCountIsKeptBetweenThreeAndFour() {
        #expect([-1, 0, 2, 3, 4, 5, 99].map { queue([card()], options: $0)[0].shownAnswers.count } == [3, 3, 3, 3, 4, 4, 4])
    }

    @Test func theOtherTypesShowWhatTheyNeed() {
        let cards = [card(.trueFalse), card(.thisOrThat), card(.flashcard)]
        var sides = Set<[String]>(), termFirst = Set<Bool>()
        for seed in seeds {
            let queue = queue(cards, seed: seed)
            #expect(queue[0].shownAnswers == ["true", "false"])
            sides.insert(queue[1].shownAnswers)
            #expect(queue[2].shownAnswers.isEmpty)
            termFirst.insert(queue[2].termFirst)
        }
        #expect(sides == [["A", "B"], ["B", "A"]])
        #expect(termFirst == [true, false])
    }

    // MARK: Practice

    @Test(arguments: [Logic.Result.wrong, .skipped]) func aMissedCardComesBackAfterThreeToFiveOthers(result: Logic.Result) {
        let queue = queue(cards(15))
        var gaps = Set<Int>()
        for seed in seeds {
            var picker = picker(seed)
            let after = picker.afterAnswer(result, at: 4, in: queue, difficulty: [:])
            let practice = practice(of: queue[4].card, in: after)
            #expect(after.count == 16 && practice.count == 1)
            gaps.insert(practice[0] - 4 - 1)
            #expect(after.filter { !$0.isPractice }.map(\.card) == queue.map(\.card))
        }
        #expect(gaps == [3, 4, 5])
    }

    @Test func aRightCardDoesNotComeBack() {
        let queue = queue(cards(15))
        var picker = picker(1)
        #expect(picker.afterAnswer(.right, at: 4, in: queue, difficulty: [:]).count == 15)
    }

    @Test func practiceComesBackOnceMoreWhenWrong() {
        let start = queue(cards(20))
        let card = start[0].card
        for seed in seeds {
            var picker = picker(seed)
            let first = picker.afterAnswer(.wrong, at: 0, in: start, difficulty: [:])
            let turn = practice(of: card, in: first)[0]
            #expect(picker.afterAnswer(.right, at: turn, in: first, difficulty: [:]).count == 21)
            #expect(picker.afterAnswer(.skipped, at: turn, in: first, difficulty: [:]).count == 21)
            let second = picker.afterAnswer(.wrong, at: turn, in: first, difficulty: [:])
            let turns = practice(of: card, in: second)
            #expect(turns.count == 2 && (3...5).contains(turns[1] - turns[0] - 1))
            #expect(picker.afterAnswer(.wrong, at: turns[1], in: second, difficulty: [:]).count == 22)
        }
    }

    @Test func nearTheEndACardOnlyComesBackIfItCanStillBePlayed() {
        let queue = queue(cards(10))
        for seed in seeds {
            var picker = picker(seed)
            // With 3 left it would stand behind the last new card, where the round is over.
            for position in 6...9 { #expect(picker.afterAnswer(.wrong, at: position, in: queue, difficulty: [:]).count == 10) }
            #expect(practice(of: queue[5].card, in: picker.afterAnswer(.wrong, at: 5, in: queue, difficulty: [:])) == [9])
            #expect([8, 9].contains(practice(of: queue[4].card, in: picker.afterAnswer(.wrong, at: 4, in: queue, difficulty: [:])).first))
        }
    }

    @Test func correctingAnAnswerNeverLeavesTwoPracticeTurns() {
        let start = queue(cards(20))
        let card = start[0].card
        for seed in seeds {
            var picker = picker(seed)
            var queue = picker.afterAnswer(.wrong, at: 0, in: start, difficulty: [:])
            queue = picker.afterAnswer(.skipped, at: 0, in: queue, difficulty: [:])
            #expect(practice(of: card, in: queue).count == 1)
            #expect(picker.afterAnswer(.right, at: 0, in: queue, difficulty: [:]).map(\.card) == start.map(\.card))
            // The same for a practice turn. It still may come back only twice in all.
            let turn = practice(of: card, in: queue)[0]
            queue = picker.afterAnswer(.wrong, at: turn, in: queue, difficulty: [:])
            queue = picker.afterAnswer(.wrong, at: turn, in: queue, difficulty: [:])
            #expect(practice(of: card, in: queue).count == 2)
            #expect(practice(of: card, in: picker.afterAnswer(.right, at: turn, in: queue, difficulty: [:])) == [turn])
        }
    }

    /// Previous question was used on the practice of card 0, then the user flipped back to card 0. That old mark must not save
    /// the practice, or two of them would wait. Only while card 0 is corrected from right behind it does it stay.
    @Test func anOldMarkNeverLeavesTwoPracticeTurns() {
        let start = queue(cards(12)), card = start[0].card
        for seed in seeds {
            var picker = picker(seed)
            var queue = picker.afterAnswer(.wrong, at: 0, in: start, difficulty: [:])
            queue[practice(of: card, in: queue)[0]].usedPrevious = true
            let again = picker.afterAnswer(.wrong, at: 0, in: queue, difficulty: [:])
            #expect(practice(of: card, in: again).count == 1 && again.allSatisfy { !$0.usedPrevious })
            #expect(practice(of: card, in: picker.afterAnswer(.right, at: 0, in: queue, difficulty: [:])).isEmpty)

            var behind = start
            behind[0].isCorrecting = true
            behind.insert(start[0], at: 1)
            behind[1].isPractice = true
            #expect(practice(of: card, in: picker.afterAnswer(.right, at: 0, in: behind, difficulty: [:])).isEmpty)
            behind[1].usedPrevious = true
            #expect(practice(of: card, in: picker.afterAnswer(.right, at: 0, in: behind, difficulty: [:])) == [1])
        }
    }

    /// Hard cards may swap places with easier ones, but not the card a correction came from.
    @Test func onlyTheCardACorrectionCameFromKeepsItsPlace() {
        let cards = cards(6), hard = Dictionary(uniqueKeysWithValues: cards.prefix(4).map { ($0.id, 0.9) })
        var queue = queue(cards), picker = picker(1)
        for index in 1...3 { queue[index].usedPrevious = true }  // H H H H e e
        #expect(breaks(picker.afterAnswer(.right, at: 1, in: queue, difficulty: hard), hard: Set(hard.keys)).isEmpty)
        queue[1].isCorrecting = true
        let after = picker.afterAnswer(.right, at: 1, in: queue, difficulty: hard)
        #expect(after[2].card == cards[2].id && after[3].card == cards[4].id)
    }

    @Test func practiceMixesItsOwnAnswersAgain() {
        let cards = [card(), card(.trueFalse), card(.thisOrThat), card(.flashcard)] + cards(8)
        let start = queue(cards)
        var orders = Set<[String]>()
        for seed in seeds {
            for position in 0..<4 {
                var picker = picker(seed), before = start
                before[position].usedPrevious = true
                before[position].isCorrecting = true
                let after = picker.afterAnswer(.wrong, at: position, in: before, difficulty: [:])
                let turn = after[practice(of: start[position].card, in: after)[0]]
                #expect(turn.shownAnswers.sorted() == start[position].shownAnswers.sorted())
                #expect(!turn.usedPrevious && !turn.isCorrecting)
                if position == 0 { orders.insert(turn.shownAnswers) }
                if position == 1 { #expect(turn.shownAnswers == ["true", "false"]) }
            }
        }
        #expect(orders.count == 6)
    }

    @Test func aBrokenPositionChangesNothing() {
        let queue = queue(cards(5))
        var picker = picker(1)
        for position in [-1, 5, 99] { #expect(picker.afterAnswer(.wrong, at: position, in: queue, difficulty: [:]).count == 5) }
    }

    /// Plays whole rounds with random answers, and corrects some of them.
    @Test func wholeRoundsKeepEveryRule() {
        for seed in seeds {
            var random = Seeded(state: seed &* 7919), picker = picker(seed)
            let cards = cards(Int.random(in: 1...30, using: &random))
            var queue = picker.queue(for: cards, inSetOrder: false, difficulty: [:], optionCount: 3)
            var lastTurn: [UUID: Int] = [:], practiceTurns: [UUID: Int] = [:], answers: [AnswerRecord] = [], position = 0
            while position <= queue.lastIndex(where: { !$0.isPractice })! {
                let turn = queue[position], played = queue[...position].map(\.card)
                if turn.isPractice {
                    #expect((3...5).contains(position - lastTurn[turn.card]! - 1), "seed \(seed)")
                    practiceTurns[turn.card, default: 0] += 1
                }
                for _ in 0..<Int.random(in: 1...2, using: &random) {
                    let result = [Logic.Result.right, .wrong, .wrong, .skipped].randomElement(using: &random)!
                    queue = picker.afterAnswer(result, at: position, in: queue, difficulty: [:])
                }
                if !turn.isPractice { answers.append(answer(turn.card)) }
                #expect(queue[...position].map(\.card) == played)
                #expect(!queue.last!.isPractice)
                lastTurn[turn.card] = position
                position += 1
            }
            #expect(practiceTurns.values.allSatisfy { $0 <= 2 })
            #expect(Set(answers.map(\.card)) == Set(cards.map(\.id)))
            #expect(Score(answers).total == cards.count)
        }
    }

    // MARK: Practice and hard cards

    /// Where a third hard turn in a row plays while an easier one still waits.
    private func breaks(_ queue: [QueuedCard], hard: Set<UUID>) -> [Int] {
        queue.indices.dropFirst(2).filter { index in
            queue[index - 2...index].allSatisfy { hard.contains($0.card) } && queue[index...].contains { !hard.contains($0.card) }
        }
    }

    /// The case the check found: Q2, Q5 and the practice of Q4 stood next to each other.
    @Test func practiceMakesNoThirdHardCardInARow() {
        let cards = cards(8), hardOnes = [0, 2, 3, 5]  // H e H H e H e e
        let hard = Set(hardOnes.map { cards[$0].id }), start = queue(cards)
        for seed in seeds {
            var picker = picker(seed)
            let after = picker.afterAnswer(.wrong, at: 0, in: start, difficulty: Dictionary(uniqueKeysWithValues: hard.map { ($0, 0.9) }))
            #expect(breaks(after, hard: hard).isEmpty, "seed \(seed)")
            #expect((4...6).contains(practice(of: cards[0].id, in: after)[0]))
        }
    }

    /// Vince, 2026-12-24: practice wins over the rule for hard cards, and a round may end with several hard ones.
    @Test func practiceMayBeAThirdHardCardAndHardCardsMayEndTheRound() {
        let cards = cards(8), hard = Dictionary(uniqueKeysWithValues: cards.dropLast().map { ($0.id, 0.9) })
        for seed in seeds {
            var picker = picker(seed)
            let queue = picker.queue(for: cards, inSetOrder: false, difficulty: hard, optionCount: 3)
            #expect(queue.count == 8 && queue.suffix(3).allSatisfy { hard[$0.card] != nil })
            // The easy card played among the first three, so from here on everything is hard.
            let after = picker.afterAnswer(.wrong, at: 3, in: queue, difficulty: hard)
            let turns = practice(of: queue[3].card, in: after)
            #expect(turns.count == 1 && after[3...].allSatisfy { hard[$0.card] != nil }, "seed \(seed)")
        }
    }

    @Test func cardsMoveOnlyWhenNoPlaceFits() {
        // H e e e e e H e: the practice of card 0 fits everywhere.
        let cards = cards(8), hard = [cards[0].id: 0.9, cards[6].id: 0.9]
        for seed in seeds {
            var picker = picker(seed)
            let after = picker.afterAnswer(.wrong, at: 0, in: queue(cards), difficulty: hard)
            #expect(after.filter { !$0.isPractice }.map(\.card) == cards.map(\.id))
        }
    }

    @Test func takingPracticeOutLeavesNoLongRun() {
        // The easy practice of card 0 stood between hard cards: e H H e(practice) H H e.
        let cards = cards(6), hard = Set([1, 2, 3, 4].map { cards[$0].id })
        var queue = queue(cards)
        var waiting = queue[0]
        waiting.isPractice = true
        queue.insert(waiting, at: 3)
        var picker = picker(1)
        let after = picker.afterAnswer(.right, at: 0, in: queue, difficulty: Dictionary(uniqueKeysWithValues: hard.map { ($0, 0.9) }))
        #expect(after.count == 6 && breaks(after, hard: hard).isEmpty)
    }

    /// Plays whole rounds with hard cards and corrections. One round in three has only wrong answers.
    @Test func wholeRoundsKeepTheHardRuleToo() {
        for seed in UInt64(1)...1000 {
            var random = Seeded(state: seed &* 7919), picker = picker(seed)
            let cards = cards(Int.random(in: 4...30, using: &random))
            let hard = Set(cards.prefix(Int.random(in: 0...cards.count, using: &random)).map(\.id))
            let difficulty = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, hard.contains($0.id) ? 0.9 : 0.2) })
            var queue = picker.queue(for: cards, inSetOrder: false, difficulty: difficulty, optionCount: 3)
            var lastTurn: [UUID: Int] = [:], practiceTurns: [UUID: Int] = [:], position = 0
            while position < queue.count {
                let turn = queue[position], played = queue[...position].map(\.card)
                if turn.isPractice {
                    #expect((3...5).contains(position - lastTurn[turn.card]! - 1), "seed \(seed)")
                    practiceTurns[turn.card, default: 0] += 1
                }
                for time in 0..<Int.random(in: 1...3, using: &random) {
                    let result = seed % 3 == 0 ? Logic.Result.wrong : [.right, .wrong, .skipped].randomElement(using: &random)!
                    let next = queue.dropFirst(position + 1).first?.card
                    queue = picker.afterAnswer(result, at: position, in: queue, difficulty: difficulty)
                    if time > 0 { #expect(queue.dropFirst(position + 1).first?.card == next) }
                }
                #expect(queue[...position].map(\.card) == played && !queue.last!.isPractice)
                lastTurn[turn.card] = position
                position += 1
            }
            #expect(practiceTurns.values.allSatisfy { $0 <= 2 })
            #expect(queue.filter { !$0.isPractice }.count == cards.count)
            #expect(Set(queue.map(\.card)) == Set(cards.map(\.id)))
            // The rule only gives way to "practice after 3 to 5 others": three practice turns that cannot move,
            // or no easier new card left to put between, only easier practice.
            for index in breaks(queue, hard: hard) {
                let isEasierNewLeft = queue[index...].contains { !$0.isPractice && !hard.contains($0.card) }
                #expect(!isEasierNewLeft || queue[index - 2...index].allSatisfy(\.isPractice), "seed \(seed)")
            }
        }
    }

    // MARK: A saved place

    @Test func aPlaceThatFitsStaysAsItIs() {
        let cards = [card(), card(.trueFalse), card(.thisOrThat), card(.flashcard)] + cards(8)
        var picker = picker(1)
        let queue = picker.afterAnswer(.wrong, at: 0, in: queue(cards), difficulty: [:])
        var edited = cards
        edited[0].prompt = "Better words"
        // The option setting changed too. That counts from the next round on.
        let repaired = picker.repaired(place(queue, at: 2, answers: [answer(cards[0].id, .wrong)]), cards: edited, optionCount: 4)
        #expect(repaired.queue.map(\.shownAnswers) == queue.map(\.shownAnswers))
        #expect(repaired.queue.map(\.card) == queue.map(\.card))
        #expect(repaired.position == 2 && repaired.answers.count == 1 && repaired.activeSeconds == 60)
    }

    @Test func deletedCardsLeaveThePlace() {
        let cards = cards(12)
        var picker = picker(1)
        let queue = picker.afterAnswer(.wrong, at: 0, in: queue(cards), difficulty: [:])
        let saved = place(queue, at: 3, answers: cards.prefix(3).map { answer($0.id) })
        // Card 0 was played and has practice waiting. Card 3 is the next one.
        let repaired = picker.repaired(saved, cards: cards.filter { $0.id != cards[0].id && $0.id != cards[3].id }, optionCount: 3)
        #expect(repaired.queue.count == 10)
        #expect(repaired.answers.map(\.card) == [cards[1].id, cards[2].id])
        #expect(repaired.queue[repaired.position].card == cards[4].id)
        let empty = picker.repaired(saved, cards: [], optionCount: 3)
        #expect(empty.queue.isEmpty && empty.answers.isEmpty && empty.position == 0)
    }

    @Test func aCorrectionStaysWithItsCard() {
        let cards = cards(5)
        var queue = queue(cards)
        queue[1].isCorrecting = true
        queue[2].usedPrevious = true
        var edited = cards
        edited[1].answer = "New"  // it gets new answers, but it is still the same card
        for gone in [nil, 0, 1, 2, 3] {
            var picker = picker(1)
            let left = edited.enumerated().filter { $0.offset != gone }.map(\.element)
            let repaired = picker.repaired(place(queue, at: 1), cards: left, optionCount: 3)
            #expect(repaired.queue.filter(\.isCorrecting).map(\.card) == (gone == 1 ? [] : [cards[1].id]))
            #expect(repaired.queue.filter(\.usedPrevious).map(\.card) == (gone == 2 ? [] : [cards[2].id]))
            #expect(repaired.queue[repaired.position].card == cards[gone == 1 ? 2 : 1].id)
        }
    }

    @Test func practiceWithNoNewCardAfterItIsDropped() {
        let cards = cards(5)
        var picker = picker(1)
        let queue = picker.afterAnswer(.wrong, at: 0, in: queue(cards), difficulty: [:])  // practice waits at 4, the last new card at 5
        let repaired = picker.repaired(place(queue, at: 4), cards: Array(cards.prefix(4)), optionCount: 3)
        #expect(repaired.position == 4 && repaired.queue.count == 4)
    }

    @Test func anEditedCardGetsNewAnswers() {
        let cards = [card(), card(), card(.thisOrThat), card()]
        var edited = cards
        edited[0].answer = "New"
        edited[1].wrong = ["X", "Y", "Z"]
        edited[2].wrong = ["New"]
        edited[3] = Card(id: cards[3].id, kind: .trueFalse, prompt: "?", answer: "true", wrong: [])
        var picker = picker(1)
        let shown = picker.repaired(place(queue(cards), at: 0), cards: edited, optionCount: 4).queue.map(\.shownAnswers)
        #expect(shown[0].sorted() == ["B", "C", "D", "New"])
        #expect(shown[1].sorted() == ["A", "X", "Y", "Z"])
        #expect(shown[2].sorted() == ["A", "New"])
        #expect(shown[3] == ["true", "false"])
    }

    @Test func brokenNumbersAndDoubleCardsAreRepaired() {
        let cards = cards(5), queue = queue(cards)
        var picker = picker(1)
        for (position, expected) in [(-4, 0), (99, 5), (5, 5), (3, 3)] {
            #expect(picker.repaired(place(queue, at: position), cards: cards, optionCount: 3).position == expected)
        }
        var broken = place(queue + queue, at: 6, answers: [answer(cards[0].id, .wrong), answer(cards[0].id)])
        broken.activeSeconds = -5
        broken.queue[1].shownAnswers = ["A", "A", "B"]
        let repaired = picker.repaired(broken, cards: cards + cards, optionCount: 3)
        #expect(repaired.queue.map(\.card) == cards.map(\.id))
        #expect(repaired.position == 5 && repaired.answers.map(\.result) == [.wrong] && repaired.activeSeconds == 0)
        #expect(Set(repaired.queue[1].shownAnswers).count == 3)
        broken.activeSeconds = 1e300
        #expect(picker.repaired(broken, cards: cards, optionCount: 3).activeSeconds == 86_400)
        for position in [Int.min, Int.max] {
            #expect((0...5).contains(picker.repaired(place(queue, at: position), cards: cards, optionCount: 3).position))
            #expect(picker.afterAnswer(.wrong, at: position, in: queue, difficulty: [:]).count == 5)
        }
    }
}
