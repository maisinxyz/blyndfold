import Foundation
import Testing
@testable import Logic

/// The two clocks of the Break screen. Setting the wall clock moves only one of them.
struct BreakClocks {
    var now = Date(timeIntervalSince1970: 1_798_000_000.123), steady = 5000.0
    mutating func pass(_ seconds: Double) { now += seconds; steady += seconds }
}

extension BreakTimer {
    // Shorter calls for the tests.
    mutating func start(_ clocks: BreakClocks) { start(now: clocks.now, steady: clocks.steady) }
    mutating func pause(_ clocks: BreakClocks) { pause(now: clocks.now, steady: clocks.steady) }
    mutating func keepGoing(_ clocks: BreakClocks) { keepGoing(now: clocks.now, steady: clocks.steady) }
    mutating func add(_ clocks: BreakClocks) { add(now: clocks.now, steady: clocks.steady) }
    mutating func tick(_ clocks: BreakClocks) { tick(now: clocks.now, steady: clocks.steady) }
    init(_ saved: Saved, _ clocks: BreakClocks) { self.init(saved: saved, now: clocks.now, steady: clocks.steady) }
}

struct BreakTimerTests {
    private var clocks = BreakClocks()
    private var timer = BreakTimer()

    // MARK: Before the start

    @Test mutating func startsAtTenAndStaysBetweenFiveAndThirty() {
        #expect(timer.phase == .ready && timer.total == 600 && timer.clock(at: clocks.now) == "10:00" && timer.line == "minutes")
        #expect(timer.settings.quick == [5, 10, 15, 20])
        timer.longer()
        #expect(timer.clock(at: clocks.now) == "12:30")
        for _ in 0..<20 { timer.longer() }
        #expect(timer.total == 1800 && !timer.canBeLonger && timer.canBeShorter)
        for _ in 0..<20 { timer.shorter() }
        #expect(timer.total == 300 && !timer.canBeShorter && timer.canBeLonger)
        timer.choose(minutes: 15)
        #expect(timer.total == 900)
        for wrong in [Double.nan, .infinity, -4, 1e300] {
            timer.choose(minutes: wrong)
            #expect((300...1800).contains(timer.total))
        }
    }

    @Test mutating func theLengthCannotChangeOnceItRuns() {
        timer.start(clocks)
        timer.longer()
        timer.choose(minutes: 5)
        #expect(timer.total == 600)
    }

    // MARK: Running

    @Test mutating func runsAndSaysWhatIsLeft() {
        timer.start(clocks)
        #expect(timer.clock(at: clocks.now) == "10:00" && timer.share(at: clocks.now) == 1 && timer.line == "left of 10 min")
        clocks.pass(187)
        timer.tick(clocks)
        #expect(timer.clock(at: clocks.now) == "6:53")
        #expect(abs(timer.share(at: clocks.now) - 413.0 / 600) < 0.0001)
        clocks.pass(412.7)
        timer.tick(clocks)
        #expect(timer.clock(at: clocks.now) == "0:01")  // never 0:00 while time is left
        clocks.pass(0.2999)
        timer.tick(clocks)
        #expect(timer.clock(at: clocks.now) == "0:01")
    }

    @Test mutating func pauseKeepsTheTimeLeft() {
        timer.start(clocks)
        clocks.pass(90)
        timer.pause(clocks)
        #expect(timer.line == "Paused" && timer.clock(at: clocks.now) == "8:30")
        clocks.pass(50_000)
        timer.tick(clocks)
        #expect(timer.clock(at: clocks.now) == "8:30" && timer.share(at: clocks.now) == 0.85)
        timer.keepGoing(clocks)
        #expect(timer.clock(at: clocks.now) == "8:30" && timer.line == "left of 10 min")
        clocks.pass(10)
        #expect(timer.clock(at: clocks.now) == "8:20")
    }

    @Test mutating func addsTwoAndAHalfMinutesUpToThirty() {
        timer.start(clocks)
        clocks.pass(60)
        timer.add(clocks)
        #expect(timer.clock(at: clocks.now) == "11:30" && timer.line == "left of 12.5 min")
        timer.pause(clocks)
        timer.add(clocks)
        #expect(timer.clock(at: clocks.now) == "14:00" && timer.total == 900 && timer.line == "Paused")
        for _ in 0..<5 { timer.add(clocks) }
        #expect(timer.total == 1650 && timer.canAdd)
        timer.add(clocks)
        #expect(timer.total == 1800 && !timer.canAdd && timer.clock(at: clocks.now) == "29:00")
        timer.add(clocks)
        #expect(timer.total == 1800 && timer.clock(at: clocks.now) == "29:00")
    }

