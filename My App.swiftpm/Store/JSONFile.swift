import Foundation

/// What went wrong with a file.
enum FileProblem {
    case startedOver  // unreadable: the file is kept under another name, and the app starts fresh
    case notOpened    // it may be fine, but it could not be opened or kept. Nothing is written over it in this run
    case notSaved     // a write failed. The next change tries again
}

/// One saved value in one JSON file: {"version": 1, "content": ...} (engineering-spec 4.3).
struct JSONFile<Value: Codable> {
    /// Turns the content of one version into the next, as plain JSON: dictionaries, arrays, texts and numbers.
    typealias Step = (Any) throws -> Any

    private struct Header: Decodable { var version: Int }
    private struct Whole: Codable { var version: Int; var content: Value }
    private struct Unreadable: Error {}

    let url: URL
    private let steps: [Step]
    private var mayWrite = true

    /// The first step makes version 2 out of version 1, and so on. So a new step is all a new version needs.
    init(url: URL, steps: [Step] = []) {
        self.url = url
        self.steps = steps
    }

    private var version: Int { steps.count + 1 }

    /// The saved value. nil: start fresh, because there is no file yet or because of the problem.
    mutating func load() -> (value: Value?, problem: FileProblem?) {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return (nil, nil)
        } catch {  // a locked phone or no permission. The content can be fine
            mayWrite = false
            return (nil, .notOpened)
        }
        if let value = try? read(data) { return (value, nil) }
        do {
            try keepAside()
            return (nil, .startedOver)
        } catch {
            mayWrite = false
            return (nil, .notOpened)
        }
    }

    /// Writes next to the old file and then swaps, so a crash leaves the old file or the new one, never half of one.
    func save(_ value: Value) throws {
        guard mayWrite else { return }  // load() already told
        let data = try JSONEncoder().encode(Whole(version: version, content: value))
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let new = url.appendingPathExtension("new")
        do {
            try data.write(to: new)
            // Without this an empty battery could keep the swap and lose the content.
            let handle = try FileHandle(forWritingTo: new)
            try handle.synchronize()
            try handle.close()
            guard rename(new.path, url.path) == 0 else { throw CocoaError(.fileWriteUnknown) }
        } catch {
            unlink(new.path)  // on a full phone the half file would keep the space the other files need. It never removes a folder
            throw error
        }
    }

    private func read(_ data: Data) throws -> Value {
        let found = try JSONDecoder().decode(Header.self, from: data).version
        guard (1...version).contains(found) else { throw Unreadable() }  // also a file of a newer app
        if found == version { return try JSONDecoder().decode(Whole.self, from: data).content }

        guard let old = try JSONSerialization.jsonObject(with: data) as? [String: Any], var content = old["content"] else { throw Unreadable() }
        for step in steps[(found - 1)...] { content = try step(content) }
        let new: [String: Any] = ["version": version, "content": content]
        guard JSONSerialization.isValidJSONObject(new) else { throw Unreadable() }  // else the next line would crash
        return try JSONDecoder().decode(Whole.self, from: JSONSerialization.data(withJSONObject: new)).content
    }

    /// Renames the file to the first free name, such as sets-unreadable-1.json. Renaming also works on a full phone.
    private func keepAside() throws {
        let name = url.deletingPathExtension().lastPathComponent
        var number = 1
        var kept: URL { url.deletingLastPathComponent().appendingPathComponent("\(name)-unreadable-\(number).json") }
        while FileManager.default.fileExists(atPath: kept.path) { number += 1 }
        try FileManager.default.moveItem(at: url, to: kept)
    }
}
