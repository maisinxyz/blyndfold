import Foundation
import Observation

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
@MainActor @Observable
final class Store {
    var sets: [StudySet] { didSet { save(sets, to: setsFile, Self.setsName) } }
    var folders: [Folder] { didSet { save(folders, to: foldersFile, Self.foldersName) } }
    /// At most one for a new set, and one for each set being edited. So opening Edit does not throw away a half-typed new set.
    var drafts: [Draft] { didSet { save(drafts, to: draftFile, Self.draftsName) } }
    var progress: Progress { didSet { if !placesAreProtected { save(progress, to: progressFile, Self.progressName) } } }
    /// Oldest first.
    var sessions: [SessionRecord] { didSet { save(sessions, to: sessionsFile, Self.sessionsName) } }
    var settings: AppSettings { didSet { save(settings, to: settingsFile, Self.settingsName) } }
    var appState: AppState { didSet { save(appState, to: appStateFile, Self.appStateName) } }

    /// For the screen to tell the user. The ones about opening stay until the app closes. A failed save goes away when a save works.
    private(set) var problems: [StoreProblem] = []
    /// False when the last change to the sets is only in memory. After starting over, writing works again.
    var setsAreOnDisk: Bool { !problems.contains { $0.file == Self.setsName && $0.kind != .startedOver } }

    /// False when the app shows the starter sets because the real ones could not be opened in this run.
    var setsWereOpened: Bool { !problems.contains { $0.file == Self.setsName && $0.kind == .notOpened } }
    /// The places and missed cards on disk belong to sets the app cannot see now. Playing the starter sets would make them fit those,
    /// and lose the user's own cards. So the file stays as it is until the next start.
    private var placesAreProtected = false

    private let setsFile: JSONFile<[StudySet]>
    private let foldersFile: JSONFile<[Folder]>
    private let draftFile: JSONFile<[Draft]>
    private let progressFile: JSONFile<Progress>
    private let sessionsFile: JSONFile<[SessionRecord]>
    private let settingsFile: JSONFile<AppSettings>
    private let appStateFile: JSONFile<AppState>

    // How the problems name the files. All of them are "them", so one sentence fits all.
    private static let setsName = "Your sets"
    private static let foldersName = "Your folders"
    private static let draftsName = "Your unfinished sets"
    private static let progressName = "Your places and missed cards"
    private static let sessionsName = "Your past sessions"
    private static let settingsName = "Your settings"
    private static let appStateName = "The app's own notes"

    /// `folder` is Application Support in the app. `starterSets` are used when there is no readable sets.json.
    init(folder: URL, starterSets: [StudySet]) {
        var problems: [StoreProblem] = []
        func open<Value>(_ name: String, _ words: String, else fresh: Value, steps: [JSONFile<Value>.Step] = []) -> (JSONFile<Value>, Value) {
            var file = JSONFile<Value>(url: folder.appendingPathComponent(name), steps: steps)
            let loaded = file.load()
            if let kind = loaded.problem { problems.append(StoreProblem(file: words, kind: kind)) }
            return (file, loaded.value ?? fresh)
        }
        // The shipped file names no folder, so the starter sets get theirs here.
        let freshSets = starterSets.map { set in
            var set = set
            if set.isStarter && set.folder == nil { set.folder = Folder.premade }
            return set
        }
        (setsFile, sets) = open("sets.json", Self.setsName, else: freshSets, steps: [Self.startersIntoPremadeSets])
        (foldersFile, folders) = open("folders.json", Self.foldersName, else: [Folder.premadeSets])
        (draftFile, drafts) = open("draft.json", Self.draftsName, else: [])
        (progressFile, progress) = open("progress.json", Self.progressName, else: Progress())
        (sessionsFile, sessions) = open("sessions.json", Self.sessionsName, else: [], steps: [Self.finishedIntoSessions])
        (settingsFile, settings) = open("settings.json", Self.settingsName, else: AppSettings())
        (appStateFile, appState) = open("app-state.json", Self.appStateName, else: AppState())
        // A file with a problem of its own needs no more: it is not written anyway, or nothing old is left in it.
        if problems.contains(where: { $0.file == Self.setsName && $0.kind == .notOpened }), !problems.contains(where: { $0.file == Self.progressName }) {
            problems.append(StoreProblem(file: Self.progressName, kind: .notOpened))
            placesAreProtected = true
        }
        self.problems = problems
    }

    /// Clears sessions, streak, study time, difficulty, the missed lists and every open round (engineering-spec 3.9).
    func resetStats() {
        // The sessions last: if the app dies between the two, the old numbers still show, so the user sees it and resets again.
        // The other way round it would look done, and the old misses would come back.
        if placesAreProtected {  // the user throws them away, so nothing is left to protect
            placesAreProtected = false
            problems.removeAll { $0.file == Self.progressName }
        }
        progress = Progress()
        sessions = []
    }

    /// Version 1 of sets.json is from before there were folders.
    nonisolated private static func startersIntoPremadeSets(_ content: Any) throws -> Any {
        guard let sets = content as? [[String: Any]] else { throw CocoaError(.coderReadCorrupt) }
        return sets.map { set in
            guard set["isStarter"] as? Bool == true, set["folder"] as? String == nil else { return set }
            return set.merging(["folder": Folder.premade.uuidString]) { $1 }
        }
    }

    /// Version 1 of sessions.json kept the ids of the finished sessions in a list next to them.
    nonisolated private static func finishedIntoSessions(_ content: Any) throws -> Any {
        guard let content = content as? [String: Any], let sessions = content["sessions"] as? [[String: Any]],
              let finished = content["finished"] as? [String] else { throw CocoaError(.coderReadCorrupt) }
        return sessions.map { session in
            session.merging(["finished": finished.contains { $0 == session["id"] as? String }]) { $1 }
        }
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
