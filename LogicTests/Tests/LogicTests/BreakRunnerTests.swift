import Foundation
import Testing
@testable import Logic

@MainActor
private final class FakeBreakClock: BreakClock {
    private let timers = FakeClock()
    private let first = BreakClocks().now
    var wasSet = 0.0  // how far someone moved the wall clock
    var now: Date { first + (timers.now - 100) + wasSet }
    var steady: TimeInterval { timers.now }
    var running: Int { timers.running }
    func after(_ seconds: TimeInterval, _ action: @escaping () -> Void) -> any SessionTimer { timers.after(seconds, action) }
    func advance(_ seconds: TimeInterval) { timers.advance(seconds) }
}

@MainActor
private final class FakeNotice: BreakNotifying {
    var log: [String] = []
    var planned: (text: String, seconds: TimeInterval)?
    var answer: (() -> Void)?
    func askOnce(whenDone: @escaping () -> Void) {
        log.append("ask")
        answer = whenDone
    }
    func plan(_ text: String, in seconds: TimeInterval) {
        #expect(seconds > 0)
        log.append("plan")
        planned = (text, seconds)
    }
    func remove() {
        log.append("remove")
        planned = nil
    }
}

@MainActor
struct BreakRunnerTests {
    private let folder: TestFolder
    private let clock = FakeBreakClock()
    private let notice = FakeNotice()
    private let world = World()
    private let store: Store
    private final class World {
        var log: [String] = []
        var isInSession = false
        var changes = 0
    }

    init() throws {
        folder = try TestFolder()
        store = Store(folder: folder.url, starterSets: [testSet("Biology"), testSet("Chemistry")])
        store.choose(store.sets[0].id)
    }

    /// As when the app opens.
    private func open() -> BreakRunner {
        let runner = BreakRunner(store: store, clock: clock, notice: notice)
        runner.playSound = { [world] in world.log.append("sound") }
        runner.openStudy = { [world] in world.log.append("study") }
        runner.isInSession = { [world] in world.isInSession }
        runner.onChange = { [world] in world.changes += 1 }
        return runner
    }
    private func words(_ runner: BreakRunner) -> String { runner.timer.clock(at: runner.now) }

    // MARK: Ticking

    @Test func looksOnceASecondWhenTheClockChanges() {
        let runner = open()
        #expect(clock.running == 0)
        runner.start()
        world.changes = 0
        clock.advance(3.5)
        #expect(world.changes == 3 && words(runner) == "9:57" && clock.running == 1)
        // Paused in the middle of a second: after it the clock still changes on whole seconds.
        runner.pause()
        #expect(clock.running == 0 && words(runner) == "9:57")
        clock.advance(100)
        runner.keepGoing()
        clock.advance(0.49)
        #expect(words(runner) == "9:57")
        clock.advance(0.02)
        #expect(words(runner) == "9:56" && clock.running == 1)
    }

    @Test func endsWithTheSoundThenStudyThenTheFirstState() {
        let runner = open()
        runner.choose(minutes: 5)
        runner.start()
        clock.advance(299.9)
        #expect(world.log.isEmpty && words(runner) == "0:01")
        clock.advance(0.11)
        #expect(world.log == ["sound"] && runner.timer.line == "Break is over" && notice.planned == nil)
        clock.advance(1.3)
        #expect(world.log == ["sound"])
        clock.advance(0.2)
        #expect(world.log == ["sound", "study"] && runner.timer.phase == .ready && words(runner) == "10:00")
        #expect(clock.running == 0 && store.appState.savedBreak == .init())
    }

    @Test func backToBiologyDoesNotWait() {
        let runner = open()
        runner.start()
        clock.advance(600.1)
        runner.goBack()
        clock.advance(10)
        #expect(world.log == ["sound", "study"] && runner.timer.phase == .ready)
    }

