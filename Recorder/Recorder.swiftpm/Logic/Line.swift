import Foundation
import simd

/// One line of a recording: JSON Lines, as in engineering-spec 6, A1. Written by hand, because JSONEncoder cannot keep the order of the parts.
/// `camera`, `event` and `result` are added for the test pages.
nonisolated enum Line {
    static func header(device: String, headphones: String, date: Date, zone: TimeZone, mode: String, notes: String) -> String {
        let date = date.formatted(Date.ISO8601FormatStyle(timeZoneSeparator: .colon, timeZone: zone))
        return #"{ "type": "header", "version": 1, "device": \#(text(device)), "headphones": \#(text(headphones)), "date": \#(text(date)), "mode": \#(text(mode)), "notes": \#(text(notes)) }"#
    }

    static func prompt(_ prompt: Prompt) -> String {
        #"{ "type": "prompt", "t": \#(number(prompt.time)), "say": \#(text(prompt.say)), "spokenUntil": \#(number(prompt.spokenUntil)) }"#
    }

    static func head(_ s: HeadSample) -> String {
        #"{ "type": "head", "t": \#(number(s.time)), \#(angles(s)), "rate": \#(list(s.rate)), "accel": \#(list(s.accel)), "gravity": \#(list(s.gravity)) }"#
    }

    static func phone(t: Double, rate: SIMD3<Double>, accel: SIMD3<Double>, gravity: SIMD3<Double>, attitude q: simd_quatd) -> String {
        #"{ "type": "phone", "t": \#(number(t)), "rate": \#(list(rate)), "accel": \#(list(accel)), "gravity": \#(list(gravity)), "attitude": [\#(number(q.real)), \#(number(q.imag.x)), \#(number(q.imag.y)), \#(number(q.imag.z))] }"#
    }

    /// iOS gives a speed or accuracy below zero when it does not know. That is kept.
    static func gps(t: Double, speed: Double, accuracy: Double) -> String {
        #"{ "type": "gps", "t": \#(number(t)), "speed": \#(number(speed)), "accuracy": \#(number(accuracy)) }"#
    }

    static func activity(t: Double, automotive: Bool, stationary: Bool, confidence: String) -> String {
        #"{ "type": "activity", "t": \#(number(t)), "automotive": \#(automotive), "stationary": \#(stationary), "confidence": \#(text(confidence)) }"#
    }

    static func lost(t: Double) -> String { #"{ "type": "lost", "t": \#(number(t)) }"# }
    static func back(t: Double) -> String { #"{ "type": "back", "t": \#(number(t)) }"# }

    static func camera(_ source: String, _ s: HeadSample) -> String {
        #"{ "type": "camera", "t": \#(number(s.time)), "source": \#(text(source)), \#(angles(s)) }"#
    }

    static func event(t: Double, _ name: String) -> String {
        #"{ "type": "event", "t": \#(number(t)), "name": \#(text(name)) }"#
    }

    static func result(t: Double, _ words: String) -> String {
        #"{ "type": "result", "t": \#(number(t)), "text": \#(text(words)) }"#
    }

    private static func angles(_ s: HeadSample) -> String {
        #""pitch": \#(number(s.pitch)), "yaw": \#(number(s.yaw)), "roll": \#(number(s.roll))"#
    }

    private static func list(_ v: SIMD3<Double>) -> String { "[\(number(v.x)), \(number(v.y)), \(number(v.z))]" }

    /// JSON has no word for infinity or "not a number", and one of them would spoil the line.
    private static func number(_ value: Double) -> String { value.isFinite ? String(format: "%.3f", value) : "null" }

    private static func text(_ value: String) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        // A String always encodes: Swift strings are valid Unicode.
        return String(decoding: try! encoder.encode(value), as: UTF8.self)
    }
}
