import Foundation
import Testing
@testable import Logic

/// One session (ui-spec 4.13).
struct SessionFactsTests {
    private let now = ISO8601DateFormatter().date(from: "2026-12-22T09:41:00Z")!
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func card(_ kind: CardKind, _ prompt: String, _ answer: String, _ wrong: [String] = []) -> Card {
        Card(id: UUID(), kind: kind, prompt: prompt, answer: answer, wrong: wrong)
    }
    private func set(_ name: String, _ cards: [Card]) -> StudySet {
        StudySet(id: UUID(), name: name, cover: "orbits", folder: nil, cards: cards, isStarter: true, made: .distantPast, lastStudied: nil)
    }
    private func session(_ set: UUID?, _ kind: RoundKind = .wholeSet, minutes: Double = 4, answers: [(UUID, Logic.Result, Bool)] = []) -> SessionRecord {
        let start = ISO8601DateFormatter().date(from: "2026-12-22T08:00:00Z")!
        return SessionRecord(id: UUID(), set: set, kind: kind, start: start, end: start, day: "2026-12-22", activeSeconds: minutes * 60,
                             answers: answers.map { AnswerRecord(card: $0.0, result: $0.1, seconds: 1, peeled: $0.2, mode: .manual) }, finished: true)
    }
    private func facts(_ session: SessionRecord, _ sets: [StudySet]) throws -> SessionFacts {
        try #require(SessionFacts(session: session.id, sessions: [session], sets: sets, now: now, calendar: calendar))
    }

