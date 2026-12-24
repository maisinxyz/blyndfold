import Foundation

/// One recording: its file, and what the test pages need from it to work out a result.
/// Every line goes to the file at once, so a crash or a full disk loses only the line that was being written.
@MainActor
final class Recording {
    let url: URL
    let start = Clock.now
    private let startWithSleep = Clock.withSleep
    private let file: FileHandle
    var onFailure: (Error) -> Void = { _ in }

    private(set) var data = RunData()

    static let folder = URL.documentsDirectory

    static func all() -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "jsonl" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    init(page: Page, choice: String, headphones: String, notes: String) throws {
        url = Self.folder.appending(path: page.fileName(choice: choice, date: .now, zone: .current))
        let header = Line.header(device: Self.device, headphones: headphones, date: .now, zone: .current, mode: page.mode, notes: page.notes(choice: choice, notes: notes))
        try Data((header + "\n").utf8).write(to: url)
        file = try FileHandle(forWritingTo: url)
        try file.seekToEnd()
    }

    /// Seconds since the start, as written in the file.
    var now: Double { Clock.now - start }
    /// The same, but it goes on while the phone sleeps. Belongs to `arrivals`.
    var nowWithSleep: Double { Clock.withSleep - startWithSleep }

    /// `line` gets the time since the start. A reading from before the start is left out.
    func write(at clock: Double, _ line: (Double) -> String) {
        guard clock >= start else { return }
        do { try file.write(contentsOf: Data((line(clock - start) + "\n").utf8)) } catch { onFailure(error) }
    }

    /// `arrival` is on the clock that goes on while the phone sleeps.
    func add(head: HeadSample, arrival: Double) {
        if arrival >= startWithSleep { data.arrivals.append(arrival - startWithSleep) }
        write(at: head.time) { t in
            var head = head
            head.time = t
            data.heads.append(head)
            return Line.head(head)
        }
    }

    func add(camera source: String, _ face: HeadSample) {
        write(at: face.time) { t in
            var face = face
            face.time = t
            data.cameras[source, default: []].append(face)
            return Line.camera(source, face)
        }
    }

    func add(prompt say: String, from: Double, to: Double) {
        write(at: from) { t in
            let prompt = Prompt(say: say, time: t, spokenUntil: to - start)
            data.prompts.append(prompt)
            return Line.prompt(prompt)
        }
    }

    func add(event name: String, at clock: Double = Clock.now) {
        write(at: clock) { t in
            data.events.append((t, name))
            return Line.event(t: t, name)
        }
    }

    func add(phoneShake size: Double, at clock: Double) {
        if clock >= start { data.phoneShakes.append((clock - start, size)) }
    }

    func lost() {
        data.timesLost += 1
        write(at: Clock.now, Line.lost)
    }

    func back(at clock: Double) { write(at: clock, Line.back) }

    /// Everything so far, with the end set to now.
    var dataSoFar: RunData {
        var data = data
        data.end = now
        data.endWithSleep = nowWithSleep
        return data
    }

    func finish(_ result: String) {
        write(at: Clock.now) { Line.result(t: $0, result) }
        try? file.close()   // nothing is waiting to be written, so nothing can be lost here
    }

    /// "iPhone 13" for Vince's phone. iOS only gives a number, so another device keeps its number.
    private static var device: String {
        var system = utsname()
        uname(&system)
        let number = withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return number == "iPhone14,5" ? "iPhone 13" : number
    }
}
