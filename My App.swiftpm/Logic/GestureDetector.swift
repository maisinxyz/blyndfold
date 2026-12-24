import Foundation

/// Every tunable number for reading movements with a finger (engineering-spec 4.5, 4.6, [P]).
struct DetectorSettings {
    var sidewaysShare = 0.6    // a drag is up or down while its sideways part is under this share of it, in points
    // How far from rest, in radians.
    var nodLimit = 0.17        // down: let go is a nod, held is head down
    var turnLimit = 0.44
    var leanLimit = 0.26
    var shakeSwing = 0.2       // on each side: from here on the finger "went to a side"
    var restRange = 0.1        // closer than this is back at rest
    // Holding still.
    var holdTime = 0.5         // seconds
    var stillSpeed = 0.3       // radians per second, on average since the hold began
    var stillWindow = 0.1      // seconds: the shortest time a speed is measured over, so a trembling finger is still
    var longestGap = 0.25      // seconds between two samples: longer is a stall, and the hold starts again
    // Down and back in one drag.
    var nodReturnTime = 1.0    // seconds from passing nodLimit to letting go
    var nodReturnShare = 0.5   // it ends less deep than this share of how deep it went
}

/// Turns samples into movements. It has no clock: time comes from the samples.
struct GestureDetector {
    var settings = DetectorSettings()
    var counting: Set<Gesture>   // the movements that mean something now. The engine sets it
    var question: UUID           // the engine sets it

    /// What is remembered about the finger that is down now.
    private struct Drag {
        let question: UUID              // the one it was meant for
        var start: TimeInterval
        var last: HeadSample
        var wentLeft = false, wentRight = false
        var downSince: TimeInterval?    // when it first passed the nod limit
        var deepest = 0.0
        var hold: Hold?
        var mustReturnToRest = false    // a hold has answered
    }
    private struct Hold {
        var gesture: Gesture
        var since: TimeInterval
        var angle: Double
    }
    private var drag: Drag?

    init(settings: DetectorSettings = DetectorSettings(), counting: Set<Gesture>, question: UUID) {
        self.settings = settings
        self.counting = counting
        self.question = question
    }

    /// Call this every frame while the finger is down, also when it is still: a hold is found by time passing.
    /// The sample holds one direction only, up or down or sideways. When the finger lets go, call it with `touching` false.
    /// Samples without a finger never answer by themselves.
    mutating func add(_ sample: HeadSample, touching: Bool) -> GestureEvent? {
        guard touching || drag != nil else { return nil }  // no finger, or it was let go already
        var now = drag ?? Drag(question: question, start: sample.time, last: sample)
        drag = touching ? now : nil
        // The question changed during the drag: this finger counts for nothing until it lifts.
        guard now.question == question else { return nil }

        if now.mustReturnToRest {
            guard touching, max(abs(sample.pitch), abs(sample.yaw), abs(sample.roll)) <= settings.restRange else { return nil }
            now = Drag(question: question, start: sample.time, last: sample)
        }
        guard touching else { return event(letGoGesture(now, at: sample.time), now, at: sample.time) }

        if sample.yaw <= -settings.shakeSwing { now.wentLeft = true }
        if sample.yaw >= settings.shakeSwing { now.wentRight = true }
        if sample.pitch >= settings.nodLimit, now.downSince == nil { now.downSince = sample.time }
        now.deepest = max(now.deepest, sample.pitch)
        now.hold = hold(now, sample)
        now.last = sample

        var answer: GestureEvent?
        // Shake comes before holds: after left and right, stopping on one side is not a turn.
        if let hold = now.hold, sample.time - hold.since >= settings.holdTime, !isShake(now) {
            answer = event(hold.gesture, now, at: sample.time)
            now.mustReturnToRest = answer != nil
        }
        drag = now
        return answer
    }

    /// iOS took the touch away: nothing is answered.
    mutating func forgetDrag() { drag = nil }

    /// What the drag means when the finger lets go.
    private func letGoGesture(_ drag: Drag, at time: TimeInterval) -> Gesture? {
        if isShake(drag) { return .shake }
        // True or false: to one side is an unfinished shake, wherever it ends or however long it is held (3.2).
        if counting.contains(.shake), drag.wentLeft || drag.wentRight { return nil }
        if drag.last.pitch >= settings.nodLimit { return .nod }
        if let side = sideways(drag.last) { return side }
        return isDownAndBack(drag, at: time) ? .nod : nil
    }

    /// Quickly down and back, without going to a side. Slowly is the user changing their mind.
    private func isDownAndBack(_ drag: Drag, at time: TimeInterval) -> Bool {
        guard let downSince = drag.downSince else { return false }
        return time - downSince <= settings.nodReturnTime
            && drag.last.pitch < settings.nodReturnShare * drag.deepest
            && !drag.wentLeft && !drag.wentRight
    }

    /// The hold after this sample: the old one goes on if the finger is still in that place, else a new one starts.
    private func hold(_ drag: Drag, _ sample: HeadSample) -> Hold? {
        guard let gesture = sample.pitch >= settings.nodLimit ? .headDown : sideways(sample) else { return nil }
        let angle = sample.pitch + sample.yaw + sample.roll  // only one of them is not zero
        if let old = drag.hold, old.gesture == gesture, sample.time - drag.last.time <= settings.longestGap,
           abs(angle - old.angle) <= settings.stillSpeed * max(sample.time - old.since, settings.stillWindow) {
            return old
        }
        return Hold(gesture: gesture, since: sample.time, angle: angle)
    }

    private func isShake(_ drag: Drag) -> Bool {
        counting.contains(.shake) && drag.wentLeft && drag.wentRight
    }

    private func sideways(_ sample: HeadSample) -> Gesture? {
        if sample.yaw >= settings.turnLimit { return .turnRight }
        if sample.yaw <= -settings.turnLimit { return .turnLeft }
        if sample.roll >= settings.leanLimit { return .leanRight }
        if sample.roll <= -settings.leanLimit { return .leanLeft }
        return nil
    }

    /// Nothing if this movement does not count now.
    private func event(_ gesture: Gesture?, _ drag: Drag, at time: TimeInterval) -> GestureEvent? {
        guard let gesture, counting.contains(gesture) else { return nil }
        // A finger is always on purpose, so there is no confidence check (4.6).
        return GestureEvent(gesture: gesture, confidence: 1, start: drag.start, end: time, fromTouch: true, question: drag.question)
    }
}
