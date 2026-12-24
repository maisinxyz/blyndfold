import Foundation
import Observation
import Testing
@testable import Logic

/// A set of true or false cards.
func testSet(_ name: String, cards: Int = 3) -> StudySet {
    StudySet(id: UUID(), name: name, cover: "waves", folder: nil,
             cards: (0..<cards).map { Card(id: UUID(), kind: .trueFalse, prompt: "\(name) \($0)", answer: "true", wrong: []) },
             isStarter: true, made: Date(timeIntervalSince1970: 0), lastStudied: nil)
}

@MainActor
struct StoreTests {
    private let folder: TestFolder
    private let starters = [testSet("Biology"), testSet("History")]
    private let day = Date(timeIntervalSince1970: 1_798_000_000.123)

    init() throws { folder = try TestFolder() }

    /// Like opening the app again.
    private func open() -> Store { Store(folder: folder.url, starterSets: starters) }

    private var record: SessionRecord {
        SessionRecord(id: UUID(), set: starters[0].id, kind: .wholeSet, start: day, end: day + 60, day: "2026-12-23", activeSeconds: 41.5,
                      answers: [AnswerRecord(card: starters[0].cards[0].id, result: .wrong, seconds: 2, peeled: true, corrected: false, mode: .manual)], finished: true)
    }
    private var place: Place {
        Place(set: starters[0].id, kind: .wholeSet, queue: [QueuedCard(card: starters[0].cards[0].id, isPractice: false, shownAnswers: [], termFirst: true, usedPrevious: false)],
              position: 0, answers: [], activeSeconds: 3, saved: day)
    }

    /// A store with something in every file.
    private func filled() -> Store {
        let store = open()
        store.sets[0].name = "My biology"
        store.sets[0].lastStudied = day
        store.progress = Logic.Progress(places: [place], cards: [starters[0].cards[0].id: CardProgress(difficulty: 0.75, missed: true)])
        store.sessions = [record]
        store.settings.optionCount = 4
        store.appState.bestGameScore = 12
        return store
    }

    @Test func aNewUserGetsTheStarterSets() throws {
        let store = open()
        #expect(store.sets.map(\.id) == starters.map(\.id))
        #expect(store.progress.places.isEmpty && store.sessions.isEmpty)
        #expect(store.settings.optionCount == 3 && store.appState.currentSet == nil)
        #expect(store.problems.isEmpty)
        #expect(try folder.names().isEmpty)  // nothing is written until something changes
    }

    @Test func everyFileIsSavedAtOnce() throws {
        _ = filled()
        #expect(try folder.names() == ["app-state.json", "progress.json", "sessions.json", "sets.json", "settings.json"])
        let again = open()
        #expect(again.sets.map(\.name) == ["My biology", "History"])
        #expect(again.sets[0].lastStudied == day)
        #expect(again.progress.places.first?.activeSeconds == 3)
        #expect(again.progress.cards[starters[0].cards[0].id]?.difficulty == 0.75)
        #expect(again.sessions.first?.start == day)
        #expect(again.sessions.first?.finished == true)
        #expect(again.settings.optionCount == 4)
        #expect(again.appState.bestGameScore == 12)
        #expect(again.problems.isEmpty)
    }

    @Test func allSetsDeletedStaysThatWay() {
        open().sets = []
        #expect(open().sets.isEmpty)
    }

    @Test func aBrokenFileStartsFreshAndTheOthersStay() throws {
        _ = filled()
        try folder.write("{", to: "sets.json")
        try folder.write("{", to: "sessions.json")
        let store = open()
        #expect(store.sets.map(\.name) == ["Biology", "History"])
        #expect(store.sessions.isEmpty)
        #expect(store.progress.places.count == 1 && store.settings.optionCount == 4)
        #expect(store.problems.map(\.kind) == [.startedOver, .startedOver])
        #expect(store.problems.first?.text == "Your sets could not be read, so the app starts over with them. The old file is kept.")
        #expect(open().problems.isEmpty)  // told once
    }

    @Test func aNewerFileIsKept() throws {
        try folder.write("{\"version\":99,\"content\":{\"new\":true}}", to: "settings.json")
        let store = open()
        #expect(store.problems.map(\.kind) == [.startedOver])
        store.settings.vibration = false
        #expect(try folder.text("settings-unreadable-1.json").contains("99"))
        #expect(!open().settings.vibration)
    }

    @Test func aFileThatCannotBeOpenedIsToldAndLeftAlone() throws {
        try folder.block("progress.json")
        let store = open()
        #expect(store.problems.map(\.kind) == [.notOpened])
        try folder.unblock("progress.json")
        store.progress.places = [place]
        #expect(store.progress.places.count == 1)
        #expect(try folder.names().isEmpty)
        #expect(store.problems.map(\.kind) == [.notOpened])
    }

    @Test func aFailedWriteIsToldOnceAndTriedAgain() throws {
        let store = open()
        try folder.block("settings.json.new")
        store.settings.optionCount = 4
        store.settings.vibration = false
        #expect(store.problems.map(\.kind) == [.notSaved])
        #expect(store.problems.first?.text == "Your settings could not be saved. The app tries again at the next change.")
        #expect(store.settings.optionCount == 4)  // memory stays
        #expect(open().settings.optionCount == 3)
        store.appState.warmUpDone = true
        #expect(store.problems.count == 1)  // another file that works does not hide it
        try folder.unblock("settings.json.new")
        store.settings.voiceSpeed = store.settings.voiceSpeed
        #expect(store.problems.isEmpty)
        #expect(open().settings.optionCount == 4 && !open().settings.vibration)
    }

    /// Version 1 of sessions.json had a list of finished sessions next to them.
    @Test func sessionsOfAnEarlierBuildStay() throws {
        let done = UUID(), left = UUID()
        func old(_ id: UUID) -> String {
            """
            {"id":"\(id)","kind":"wholeSet","start":819692800.123,"end":819692860.123,"day":"2026-12-23","activeSeconds":41.5,"answers":[]}
            """
        }
        try folder.write("{\"version\":1,\"content\":{\"sessions\":[\(old(left)),\(old(done))],\"finished\":[\"\(done)\"]}}", to: "sessions.json")
        let store = open()
        #expect(store.problems.isEmpty)
        #expect(store.sessions.map(\.id) == [left, done] && store.sessions.map(\.finished) == [false, true])
        #expect(store.sessions[0].start == Date(timeIntervalSinceReferenceDate: 819_692_800.123) && store.sessions[0].activeSeconds == 41.5)
        store.sessions[0].finished = true  // saved in the new form, and read again
        #expect(open().sessions.map(\.finished) == [true, true] && open().problems.isEmpty)
    }

    /// The start buttons and the numbers must show the new state at once.
    @Test func aScreenHearsAboutAReset() {
        final class Heard { var times = 0 }
        nonisolated(unsafe) let heard = Heard()
        let store = filled()
        withObservationTracking { _ = store.sessions } onChange: { heard.times += 1 }
        withObservationTracking { _ = store.progress } onChange: { heard.times += 1 }
        store.resetStats()
        #expect(heard.times == 2)
    }

    @Test func resetClearsOnlyTheStats() {
        filled().resetStats()
        let store = open()
        #expect(store.sessions.isEmpty)
        #expect(store.progress.cards.isEmpty && store.progress.places.isEmpty)
        #expect(store.sets.map(\.name) == ["My biology", "History"] && store.sets[0].lastStudied == day)
        #expect(store.settings.optionCount == 4 && store.appState.bestGameScore == 12)
    }
}
