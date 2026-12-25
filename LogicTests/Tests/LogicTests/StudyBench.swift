import Foundation
import Testing
@testable import Logic

/// The app as it is between opening and closing, for the tests of Study: the real engine, card picker, keeper and files.
/// Only time, voice and sounds are fake. The clock starts at 100, on December 23, 2026, 04:28:20 in UTC.
@MainActor
final class StudyBench {
    let store: Store, keeper: SessionKeeper, engine: SessionEngine, clock: FakeClock

    init(_ folder: TestFolder, _ sets: [StudySet], _ clock: FakeClock) {
        self.clock = clock
        let log = OutputLog()
        store = Store(folder: folder.url, starterSets: sets)
        keeper = SessionKeeper(store: store, date: { Date(timeIntervalSince1970: 1_798_000_000 + clock.now) }, calendar: { Self.utc })
        engine = SessionEngine(voice: FakeVoice(log: log), sounds: FakeSounds(log: log), vibration: FakeVibration(), clock: clock,
                               picker: CardPicker(random: RepeatingRandom(state: 7)), keeper: keeper)
    }
    static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        return calendar
    }

    /// Thinks for 5 seconds, then taps. The next question comes 1.1 seconds later. True is always right here.
    func tap(_ rights: Bool...) {
        for isRight in rights {
            clock.advance(5)
            engine.tapAnswer(isRight ? 0 : 1)
            clock.advance(1.1)
        }
    }
    /// What the button on Study does.
    func press(_ set: StudySet) throws { engine.start(try #require(keeper.continueRound(of: set.id) ?? keeper.newRound(of: set.id))) }

    func place(_ set: StudySet, _ kind: RoundKind = .wholeSet) -> Place? {
        store.progress.places.first { $0.set == set.id && $0.kind == kind }
    }
    func streak() -> Int { StudyDays(sessions: store.sessions).streak(today: LocalDay(keeper.date(), calendar: Self.utc)) }
}
