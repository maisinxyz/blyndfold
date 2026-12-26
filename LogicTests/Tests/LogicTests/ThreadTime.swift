import Foundation
import Testing

/// How long the processor worked for this thread. For the tests with a time limit: other tests and programs run at the same time,
/// and waiting for them is not our work. Only for code that does all its work on one thread, like the notes to cards.
struct ThreadTime {
    private let time: Duration
    private let thread: pthread_t

    static func now() -> ThreadTime {
        var time = timespec()
        precondition(clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time) == 0)
        return ThreadTime(time: .seconds(time.tv_sec) + .nanoseconds(time.tv_nsec), thread: pthread_self())
    }

    /// nil when the other one was taken on another thread: then the two say nothing together.
    func since(_ start: ThreadTime) -> Duration? { pthread_equal(thread, start.thread) != 0 ? time - start.time : nil }

    /// The best of three tries, because a busy machine also slows the processor itself. Stops at the first one under the limit.
    /// A try that changed threads does not count. When none counts, the result is too long, so the test fails.
    static func best(under limit: Duration, _ work: (_ seed: UInt64) async throws -> Void) async throws -> Duration {
        var best = Duration.seconds(1000)
        for seed in 1...3 as ClosedRange<UInt64> where best >= limit {
            let start = now()
            try await work(seed)
            if let time = now().since(start) { best = min(best, time) }
        }
        return best
    }
}

@Suite struct ThreadTimeTests {
    /// Else a test with a limit could pass without measuring anything.
    @Test func countsWorkAndNotWaiting() throws {
        let start = ThreadTime.now()
        Thread.sleep(forTimeInterval: 0.3)
        let slept = ThreadTime.now()
        let whileSleeping = try #require(slept.since(start))
        #expect(whileSleeping < .milliseconds(100))
        let clock = ContinuousClock.now
        while try #require(ThreadTime.now().since(slept)) < .milliseconds(50) {}
        #expect(ContinuousClock.now - clock >= .milliseconds(45))
    }
}