    @Test func buttonsSaveAtOnce() {
        let runner = open()
        runner.longer()
        runner.start()
        #expect(store.appState.savedBreak == runner.timer.saved && store.appState.breakTotal == 750)
        runner.add()
        #expect(store.appState.breakTotal == 900)
        runner.pause()
        #expect(store.appState.breakLeft == 900 && store.appState.breakEnds == nil)
        runner.end()
        #expect(store.appState.savedBreak == .init() && world.log.isEmpty)
        runner.shorter()
        #expect(words(runner) == "7:30")
    }

    // MARK: The notification

    @Test func plannedAgainOnlyWhenItChanges() {
        let runner = open()
        notice.log = []
        runner.start()
        #expect(notice.log == ["plan", "ask"] && notice.planned?.text == "Break is over. Back to Biology.")
        clock.advance(10)
        notice.answer?()  // the user took 10 seconds
        #expect(notice.log == ["plan", "ask", "plan"] && abs((notice.planned?.seconds ?? 0) - 590) < 0.001)
        clock.advance(60)
        #expect(notice.log.count == 3)
        runner.add()
        #expect(notice.log.count == 4 && abs((notice.planned?.seconds ?? 0) - 680) < 0.001)
        runner.pause()
        #expect(notice.log.last == "remove" && notice.planned == nil)
        runner.keepGoing()
        #expect(abs((notice.planned?.seconds ?? 0) - 680) < 0.001)
        runner.end()
        #expect(notice.planned == nil)
    }

    @Test func aLateAnswerPlansNothingForABreakThatIsGone() {
        let runner = open()
        runner.start()
        runner.end()
        notice.answer?()
        #expect(notice.planned == nil && runner.timer.phase == .ready)
    }

    @Test func namesTheSetThatIsChosenMeanwhile() {
        let runner = open()
        runner.start()
        store.choose(store.sets[1].id)
        clock.advance(1.1)
        #expect(notice.planned?.text == "Break is over. Back to Chemistry.")
        #expect(runner.timer.phase != .ready)
    }

    // MARK: Leaving the app

    @Test func leavesTheNotificationAloneWhileAway() {
        let runner = open()
        runner.start()
        clock.advance(598)
        runner.appLeft()
        #expect(clock.running == 0)
        clock.advance(2)  // the app is still alive for a moment
        #expect(notice.planned != nil && world.log.isEmpty)
        clock.advance(60)
        runner.appCameBack()
        #expect(world.log == ["study"] && runner.timer.phase == .ready && notice.planned == nil)
    }

    @Test func theAnswerOfIOSWhileAwayChangesNothing() {
        let runner = open()
        runner.start()
        runner.appLeft()
        clock.advance(605)
        notice.answer?()
        #expect(world.log.isEmpty && notice.planned != nil)
        runner.appCameBack()
        #expect(world.log == ["study"])
    }

    @Test func comesBackInTheMiddle() {
        let runner = open()
        runner.start()
        runner.appLeft()
        clock.advance(120.5)
        runner.appCameBack()
        #expect(words(runner) == "8:00" && clock.running == 1 && world.log.isEmpty)
    }

    @Test func theAppWasClosed() {
        open().start()
        clock.advance(60)
        let again = open()
        #expect(words(again) == "9:00" && notice.planned != nil && clock.running >= 1)
        again.pause()
        clock.advance(5000)
        #expect(open().timer.line == "Paused")
        again.keepGoing()
        clock.advance(300)
        again.appLeft()
        clock.advance(300)
        // It ended while closed: the first state, without a sound, and the old notification is gone.
        let last = open()
        #expect(last.timer.phase == .ready && notice.planned == nil && world.log.isEmpty)
    }

    @Test func someoneSetsTheClock() {
        let runner = open()
        runner.start()
        clock.advance(60)
        clock.wasSet = 3600
        clock.advance(1.1)
        #expect(words(runner) == "8:59" && world.log.isEmpty)
        #expect(store.appState.breakEnds == runner.timer.saved.ends)
        #expect(abs((notice.planned?.seconds ?? 0) - 539) < 0.01)
        clock.wasSet = -3600
        clock.advance(540)
        #expect(world.log == ["sound"])
    }

