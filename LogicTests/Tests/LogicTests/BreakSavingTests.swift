import Foundation
import Testing
@testable import Logic

@MainActor
struct BreakSavingTests {
    private let folder: TestFolder
    private var clocks = BreakClocks()
    private var file: URL { folder.url.appendingPathComponent("app-state.json") }

    init() throws { folder = try TestFolder() }

    private func open() -> Store { Store(folder: folder.url, starterSets: [testSet("Biology")]) }
    private func write(_ fields: String) throws {
        try Data(#"{"version":1,"content":{"warmUpDone":true,"walkthroughDone":false,"bannerShown":true,"bestGameScore":7\#(fields)}}"#.utf8).write(to: file)
    }

    @Test func aFileOfTodaysAppOpensUnchanged() throws {
        let ends = clocks.now.timeIntervalSinceReferenceDate + 1200
        for (fields, line) in [("", "minutes"), (",\"breakEnds\":\(ends)", "left of 20 min"), (",\"breakLeft\":90.5", "Paused")] {
            try write(fields)
            let store = open()
            #expect(store.problems.isEmpty && store.appState.warmUpDone && store.appState.bannerShown && store.appState.bestGameScore == 7)
            #expect(store.appState.breakTotal == nil)
            #expect(store.openBreak(now: clocks.now, steady: clocks.steady).line == line)
        }
    }

    @Test mutating func aBreakSurvivesClosing() {
        let store = open()
        store.appState.bestGameScore = 7
        var timer = store.openBreak(now: clocks.now, steady: clocks.steady)
        timer.start(clocks)
        timer.add(clocks)
        store.keep(timer)
        clocks.pass(60)
        #expect(open().openBreak(now: clocks.now, steady: clocks.steady).saved == timer.saved)
        timer.pause(clocks)
        store.keep(timer)
        let again = open()
        #expect(again.appState.breakEnds == nil && again.appState.breakTotal == 750 && again.appState.bestGameScore == 7)
        #expect(again.openBreak(now: clocks.now, steady: clocks.steady).clock(at: clocks.now) == "11:30")
    }

    @Test mutating func writesOnlyWhenSomethingChanged() throws {
        let store = open()
        var timer = store.openBreak(now: clocks.now, steady: clocks.steady)
        store.keep(timer)
        #expect(try folder.names().isEmpty)
        timer.start(clocks)
        store.keep(timer)
        try FileManager.default.removeItem(at: file)
        for _ in 0..<5 {
            clocks.pass(1)
            timer.tick(clocks)
            store.keep(timer)
        }
        #expect(try folder.names().isEmpty)
        clocks.now += 3600  // the end moves
        timer.tick(clocks)
        store.keep(timer)
        #expect(open().appState.breakEnds == timer.saved.ends)
        clocks.pass(595)
        timer.tick(clocks)
        store.keep(timer)
        #expect(open().appState.savedBreak == BreakTimer.Saved())
    }

    @Test mutating func endedWhileClosedIsClearedAtOnce() {
        let store = open()
        store.appState.savedBreak = .init(ends: clocks.now, total: 600)
        clocks.pass(5)
        #expect(store.openBreak(now: clocks.now, steady: clocks.steady).phase == .finished)
        #expect(open().openBreak(now: clocks.now, steady: clocks.steady).phase == .ready)
    }

    /// An arrow or a tile on Study, or a row on Sets.
    @Test func theSetTheUserChoseIsKept() throws {
        let sets = [testSet("Biology"), testSet("Chemistry")]
        let store = Store(folder: folder.url, starterSets: sets)
        store.choose(sets[1].id)
        let again = Store(folder: folder.url, starterSets: sets)
        #expect(BreakTimer.back(to: again.currentSetName) == "Back to Chemistry")
        var random = RepeatingRandom(state: 1)
        #expect(StudyTab(sets: sets, current: again.appState.currentSet, isWide: false, random: &random).current?.id == sets[1].id)
        // The same one again, one that is gone, or none: nothing is written.
        try FileManager.default.removeItem(at: file)
        for set in [sets[1].id, UUID(), nil] { store.choose(set) }
        #expect(try folder.names().isEmpty && store.appState.currentSet == sets[1].id)
    }

    @Test func theNameOfTheCurrentSet() {
        let store = open()
        #expect(store.currentSetName == nil)
        store.appState.currentSet = store.sets[0].id
        #expect(store.currentSetName == "Biology")
        store.sets = []
        #expect(store.currentSetName == nil)
    }
}
