struct TopRowSettings {
    var days = 7  // today is the last one
}

/// What the top row says (ui-spec 3.5).
struct TopRowFacts: Equatable {
    /// If there was study time on each of the last days, today last.
    let studied: [Bool]
    let streak: Int

    init(_ days: StudyDays, today: LocalDay, settings: TopRowSettings = TopRowSettings()) {
        // The lines are about study time, as the bars in Stats. The streak counts only days with a finished round (D-150).
        studied = (0..<settings.days).reversed().map { days.seconds(on: today.adding(-$0)) > 0 }
        streak = days.streak(today: today)
    }

    /// "6 day streak"
    var streakWords: String { "\(streak) day streak" }

    /// For VoiceOver, instead of the lines: "Last 7 days: 6 studied, 1 missed".
    var spokenDays: String {
        let count = studied.filter { $0 }.count
        return "Last \(studied.count) days: \(count) studied, \(studied.count - count) missed"
    }
}
