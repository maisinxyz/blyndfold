import Foundation
import Testing
@testable import Logic

/// An empty folder for one test. It goes away with the test.
final class TestFolder {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("store-tests-\(UUID().uuidString)")
    init() throws { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
    deinit { try? FileManager.default.removeItem(at: url) }

    func file(_ name: String) -> URL { url.appendingPathComponent(name) }
    func write(_ text: String, to name: String) throws { try Data(text.utf8).write(to: file(name)) }
    func text(_ name: String) throws -> String { try String(contentsOf: file(name), encoding: .utf8) }
    func names() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: url.path).sorted() }
    /// A folder with this name: nothing can be read from it or written to it, also not by root.
    func block(_ name: String) throws { try FileManager.default.createDirectory(at: file(name), withIntermediateDirectories: true) }
    func unblock(_ name: String) throws { try FileManager.default.removeItem(at: file(name)) }
}

struct JSONFileTests {
    private struct Note: Codable, Equatable { var title: String; var at: Date; var weight: Double }
    private let folder: TestFolder
    private let note = Note(title: "Größe \"1\"", at: Date(timeIntervalSince1970: 1_798_000_000.123), weight: 0.1 + 0.2)

    init() throws { folder = try TestFolder() }

    private func file(_ name: String = "note.json", steps: [JSONFile<Note>.Step] = []) -> JSONFile<Note> {
        JSONFile(url: folder.file(name), steps: steps)
    }

    // MARK: Saving and loading

    @Test func savesAndLoads() throws {
        try file().save(note)
        var again = file()
        let loaded = again.load()
        #expect(loaded.value == note)
        #expect(loaded.problem == nil)
        #expect(try folder.names() == ["note.json"])  // no temporary file stays
        #expect(try folder.text("note.json").contains("\"version\":1"))
    }

    @Test func missingIsNoProblem() {
        var file = file()
        let loaded = file.load()
        #expect(loaded.value == nil && loaded.problem == nil)
    }

    @Test func savingMakesTheFolder() throws {
        let deep = JSONFile<Note>(url: folder.url.appendingPathComponent("a/b/note.json"))
        try deep.save(note)
        var again = deep
        #expect(again.load().value == note)
    }

    @Test func aHalfWrittenLeftoverChangesNothing() throws {
        try file().save(note)
        try folder.write("{\"version\":1,\"conte", to: "note.json.new")
        var again = file()
        #expect(again.load().value == note)
        var changed = note
        changed.title = "Later"
        try again.save(changed)
        #expect(again.load().value == changed)
        #expect(try folder.names() == ["note.json"])
    }

    @Test func aFailedWriteLeavesTheOldFile() throws {
        try file().save(note)
        try folder.block("note.json.new")
        var changed = note
        changed.title = "Later"
        #expect(throws: (any Error).self) { try file().save(changed) }
        var again = file()
        #expect(again.load().value == note)
        #expect(try folder.names() == ["note.json", "note.json.new"])  // the folder is not ours, so it stays
        try folder.unblock("note.json.new")
        try again.save(changed)
        #expect(again.load().value == changed)
    }