    /// Pictures 19 and 78, with ui-spec 8.3.
    @Test func theSampleContent() throws {
        let physics = set("Physics", [
            card(.multipleChoice, "Which travels faster, light or sound?", "Light", ["Sound", "Neither", "Both"]),
            card(.trueFalse, "Sound can travel through empty space.", "false"), card(.multipleChoice, "What unit measures force?", "Newton", ["Joule", "Watt", "Volt"]),
            card(.multipleChoice, "Is weight a force?", "Yes", ["No", "Sometimes", "Only on Earth"]), card(.multipleChoice, "What pulls objects toward the Earth?", "Gravity", ["Friction", "Light", "Air"]),
            card(.multipleChoice, "Does ice float on water?", "Yes", ["No", "Sometimes", "Never"]), card(.multipleChoice, "What do we call the bending of light?", "Refraction", ["Reflection", "Gravity", "Heat"]),
            card(.multipleChoice, "Is a magnet pulled toward iron?", "Yes", ["No", "Sometimes", "Never"]),
        ])
        let results: [(Logic.Result, Bool)] = [(.right, false), (.wrong, false), (.right, false), (.right, false), (.skipped, false), (.right, false), (.right, true), (.right, false)]
        let facts = try facts(session(physics.id, answers: zip(physics.cards, results).map { ($0.id, $1.0, $1.1) }), [physics])
        #expect(facts.title == "Today, 8:00 AM" && facts.name == "Physics" && facts.cover == "orbits" && facts.words == "6 of 8 right, 4 min")
        #expect(facts.rightShare == 0.75 && facts.wrongShare == 0.125 && facts.skippedShare == 0.125)
        #expect(facts.filters.map(\.words) == ["All 8", "Wrong 1", "Skipped 1", "Looked at 1"])
        #expect(facts.filters.map { $0.study?.words } == ["Study all 8 again", "Study the wrong one", "Study the skipped one", "Study the one I looked at"])
        #expect(facts.filters[0].rows.map { "\($0.question) \($0.tag)" } == [
            "Which travels faster, light or sound? Right", "Sound can travel through empty space. True or false? Wrong", "What unit measures force? Right",
            "Is weight a force? Right", "What pulls objects toward the Earth? Skipped", "Does ice float on water? Right",
            "What do we call the bending of light? Right, looked at", "Is a magnet pulled toward iron? Right",
        ])
        #expect(facts.filters[0].rows[0].answer == "Light" && facts.filters[0].rows[1].answer == "False")
        #expect(facts.filters[3].rows.map(\.id) == [6] && facts.filters[3].study?.cards == [physics.cards[6].id])
    }

    @Test func buttonsForMoreAndForNone() throws {
        let biology = testSet("Biology", cards: 6), ids = biology.cards.map(\.id)
        let more = try facts(session(biology.id, answers: [(ids[0], .wrong, true), (ids[1], .wrong, false), (ids[2], .skipped, true), (ids[3], .skipped, false)]), [biology])
        #expect(more.filters.map { $0.study?.words } == ["Study all 4 again", "Study the 2 wrong ones", "Study the 2 skipped ones", "Study the 2 I looked at"])
        #expect(more.filters[0].rows.map(\.tag) == ["Wrong", "Wrong", "Skipped", "Skipped"])  // peeled only shows at a right one
        #expect(more.words == "0 of 4 right, 4 min")
        let one = try facts(session(biology.id, answers: [(ids[0], .right, false)]), [biology])
        #expect(one.filters.map(\.words) == ["All 1", "Wrong 0", "Skipped 0", "Looked at 0"])
        #expect(one.filters.map { $0.study?.words } == ["Study this one again", nil, nil, nil] && one.filters.map(\.rows.isEmpty) == [false, true, true, true])
        #expect(SessionFacts.nothing == "Nothing here.")
    }

    /// The order the answers were shown in is not saved, and the right one first would give it away.
    @Test func thisOrThatNeverTellsTheAnswer() throws {
        let cards = [card(.thisOrThat, "Which is usually bigger?", "A virus", ["A bacterium"]), card(.thisOrThat, "Which is usually bigger?", "A bacterium", ["A virus"]),
                     card(.thisOrThat, "Which?", "This", [])]
        let set = set("Biology", cards), rows = try facts(session(set.id, answers: cards.map { ($0.id, .wrong, false) }), [set]).filters[0].rows
        #expect(rows.map(\.question) == ["Which is usually bigger, a bacterium or a virus?", "Which is usually bigger, a bacterium or a virus?", "Which?"])
        #expect(rows.map(\.answer) == ["A virus", "A bacterium", "This"])
    }

    @Test func deletedCardsStayInTheNumbersButInNoButton() throws {
        var biology = testSet("Biology", cards: 4)
        let session = session(biology.id, answers: biology.cards.map { ($0.id, .wrong, true) })
        biology.cards.removeFirst()
        (biology.cards[0].kind, biology.cards[0].wrong) = (.multipleChoice, [])  // cannot be asked, but it can be read
        let facts = try facts(session, [biology])
        #expect(facts.filters.map(\.words) == ["All 4", "Wrong 4", "Skipped 0", "Looked at 4"] && facts.words == "0 of 4 right, 4 min")
        #expect(facts.filters[0].rows[0].question == "This card was deleted" && facts.filters[0].rows[0].answer == nil && facts.filters[0].rows[0].tag == "Wrong")
        #expect(facts.filters[0].rows[1].answer != nil)
        #expect(facts.filters[1].study == CardsButton(words: "Study the 2 wrong ones", cards: Set(biology.cards.dropFirst().map(\.id))))
    }

    @Test func aDeletedSetAndSeveralSets() throws {
        let biology = testSet("Biology"), history = testSet("History")
        let gone = try facts(session(biology.id, answers: [(biology.cards[0].id, .right, false)]), [history])
        #expect(gone.name == "Deleted set" && gone.cover == nil && gone.filters.allSatisfy { $0.study == nil })
        let both = try facts(session(nil, .picked, answers: [(biology.cards[0].id, .right, false), (history.cards[0].id, .right, false)]), [biology, history])
        #expect(both.name == "Missed cards" && both.cover == nil && both.filters[0].study?.cards.count == 2)
    }

    @Test func withoutAnswers() throws {
        let set = testSet("Biology")
        let flipped = try facts(session(set.id, .flipping, minutes: 0.9), [set]), practice = try facts(session(set.id), [set])
        #expect(flipped.words == "Flipped, 0 min" && practice.words == "Practice, 4 min")
        for facts in [flipped, practice] {
            #expect(facts.rightShare == 0 && facts.wrongShare == 0 && facts.skippedShare == 0)
            #expect(facts.filters.map(\.words) == ["All 0", "Wrong 0", "Skipped 0", "Looked at 0"] && facts.filters.allSatisfy { $0.rows.isEmpty && $0.study == nil })
        }
    }

    @Test func damagedFilesNeverCrash() throws {
        let set = testSet("Biology"), id = set.cards[0].id
        let facts = try facts(session(set.id, minutes: .infinity, answers: [(id, .right, false), (id, .wrong, false)]), [set, set])
        #expect(facts.filters[0].rows.map(\.id) == [0, 1] && facts.filters[0].study?.words == "Study this one again" && facts.words == "1 of 2 right, 1440 min")
        #expect(SessionFacts(session: UUID(), sessions: [], sets: [], now: now, calendar: calendar) == nil)
    }
}
