/// Hands every round on to the real keeper, except a round of test flashcards: that one is saved nowhere, so no session,
/// no streak and no missed cards come from it. It looks at the round itself, so no switch can stay on by accident.
/// shortcut: goes with the button for the test flashcards.
@MainActor
final class KeeperSwitch: SessionKeeping {
    private let real: any SessionKeeping

    init(real: any SessionKeeping) { self.real = real }

    func keep(_ round: RoundSnapshot, because event: SessionEvent) {
        if round.set != TestFlashcards.set { real.keep(round, because: event) }
    }

    func nextRound(after round: RoundSnapshot, onlyMissed: Bool) -> RoundRequest? {
        guard round.set == TestFlashcards.set else { return real.nextRound(after: round, onlyMissed: onlyMissed) }
        guard onlyMissed else { return TestFlashcards.round() }
        let missed = Set(round.answers.filter { $0.result != .right }.map(\.card))
        return missed.isEmpty ? nil : TestFlashcards.round(of: TestFlashcards.all.filter { missed.contains($0.id) })
    }
}
