import Foundation

/// The calendar week, month or year that today is in. A week starts on the first day of the phone's calendar.
enum StatsPeriod: CaseIterable {
    case week, month, year, allTime

    func contains(_ day: LocalDay, today: LocalDay, calendar: Calendar) -> Bool {
        switch self {
        case .week: day.adding(-day.placeInWeek(calendar)) == today.adding(-today.placeInWeek(calendar))
        case .month: day.parts.year == today.parts.year && day.parts.month == today.parts.month
        case .year: day.parts.year == today.parts.year
        case .allTime: true
        }
    }
}

/// One row of Top sets.
struct SetStats: Equatable {
    var set: UUID
    var seconds = 0.0
    var right = 0, wrong = 0, skipped = 0
    var questions: Int { right + wrong + skipped }
}

/// The numbers of the Stats screen that belong to a period (engineering-spec 3.9, ui-spec 4.12).
struct Stats {
    var sessions: [SessionRecord]  // in the order they were played
    var setOfCard: [UUID: UUID]  // the set of every card that still exists
    var calendar: Calendar       // of the phone, for the first day of the week

    /// The most studied set first.
    func topSets(in period: StatsPeriod, today: LocalDay) -> [SetStats] {
        var sets: [UUID: SetStats] = [:]
        for session in sessions(in: period, today: today) {
            let time = session.activeSeconds.asStudySeconds
            if let set = session.set { sets[set, default: SetStats(set: set)].seconds += time }
            for answer in session.answers {
                // Picked cards from several sets: each answer counts for its own set, with an equal share of the time.
                guard let set = session.set ?? setOfCard[answer.card] else { continue }
                var stats = sets[set] ?? SetStats(set: set)
                if session.set == nil { stats.seconds += time / Double(session.answers.count) }
                switch answer.result {
                case .right: stats.right += 1
                case .wrong: stats.wrong += 1
                case .skipped: stats.skipped += 1
                }
                sets[set] = stats
            }
        }
        // With the same time the id decides, so rows never swap by themselves.
        return sets.values.sorted { ($1.seconds, $0.set.uuidString) < ($0.seconds, $1.set.uuidString) }
    }

    /// Cards whose latest first try in the period was wrong or skipped, in the order they were asked. Without deleted cards.
    func missedCards(in period: StatsPeriod, today: LocalDay) -> [UUID] {
        // Sessions are saved in the order they were played. Their times can be wrong, when someone set the clock back.
        let answers = sessions(in: period, today: today).flatMap(\.answers)
        var seen = Set<UUID>()
        let latest = answers.reversed().filter { seen.insert($0.card).inserted }.reversed()
        return latest.filter { $0.result != .right && setOfCard[$0.card] != nil }.map(\.card)
    }

    private func sessions(in period: StatsPeriod, today: LocalDay) -> [SessionRecord] {
        sessions.filter { session in LocalDay(name: session.day).map { period.contains($0, today: today, calendar: calendar) } ?? false }
    }
}

/// The filters of One session (ui-spec 4.13).
enum AnswerFilter: CaseIterable {
    case all, wrong, skipped, lookedAt

    func of(_ answers: [AnswerRecord]) -> [AnswerRecord] {
        answers.filter { answer in
            switch self {
            case .all: true
            case .wrong: answer.result == .wrong
            case .skipped: answer.result == .skipped
            case .lookedAt: answer.peeled
            }
        }
    }
}