    /// Else a full phone keeps the space of the half file, and the next file does not fit either.
    @Test func aFailedSaveTakesItsNewFileAway() throws {
        try folder.block("note.json/old")  // the new file can be written, but not swapped in
        #expect(throws: (any Error).self) { try file().save(note) }
        #expect(try folder.names() == ["note.json"])
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.file("note.json").path) == ["old"])
    }

    // MARK: Versions

    private struct BadStep: Error {}
    private static let nameToTitle: JSONFile<Note>.Step = { old in
        guard var fields = old as? [String: Any] else { throw BadStep() }
        fields["title"] = fields.removeValue(forKey: "name")
        return fields
    }
    private static let addWeight: JSONFile<Note>.Step = { old in
        guard var fields = old as? [String: Any] else { throw BadStep() }
        fields["weight"] = 1.5
        return fields
    }

    @Test(arguments: [
        "{\"version\":1,\"content\":{\"name\":\"Old\",\"at\":123.456}}",
        "{\"version\":2,\"content\":{\"title\":\"Old\",\"at\":123.456}}",
        "{\"version\":3,\"content\":{\"title\":\"Old\",\"at\":123.456,\"weight\":1.5}}",
    ])
    func anOldVersionGoesThroughTheStepsItNeeds(text: String) throws {
        try folder.write(text, to: "note.json")
        var file = file(steps: [Self.nameToTitle, Self.addWeight])
        let loaded = file.load()
        #expect(loaded.value == Note(title: "Old", at: Date(timeIntervalSinceReferenceDate: 123.456), weight: 1.5))
        #expect(loaded.problem == nil)
        try file.save(note)
        #expect(try folder.text("note.json").contains("\"version\":3"))
    }

    @Test func aStepKeepsExactNumbers() throws {
        try file().save(note)
        var file = file(steps: [{ $0 }])
        #expect(file.load().value == note)
    }

    @Test func aStepThatFailsIsUnreadable() throws {
        try folder.write("{\"version\":1,\"content\":[1]}", to: "note.json")
        var file = file(steps: [Self.nameToTitle])
        #expect(file.load().problem == .startedOver)
    }

    @Test func aStepThatMakesNoJSONIsUnreadable() throws {
        try file().save(note)
        var file = file(steps: [{ _ in Date() }])
        #expect(file.load().problem == .startedOver)
    }

    // MARK: Unreadable

    @Test(arguments: [
        "", "not json", "[]", "{}", "{\"version\":1}", "{\"version\":1,\"content\":{\"title\":\"A\"}}",
        "{\"version\":0,\"content\":{}}", "{\"version\":-3,\"content\":{}}",
        "{\"version\":2,\"content\":{\"title\":\"From a newer app\",\"at\":1,\"weight\":1}}",
    ])
    func unreadableIsKeptAndStartsFresh(text: String) throws {
        try folder.write(text, to: "note.json")
        var file = file()
        let loaded = file.load()
        #expect(loaded.value == nil && loaded.problem == .startedOver)
        #expect(try folder.text("note-unreadable-1.json") == text)
        try file.save(note)
        #expect(file.load().value == note)
        #expect(try folder.text("note-unreadable-1.json") == text)
    }

    @Test func aCopyNeverReplacesAnEarlierOne() throws {
        for text in ["first", "second", "third"] {
            try folder.write(text, to: "note.json")
            var file = file()
            _ = file.load()
        }
        #expect(try folder.text("note-unreadable-1.json") == "first")
        #expect(try folder.text("note-unreadable-2.json") == "second")
        #expect(try folder.text("note-unreadable-3.json") == "third")
    }

    @Test func withoutACopyTheFileIsNeverTouched() throws {
        // File names stop at 255 letters: this one can be saved, but the longer name of its copy cannot.
        let name = String(repeating: "n", count: 240) + ".json"
        try file(name).save(note)  // proves that saving works with this name
        try folder.write("broken", to: name)
        var file = file(name)
        let loaded = file.load()
        #expect(loaded.value == nil && loaded.problem == .notOpened)
        try file.save(note)
        #expect(try folder.text(name) == "broken")
        #expect(try folder.names() == [name])
    }

    @Test func aFileThatCannotBeOpenedIsNeverTouched() throws {
        try folder.block("note.json")
        var file = file()
        #expect(file.load().problem == .notOpened)
        // The cause goes away during this run, such as a phone that is unlocked. The old content is still never replaced.
        try folder.unblock("note.json")
        try folder.write("precious", to: "note.json")
        try file.save(note)
        #expect(try folder.text("note.json") == "precious")
        #expect(try folder.names() == ["note.json"])
    }
}
