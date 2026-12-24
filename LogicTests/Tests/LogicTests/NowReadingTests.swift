import Testing
@testable import Logic

@MainActor
struct NowReadingTests {
    private final class Text {}
    private final class Heard { var reports: [String] = [] }
    private let reading = NowReading<Text>()
    private let heard = Heard()

    /// Lets every report that is on its way arrive.
    private func settle() async { for _ in 0..<50 { await Task.yield() } }
    private func report(_ name: String) -> (Bool) -> Void {
        { [heard] in heard.reports.append("\(name) \($0 ? "stopped" : "finished")") }
    }

    @Test func aTextStartedByTheReportOfAnOldOneIsNotLost() async {
        let a = Text(), b = Text(), c = Text()
        reading.start(a) { [reading, heard] in
            heard.reports.append("A \($0 ? "stopped" : "finished")")
            reading.start(b, whenDone: self.report("B"))
        }
        reading.start(c, whenDone: report("C"))
        await settle()
        #expect(reading.isReading(b))
        reading.end(wasStopped: false)
        await settle()
        #expect(heard.reports == ["A stopped", "C stopped", "B finished"])
    }

    @Test func aReportNeverComesBeforeTheCallReturns() async {
        reading.start(Text(), whenDone: report("A"))
        reading.end(wasStopped: true)
        #expect(heard.reports == [])
        await settle()
        #expect(heard.reports == ["A stopped"])
    }

    @Test func endingTwiceReportsOnce() async {
        let a = Text()
        reading.start(a, whenDone: report("A"))
        #expect(reading.end(wasStopped: false))
        #expect(!reading.end(wasStopped: true))
        #expect(!reading.isReading(a))
        await settle()
        #expect(heard.reports == ["A finished"])
    }
}
