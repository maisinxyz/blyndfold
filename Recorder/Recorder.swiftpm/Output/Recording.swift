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

    private(set) var prompts: [Prompt] = []
    private(set) var events: [(time: Double, name: String)] = []
    private(set) var heads: [HeadSample] = []
    private(set) var arrivals: [Double] = []                    // when each head reading reached the app, sleep counted
    private(set) var cameras: [String: [HeadSample]] = [:]
    private(set) var timesLost = 0

    static let folder = URL.documentsDirectory

    static func all() -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "jsonl" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    init(mode: String, headphones: String, notes: String) throws {
        let day = Date.now.formatted(Date.VerbatimFormatStyle(format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)).\(minute: .twoDigits).\(second: .twoDigits)", timeZone: .current, calendar: Calendar(identifier: .gregorian)))
        url = Self.folder.appending(path: "\(day) \(mode.replacing(":", with: "")).jsonl")
        let header = Line.header(device: Self.device, headphones: headphones, date: .now, zone: .current, mode: mode, notes: notes)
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

    func add(head: HeadSample) {
        arrivals.append(nowWithSleep)
        write(at: head.time) { t in
            var head = head
            head.time = t
            heads.append(head)
            return Line.head(head)
        }
    }

    func add(camera source: String, _ face: HeadSample) {
        write(at: face.time) { t in
            var face = face
            face.time = t
            cameras[source, default: []].append(face)
            return Line.camera(source, face)
        }
    }

    func add(prompt say: String, from: Double, to: Double) {
        write(at: from) { t in
            let prompt = Prompt(say: say, time: t, spokenUntil: to - start)
            prompts.append(prompt)
            return Line.prompt(prompt)
        }
    }

    func add(event name: String, at clock: Double = Clock.now) {
        write(at: clock) { t in
            events.append((t, name))
            return Line.event(t: t, name)
        }
    }

    func lost() {
        timesLost += 1
        write(at: Clock.now, Line.lost)
    }

    func back(at clock: Double) { write(at: clock, Line.back) }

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
