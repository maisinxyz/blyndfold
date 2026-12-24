import Foundation

/// Turns what was recorded into the numbers of engineering-spec 5. All times are seconds since the start.
nonisolated enum Score {
    /// The longest time with no reading between `from` and `to`. The quiet before the first and after the last one counts too.
    static func largestGap(_ times: [Double], from: Double, to: Double) -> Double {
        let points = [from] + times.filter { $0 > from && $0 < to } + [to]
        return zip(points.dropFirst(), points).map { $0 - $1 }.max() ?? 0
    }

    /// How many of the prompts `say` were followed by one of `names` before the next prompt. Two in a row for one prompt count once.
    static func hits(_ say: String, _ names: Set<String>, prompts: [Prompt], events: [(time: Double, name: String)]) -> Int {
        prompts.indices.count { i in
            prompts[i].say == say && events.contains { names.contains($0.name) && window(i, prompts).contains($0.time) }
        }
    }

    /// From the first moment of a prompt to the first moment of the next.
    static func window(_ i: Int, _ prompts: [Prompt]) -> Range<Double> {
        prompts[i].time..<(i + 1 < prompts.count ? prompts[i + 1].time : .infinity)
    }

    /// When the shaking was strongest inside a window, or nil if it never reached `least`.
    static func strongest(_ shakes: [(time: Double, size: Double)], in window: Range<Double>, least: Double) -> Double? {
        shakes.filter { window.contains($0.time) && $0.size >= least }.max { $0.size < $1.size }?.time
    }

    /// How far an angle went from where it was when the window began, to the side it went furthest. `turned` is the same way by the speed readings.
    static func excursion(_ samples: [HeadSample], _ angle: KeyPath<HeadSample, Double>, rate: Int) -> (angle: Double, turned: Double)? {
        guard let first = samples.first else { return nil }
        let away = unwrapped(samples.map { $0[keyPath: angle] }).map { $0 - first[keyPath: angle] }
        let peak = away.indices.max { abs(away[$0]) < abs(away[$1]) }!
        let turned = peak == 0 ? 0 : (1...peak).map { samples[$0].rate[rate] * (samples[$0].time - samples[$0 - 1].time) }.reduce(0, +)
        return (away[peak], turned)
    }

    /// How long something was on between `from` and `to`. `on` and `off` are the names of the events that switch it. It starts switched off.
    static func timeOn(_ on: String, _ off: String, events: [(time: Double, name: String)], from: Double, to: Double) -> Double {
        var total = 0.0, since: Double?
        for event in events + [(to, off)] {
            if event.name == on { since = since ?? event.time }
            if event.name == off, let start = since {
                total += max(0, min(event.time, to) - max(start, from))
                since = nil
            }
        }
        return total
    }

    /// The most any angle moves between two moments of one window.
    static func largestJump(_ samples: [HeadSample], from: Double, to: Double) -> Double? {
        let inside = samples.filter { $0.time >= from && $0.time <= to }
        guard inside.count > 1 else { return nil }
        return [inside.map(\.pitch), inside.map(\.yaw), inside.map(\.roll)].map(range).max()
    }

    /// "nod", "shake" or nil, by the travel and time rules of engineering-spec 4.5.
    /// shortcut: the 1.2 rad/s speed rule is left out, because T-05 asks what the camera sees. The real reader comes with module 14.
    static func movement(in samples: [HeadSample], settings: RecorderSettings = .init()) -> String? {
        let yaw = unwrapped(samples.map(\.yaw)), pitch = unwrapped(samples.map(\.pitch)), roll = unwrapped(samples.map(\.roll))
        // Two changes of direction, close enough in time, with a full swing before, between and after them.
        let turns = turningPoints(yaw, swing: settings.shakeSwing)
        if turns.count >= 4, (1..<turns.count - 2).contains(where: {
            samples[turns[$0 + 1]].time - samples[turns[$0]].time <= settings.shakeTime
        }) { return "shake" }

        // Down far enough, half way back soon enough, and mostly straight.
        let points = turningPoints(pitch, swing: settings.nodTravel / 2)
        for (top, bottom) in zip(points, points.dropFirst()) where pitch[bottom] - pitch[top] >= settings.nodTravel {
            let travel = pitch[bottom] - pitch[top]
            guard let half = (bottom..<samples.count).first(where: { pitch[bottom] - pitch[$0] >= travel / 2 }),
                  samples[half].time - samples[bottom].time <= settings.nodReturn else { continue }
            if [yaw, roll].allSatisfy({ range(Array($0[top...half])) < settings.sidewaysShare * travel }) { return "nod" }
        }
        return nil
    }

    /// The answers that were heard in `transcript`. Each answer is a list of words that all mean it, such as "4" and "four".
    static func heard(_ answers: [[String]], in transcript: String) -> Set<Int> {
        let words = Set(transcript.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init))
        return Set(answers.indices.filter { !words.isDisjoint(with: answers[$0]) })
    }

    private static func range(_ values: [Double]) -> Double {
        let values = unwrapped(values)
        return (values.max() ?? 0) - (values.min() ?? 0)
    }

    /// The places where a line changes direction, leaving out every wiggle smaller than `swing`. The first and last place count too.
    private static func turningPoints(_ values: [Double], swing: Double) -> [Int] {
        guard !values.isEmpty else { return [] }
        var points: [Int] = [], low = 0, high = 0, rising: Bool?
        for i in values.indices {
            if values[i] < values[low] { low = i }
            if values[i] > values[high] { high = i }
            if rising != false, values[high] - values[i] >= swing {        // it was going up, and has come down enough
                points.append(high); rising = false; low = i
            } else if rising != true, values[i] - values[low] >= swing {   // the other way round
                points.append(low); rising = true; high = i
            }
        }
        if let rising { points.append(rising ? high : low) }
        return points
    }
}
