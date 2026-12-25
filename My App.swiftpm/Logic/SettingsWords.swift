/// One line on a page of Settings: a choice, or a sound to listen to.
struct SettingsChoice<Value> {
    let value: Value
    let name: String
    var line: String?  // small, under the name
}

/// A page of Settings that does or tells one thing.
struct SettingsPage: Equatable {
    let title, text: String
    let button: String?
}

/// The words on the pages of Settings, from ui-spec 4.17. The rows that lead to them are in SettingsRow.
enum SettingsWords {
    /// The app's privacy words. Use these wherever privacy comes up.
    static let privacy = "Pictures and sound are never saved. A few numbers about how you move stay on this device."
    /// What Hear it reads.
    static let voiceSample = "What is the powerhouse of the cell?"

    static func answerModes(_ modes: AnswerModes) -> [SettingsChoice<AnswerMode>] {
        [SettingsChoice(value: .airPods, name: "AirPods", line: "Move your head"),
         SettingsChoice(value: .camera, name: "Camera", line: "Your phone watches your head"),
         SettingsChoice(value: .manual, name: "Manual", line: "Drag the head on the screen")].filter { modes.built.contains($0.value) }
    }

    static let strictness: [SettingsChoice<Strictness>] = [
        SettingsChoice(value: .relaxed, name: "Relaxed", line: "Small movements count"),
        SettingsChoice(value: .normal, name: "Normal"),
        SettingsChoice(value: .strict, name: "Strict", line: "Only big, clear movements count"),
    ]

    static let optionCounts = CardPickerSettings().options.map { SettingsChoice(value: $0, name: "\($0) answers") }

    static let voiceSpeeds: [SettingsChoice<VoiceSpeed>] = [
        SettingsChoice(value: .slow, name: "Slow"), SettingsChoice(value: .normal, name: "Normal"), SettingsChoice(value: .fast, name: "Fast"),
    ]

    /// Tap to listen. The bus and wake-up sounds join when those features are built.
    static let sounds: [SettingsChoice<Sound>] = [
        SettingsChoice(value: .answerNow, name: "Answer now", line: "Your turn to move"),
        SettingsChoice(value: .gotIt, name: "Got it", line: "Your movement was read"),
        SettingsChoice(value: .right(inARow: 1), name: "Right"),
        SettingsChoice(value: .wrong, name: "Wrong"),
        SettingsChoice(value: .pause, name: "Pause"),
        SettingsChoice(value: .playAgain, name: "Play again"),
        SettingsChoice(value: .setFinished, name: "Set finished"),
    ]

    // MARK: Voices

    /// Ours, then Apple's English ones by name. The value is what `AppSettings.voice` keeps: our name, or Apple's id.
    /// The app must pass no Apple voices until Speaker follows the choice: today it would show Samantha chosen, and Zoey speaks.
    /// One without a name is left out, because its row would be blank.
    static func voices(apple: [VoiceChoice]) -> [SettingsChoice<String>] {
        let usable = apple.filter { $0.isAppleEnglish && !$0.name.isEmpty }.sorted { ($0.name, $0.id) < ($1.name, $1.id) }
        return AppSettings.phononVoices.map { SettingsChoice(value: $0, name: $0) }
            + usable.map { SettingsChoice(value: $0.id, name: $0.name, line: accent($0.language)) }
    }

    /// The one with the check mark. Zoey when nothing was chosen, or when the chosen voice is not on this device any more.
    static func voice(chosen: String?, apple: [VoiceChoice]) -> SettingsChoice<String>? {
        let all = voices(apple: apple)
        return all.first { $0.value == chosen } ?? all.first
    }

    private static func accent(_ language: String) -> String {
        switch language {
        case "en-US": "American"
        case "en-GB": "British"
        case "en-AU": "Australian"
        case "en-IE": "Irish"
        case "en-IN": "Indian"
        case "en-ZA": "South African"
        default: "English"
        }
    }
}

extension AppSettings {
    /// 3 or 4, also from a damaged file.
    var answerCount: Int {
        let allowed = CardPickerSettings().options
        return min(allowed.upperBound, max(allowed.lowerBound, optionCount))
    }
}