    // MARK: During a session

    @Test func onlyTheTimerSaysItDuringASession() {
        let runner = open()
        runner.start()
        world.isInSession = true
        clock.advance(700)
        world.isInSession = false
        clock.advance(700)
        runner.appLeft()
        runner.appCameBack()
        #expect(world.log.isEmpty && runner.isWaiting && runner.timer.line == "Break is over")
        runner.goBack()
        #expect(world.log == ["study"] && !runner.isWaiting && runner.timer.phase == .ready)
    }

    @Test func aSessionThatBeginsOrEndsWhileItSaysOver() {
        let runner = open()
        runner.start()
        clock.advance(600.1)
        world.isInSession = true
        clock.advance(5)
        #expect(world.log == ["sound"] && runner.isWaiting)
        runner.end()
        runner.start()
        clock.advance(600.1)
        world.isInSession = false
        clock.advance(5)
        #expect(world.log == ["sound"] && runner.isWaiting)
    }

    @Test func endedWhileAwayWithAPausedSession() {
        let runner = open()
        runner.start()
        world.isInSession = true
        runner.appLeft()
        clock.advance(700)
        runner.appCameBack()
        #expect(world.log.isEmpty && runner.isWaiting)
    }
}

struct BreakScreenWordsTests {
    private let clocks = BreakClocks()

    @Test func theClockForVoiceOver() {
        var timer = BreakTimer(), clocks = clocks
        #expect(timer.spokenClock(at: clocks.now) == "10 minutes")
        timer.longer()
        #expect(timer.spokenClock(at: clocks.now) == "12 minutes 30 seconds")
        timer.choose(minutes: 10)
        timer.start(clocks)
        clocks.pass(187)
        #expect(timer.spokenClock(at: clocks.now) == "6 minutes 53 seconds left")
        clocks.pass(352)
        #expect(timer.spokenClock(at: clocks.now) == "1 minute 1 second left")
        clocks.pass(1)
        timer.pause(clocks)
        #expect(timer.spokenClock(at: clocks.now) == "1 minute left, paused")
        timer.keepGoing(clocks)
        clocks.pass(59)
        #expect(timer.spokenClock(at: clocks.now) == "1 second left")
        clocks.pass(1)
        timer.tick(clocks)
        #expect(timer.spokenClock(at: clocks.now) == "Break is over")
    }

    @Test func theChosenLengthAndTheEnds() {
        var timer = BreakTimer()
        #expect(timer.isChosen(minutes: 10) && !timer.isChosen(minutes: 15) && !timer.isAtAnEnd)
        timer.longer()
        #expect(!timer.settings.quick.contains { timer.isChosen(minutes: $0) })
        for (minutes, isEnd) in [(5.0, true), (7.5, false), (27.5, false), (30, true)] {
            timer.choose(minutes: minutes)
            #expect(timer.isAtAnEnd == isEnd)
        }
    }

    @Test func nothingToWaitForWhileNothingMoves() {
        var timer = BreakTimer()
        #expect(timer.nextLook(now: clocks.now, steady: clocks.steady) == nil)
        timer.start(clocks)
        #expect(timer.nextLook(now: clocks.now, steady: clocks.steady) == 1)
        timer.pause(clocks)
        #expect(timer.nextLook(now: clocks.now, steady: clocks.steady) == nil)
    }
}

@MainActor
struct LiveBreakClockTests {
    @Test func bothClocksGoOnTogether() async throws {
        let clock = LiveBreakClock()
        let first = (now: clock.now, steady: clock.steady)
        try await Task.sleep(for: .milliseconds(30))
        let steady = clock.steady - first.steady
        #expect(steady >= 0.03 && abs(clock.now.timeIntervalSince(first.now) - steady) < 0.5)
    }
}
