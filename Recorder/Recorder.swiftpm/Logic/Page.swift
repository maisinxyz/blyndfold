import Foundation

nonisolated enum MicChoice: String {
    case off = "No microphone", phone = "iPhone microphone", airPods = "AirPods microphone", airPodsHigh = "AirPods microphone, high quality"
}

/// What one page says and needs. Its script is in `App/Scripts.swift`, its result in `Results`.
nonisolated struct Page: Identifiable {
    enum Kind { case check, prompts, noPrompts, t01, t02, t03, t05, t06, t13 }

    var id: Kind
    var mode: String                 // in the header of the file, as in the spec
    var title, todo, time: String
    var choices: [String] = []
    var isRide = false               // also saves GPS and vehicle, and can be stopped early
    var needsHead = true
    var usesCamera = false
    var usesSpeech = false

    static let locked = "Locked, with sound", lockOrLeave = "Lock or leave", bus = "bus"
    private static let stay = " Do not lock the phone or leave the app."

    static let check = Page(
        id: .check, mode: "check", title: "Check first",
        todo: "Press Start, sit still and do each movement once when you hear it. For the tap, knock the phone firmly against your head once." + stay,
        time: "About 1 minute.")

    static let recordings = [
        Page(id: .prompts, mode: "prompts", title: "Record with prompts",
             todo: "Press Start and tap the phone against your head once. Then sit still and do each movement once when you hear it." + stay,
             time: "About 13 minutes at home, 17 on a bus. You can stop early.",
             choices: ["home", bus], isRide: true),
        Page(id: .noPrompts, mode: "no prompts", title: "Record without prompts",
             todo: "Behave as always: look around, talk, eat, laugh. Press Stop when the time is over." + stay,
             time: "10 minutes at home.", isRide: true),
    ]

    /// In the order of engineering-spec 6, A2.
    static let tests = [
        Page(id: .t01, mode: "T-01", title: "T-01 Screen off",
             todo: "Pick one, press Start and do what the voice says until it says Done. For the pocket ones, do not lock the phone. The lock ones need a passcode on the phone.",
             time: "10 minutes each. Lock or leave takes about 6.",
             choices: ["Pocket, top up", "Pocket, upside down", "Pocket, screen facing out", locked, lockOrLeave]),
        Page(id: .t02, mode: "T-02", title: "T-02 Microphone on",
             todo: "Answer each question out loud with one word. Move your head a little all the time, and listen whether the voice sounds worse." + stay,
             time: "About 90 seconds each.",
             choices: [MicChoice.phone, .airPods, .airPodsHigh].flatMap { ["\($0.rawValue) / in the hand", "\($0.rawValue) / in a pocket"] },
             usesSpeech: true),
        Page(id: .t03, mode: "T-03", title: "T-03 Stem presses",
             todo: "Press the stem of one AirPod as often as the voice says. Do not press at any other time." + stay,
             time: "About 3 minutes each.",
             choices: [MicChoice.off, .phone, .airPods, .airPodsHigh].map(\.rawValue), needsHead: false),
        Page(id: .t06, mode: "T-06", title: "T-06 Spatial audio",
             todo: "Sit, look straight ahead and keep your head still until the voice says Done. You hear a tone on the left and on the right." + stay,
             time: "About 90 seconds."),
        Page(id: .t13, mode: "T-13", title: "T-13 One AirPod out",
             todo: "Take out the AirPod the voice names, hold it in your open hand, and put it back when it says so." + stay,
             time: "About 3 minutes."),
        Page(id: .t05, mode: "T-05", title: "T-05 Camera",
             todo: "Stand the phone upright on a desk, an arm's length away, with your face in front of it. Nod or shake once when you hear it." + stay,
             time: "About 4 minutes.", needsHead: false, usesCamera: true),
    ]

    /// The microphone in a choice such as "iPhone microphone / in the hand".
    static func microphone(in choice: String) -> MicChoice? { MicChoice(rawValue: choice.components(separatedBy: " / ")[0]) }

    /// "2027-01-05 15.20.03 T-02 iPhone microphone, in the hand.jsonl". A "/" would mean a folder.
    func fileName(choice: String, date: Date, zone: TimeZone) -> String {
        let format = Date.VerbatimFormatStyle(format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)).\(minute: .twoDigits).\(second: .twoDigits)", timeZone: zone, calendar: Calendar(identifier: .gregorian))
        let name = [date.formatted(format), mode, choice].filter { !$0.isEmpty }.joined(separator: " ")
        return name.replacingOccurrences(of: " / ", with: ", ").replacingOccurrences(of: "/", with: "-") + ".jsonl"
    }

    /// The header has no place for the choice, so it stands before the notes.
    func notes(choice: String, notes: String) -> String { [choice, notes].filter { !$0.isEmpty }.joined(separator: "; ") }
}
