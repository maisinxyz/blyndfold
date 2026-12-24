import Foundation

/// The content of sessions.json. A SessionRecord cannot say that its round was finished, so the ids are kept next to them.
struct SessionHistory: Codable {
    var sessions: [SessionRecord] = []  // oldest first
    var finished: Set<UUID> = []        // the sessions in which a round was finished
}

/// Something the user must hear about a file, in plain words.
struct StoreProblem {
    var file: String  // "Your sets"
    var kind: FileProblem

    var text: String {
        switch kind {
        case .startedOver: "\(file) could not be read, so the app starts over with them. The old file is kept."
        case .notOpened: "\(file) could not be opened. Changes to them are not saved now. Close the app and open it again."
        case .notSaved: "\(file) could not be saved. The app tries again at the next change."
        }
    }
}

/// Everything the app remembers (engineering-spec 4.3). Change a property, and its file is saved before the next line runs.
/// One change can touch several things of a property: change a copy and put it back, then it is written once.
@MainActor
final class Store {
    var sets: [StudySet] { didSet { save(sets, to: setsFile, Self.setsName) } }
    var progress: Progress { didSet { save(progress, to: progressFile, Self.progressName) } }
    var history: SessionHistory { didSet { save(history, to: historyFile, Self.historyName) } }
    var settings: AppSettings { didSet { save(settings, to: settingsFile, Self.settingsName) } }
    var appState: AppState { didSet { save(appState, to: appStateFile, Self.appStateName) } }

    /// For the screen to tell the user. The ones about opening stay until the app closes. A failed save goes away when a save works.
    private(set) var problems: [StoreProblem] = []

    private let setsFile: JSONFile<[StudySet]>
    private let progressFile: JSONFile<Progress>
    private let historyFile: JSONFile<SessionHistory>
    private let settingsFile: JSONFile<AppSettings>
    private let appStateFile: JSONFile<AppState>

    // How the problems name the files. All of them are "them", so one sentence fits all.
    private static let setsName = "Your sets"
    private static let progressName = "Your places and missed cards"
    private static let historyName = "Your past sessions"
    private static let settingsName = "Your settings"
    private static let appStateName = "The app's own notes"

    /// `folder` is Application Support in the app. `starterSets` are used when there is no readable sets.json.
    init(folder: URL, starterSets: [StudySet]) {
        var problems: [StoreProblem] = []
        func open<Value>(_ name: String, _ words: String, else fresh: Value) -> (JSONFile<Value>, Value) {
            var file = JSONFile<Value>(url: folder.appendingPathComponent(name))
            let loaded = file.load()
            if let kind = loaded.problem { problems.append(StoreProblem(file: words, kind: kind)) }
            return (file, loaded.value ?? fresh)
        }
        (setsFile, sets) = open("sets.json", Self.setsName, else: starterSets)
        (progressFile, progress) = open("progress.json", Self.progressName, else: Progress())
        (historyFile, history) = open("sessions.json", Self.historyName, else: SessionHistory())
        (settingsFile, settings) = open("settings.json", Self.settingsName, else: AppSettings())
        (appStateFile, appState) = open("app-state.json", Self.appStateName, else: AppState())
        self.problems = problems
    }

    /// Clears sessions, streak, study time, difficulty and the missed lists (engineering-spec 3.9). Places stay with their
    /// answers. So when such a round ends, all its answers count, and the missed list says the same as Set finished.
    func resetStats() {
        history = SessionHistory()
        progress.cards = [:]
    }

    private func save<Value>(_ value: Value, to file: JSONFile<Value>, _ words: String) {
        problems.removeAll { $0.file == words && $0.kind == .notSaved }
        do {
            try file.save(value)
        } catch {
            problems.append(StoreProblem(file: words, kind: .notSaved))
        }
    }
}