    @Test mutating func endBreakAndANewStart() {
        timer.start(clocks)
        clocks.pass(100)
        timer.add(clocks)
        timer.end()
        #expect(timer.phase == .ready && timer.total == 600 && timer.saved == BreakTimer.Saved())
        timer.choose(minutes: 5)
        timer.start(clocks)
        clocks.pass(100)
        timer.start(clocks)  // replaces the old one
        #expect(timer.clock(at: clocks.now) == "5:00" && timer.saved.ends == clocks.now + 300)
    }

    // MARK: The end

    @Test mutating func endsInFrontOfTheUser() {
        timer.start(clocks)
        clocks.pass(600.2)
        timer.tick(clocks)
        #expect(timer.phase == .over(since: clocks.steady))
        #expect(timer.line == "Break is over" && timer.clock(at: clocks.now) == "0:00" && timer.share(at: clocks.now) == 0)
        #expect(timer.saved == BreakTimer.Saved())  // so closing the app now does not bring it back
        clocks.pass(1.4)
        timer.tick(clocks)
        #expect(timer.phase != .finished)
        clocks.pass(0.2)
        timer.tick(clocks)
        #expect(timer.phase == .finished)
        timer.tick(clocks)
        #expect(timer.phase == .finished)  // stays until the screen has gone to Study
        timer.end()
        #expect(timer.phase == .ready)
    }

    @Test mutating func endedWhileThePhoneWasLockedIsNeverShownAsOver() {
        timer.start(clocks)
        clocks.pass(601.6)
        timer.tick(clocks)
        #expect(timer.phase == .finished && timer.saved == BreakTimer.Saved())
    }

    @Test mutating func aButtonAfterTheEndDoesNothing() {
        timer.start(clocks)
        clocks.pass(600)
        // Pressed before the next tick noticed the end.
        var paused = timer, added = timer
        paused.pause(clocks)
        added.add(clocks)
        #expect(paused.phase == .over(since: clocks.steady) && added.phase == paused.phase && added.total == 600)
        added.keepGoing(clocks)
        #expect(added.phase == paused.phase && !added.canAdd)
    }

    // MARK: Someone sets the clock

    @Test(arguments: [3600.0, -3600, 86_400 * 400]) mutating func theEndMovesWithTheClock(jump: Double) {
        timer.start(clocks)
        clocks.pass(60)
        timer.tick(clocks)
        clocks.now += jump
        clocks.pass(1)
        timer.tick(clocks)
        #expect(timer.clock(at: clocks.now) == "8:59")
        #expect(abs((timer.saved.ends ?? .distantPast).timeIntervalSince(clocks.now) - 539) < 0.001)
        clocks.pass(100)
        timer.tick(clocks)
        #expect(timer.clock(at: clocks.now) == "7:19")  // moved once, not at every tick
    }

    @Test mutating func smallDifferencesDoNotMoveTheEndUntilTheyAddUp() {
        timer.start(clocks)
        let ends = timer.saved.ends
        clocks.now += 0.6
        timer.tick(clocks)
        #expect(timer.saved.ends == ends)
        clocks.now += 0.6
        timer.tick(clocks)
        #expect(timer.saved.ends != ends && timer.clock(at: clocks.now) == "10:00")
    }

    @Test mutating func theClockWasSetJustBeforeAButton() {
        timer.start(clocks)
        clocks.pass(60)
        clocks.now += 7200
        timer.pause(clocks)
        #expect(timer.clock(at: clocks.now) == "9:00")
        clocks.now -= 7200  // while paused nothing depends on the clock
        timer.keepGoing(clocks)
        timer.tick(clocks)
        #expect(timer.clock(at: clocks.now) == "9:00")
    }

    // MARK: Closed and opened again

