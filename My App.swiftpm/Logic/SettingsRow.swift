/// The rows of Settings in the core, in the order of ui-spec 4.16. A row whose feature is not built stays hidden (engineering-spec 3.12):
/// the screen gives the ones that show.
enum SettingsRow: CaseIterable {
    case answerWith, strictness, optionCount, redoWarmUp, replayWalkthrough
    case sounds, voice, voiceSpeed, vibration
    case about, resetStats

    private static let groups: [(name: String, rows: [SettingsRow])] = [
        ("Studying", [.answerWith, .strictness, .optionCount, .redoWarmUp, .replayWalkthrough]),
        ("Sound and feel", [.sounds, .voice, .voiceSpeed, .vibration]),
        ("Blyndfold", [.about, .resetStats]),
    ]

    /// In the order of the picture. A group without rows is left out.
    static func groups(of rows: [SettingsRow]) -> [(name: String, rows: [SettingsRow])] {
        groups.map { ($0.name, $0.rows.filter(rows.contains)) }.filter { !$0.rows.isEmpty }
    }

    /// Also the title of its page.
    var name: String {
        switch self {
        case .answerWith: "Answer with"
        case .strictness: "Gesture strictness"
        case .optionCount: "Multiple choice"
        case .redoWarmUp: "Redo the warm-up"
        case .replayWalkthrough: "Replay the walkthrough"
        case .sounds: "Sounds"
        case .voice: "Voice"
        case .voiceSpeed: "Voice speed"
        case .vibration: "Vibration"
        case .about: "About"
        case .resetStats: "Reset stats"
        }
    }

    /// Behind the name. nil for a switch or an action.
    func value(in settings: AppSettings, modes: AnswerModes, appleVoices: [VoiceChoice]) -> String? {
        switch self {
        case .answerWith:
            let shown = modes.shown(chosen: settings.answerWith)
            return SettingsWords.answerModes(modes).first { $0.value == shown }?.name
        case .strictness: return SettingsWords.strictness.first { $0.value == settings.strictness }?.name
        case .optionCount: return SettingsWords.optionCounts.first { $0.value == settings.answerCount }?.name
        case .sounds: return "Felt"  // the only style until Glass and Drop are built
        case .voice: return SettingsWords.voice(chosen: settings.voice, apple: appleVoices)?.name
        case .voiceSpeed: return SettingsWords.voiceSpeeds.first { $0.value == settings.voiceSpeed }?.name
        case .redoWarmUp, .replayWalkthrough, .vibration, .about, .resetStats: return nil
        }
    }

    /// Below the choices on its page.
    var note: String? {
        switch self {
        case .answerWith: "You can also switch while you study."
        case .voice: "Zoey, Toby and Easton come with Blyndfold. The others are already on this iPhone."
        default: nil
        }
    }

    /// For the rows whose page has one card instead of choices.
    var page: SettingsPage? {
        switch self {
        case .redoWarmUp:
            SettingsPage(title: "Six easy questions",
                         text: "Blyndfold learns how you nod, shake, turn and lean your head. It takes about a minute.", button: "Start the warm-up")
        case .replayWalkthrough:
            SettingsPage(title: "See how it all works",
                         text: "A spotlight shows you how to make a set, study it and use the starter sets. You can skip it at any time.",
                         button: "Start the walkthrough")
        case .about:
            SettingsPage(title: "Blyndfold", text: "Close your eyes. Use your head. Made by Vince Ong. " + SettingsWords.privacy, button: nil)
        case .resetStats:
            SettingsPage(title: "Start over?",
                         text: "This clears your streak, study time, past sessions and your place in each set. Your sets stay. You cannot undo it.",
                         button: "Reset stats")
        default: nil
        }
    }
}