    @Test mutating func goesOnAfterTheAppWasClosed() {
        timer.start(clocks)
        timer.add(clocks)
        let saved = timer.saved
        clocks.now += 100
        clocks.steady = 3  // the phone was restarted
        var again = BreakTimer(saved, clocks)
        #expect(again.saved == saved && again.line == "left of 12.5 min" && again.clock(at: clocks.now) == "10:50")
        again.tick(clocks)
        #expect(again.saved == saved)
        again.pause(clocks)
        clocks.now += 90_000
        again = BreakTimer(again.saved, clocks)
        #expect(again.line == "Paused" && again.total == 750 && again.clock(at: clocks.now) == "10:50")
    }

    @Test mutating func endedWhileClosed() {
        timer.start(clocks)
        for late in [0, 0.5, 90_000] {
            let again = BreakTimer(timer.saved, BreakClocks(now: clocks.now + 600 + late))
            #expect(again.phase == .finished && again.saved == BreakTimer.Saved())
        }
        #expect(BreakTimer(BreakTimer.Saved(), clocks).phase == .ready)
    }

    @Test mutating func theClockWasSetBackWhileClosed() {
        timer.start(clocks)
        clocks.now -= 86_400
        let again = BreakTimer(timer.saved, clocks)
        #expect(again.clock(at: clocks.now) == "10:00" && again.saved.ends == clocks.now + 600)
    }

    /// Today's app has no total in its file.
    @Test func withoutATotal() {
        #expect(BreakTimer(.init(ends: clocks.now + 120), clocks).line == "left of 10 min")
        #expect(BreakTimer(.init(ends: clocks.now + 1200), clocks).line == "left of 20 min")
        #expect(BreakTimer(.init(ends: clocks.now + 1044), clocks).line == "left of 17.4 min")
        #expect(BreakTimer(.init(left: 90), clocks).total == 600)
        let long = BreakTimer(.init(left: 90_000), clocks)
        #expect(long.total == 1800 && long.clock(at: clocks.now) == "30:00")
    }

    @Test func damagedNumbersNeverCrashAndNeverGiveAnEndlessBreak() {
        let numbers: [Double?] = [nil, .nan, .infinity, -.infinity, -5, 0, 1e-9, 5, 700, 1e18, 1e300, .greatestFiniteMagnitude]
        let dates = numbers.map { $0.map(Date.init(timeIntervalSince1970:)) } + [clocks.now + 60, .distantPast, .distantFuture]
        for ends in dates {
            for left in numbers {
                for total in numbers {
                    var clocks = clocks, timer = BreakTimer(.init(ends: ends, left: left, total: total), clocks)
                    #expect((300...1800).contains(timer.total))
                    #expect((0...timer.total).contains(timer.left(at: clocks.now)) && (0...1).contains(timer.share(at: clocks.now)))
                    #expect(!timer.clock(at: clocks.now).isEmpty && !timer.line.isEmpty)
                    #expect(BreakTimer(timer.saved, clocks).saved == timer.saved)
                    timer.keepGoing(clocks)
                    timer.add(clocks)
                    clocks.pass(1802)
                    timer.tick(clocks)
                    #expect(timer.phase == .finished || timer.phase == .ready)
                }
            }
        }
    }

    // MARK: Words and the notification

    @Test func whereItGoesBackTo() {
        #expect(BreakTimer.back(to: "Biology") == "Back to Biology")
        #expect(BreakTimer.back(to: nil) == "Back to Study" && BreakTimer.back(to: " ") == "Back to Study")
    }

    @Test mutating func theNotificationFollowsTheEnd() {
        func at(_ timer: BreakTimer, _ clocks: BreakClocks) -> Date? { timer.notificationTime(at: clocks.now) }
        #expect(BreakTimer.notification(set: "Biology") == "Break is over. Back to Biology.")
        #expect(at(timer, clocks) == nil)
        timer.start(clocks)
        let start = clocks.now
        #expect(at(timer, clocks) == start + 600)
        timer.add(clocks)
        #expect(at(timer, clocks) == start + 750)
        timer.pause(clocks)
        #expect(at(timer, clocks) == nil)
        clocks.pass(30)
        timer.keepGoing(clocks)
        #expect(at(timer, clocks) == start + 780)
        clocks.pass(751)
        #expect(at(timer, clocks) == nil)  // iOS refuses a time that has passed, also when no tick came yet
        timer.tick(clocks)
        #expect(at(timer, clocks) == nil)
        timer.end()
        #expect(at(timer, clocks) == nil)
    }
}
