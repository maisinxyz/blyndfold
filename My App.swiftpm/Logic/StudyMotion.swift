import Foundation

/// How the cards and covers on Study move under the finger (ui-spec 4.1). Sizes are points, angles degrees.
struct StudyMotionSettings {
    // The card stack.
    var pointsPerDegree = 9.0  // the tilt is the distance divided by this
    var mostTilt = 30.0
    var throwAfter = 70.0      // let go past this and the card flies off
    var flyShare = 1.2         // how far it flies, as a share of the width of the screen: 470 on 390
    var lowerEach = 15.0       // a card behind sits this much lower than the one before it
    var smallerEach = 0.055
    // The covers.
    var changeAfter = 50.0     // let go past this and the set changes. In the cover look too [P]
    var gap = 16.0             // between two covers
    var besideSize = 0.94
    var besideBrightness = 0.5
}

/// Where a finger went, or the way a card flies.
enum StudySide: Double {
    case left = -1, right = 1

    init(of drag: Double) { self = drag < 0 ? .left : .right }
}

/// Where one card of the stack is drawn. It turns and shrinks around the middle of its bottom edge.
struct CardSpot: Equatable {
    var x = 0.0, y = 0.0, tilt = 0.0, scale = 1.0
    var opacity = 1.0
    var showsWords = true
}

enum CardMotion {
    /// A card in the stack. `depth` 0 is on top, and only that one follows the finger.
    /// The words of the next card show once the finger moves, because then it comes into view.
    static func spot(depth: Int, drag: Double, reduceMotion: Bool = false, settings s: StudyMotionSettings = StudyMotionSettings()) -> CardSpot {
        guard depth > 0 else { return CardSpot(x: drag, tilt: reduceMotion ? 0 : tilt(drag, s)) }
        return CardSpot(y: Double(depth) * s.lowerEach, scale: 1 - Double(depth) * s.smallerEach, showsWords: depth == 1 && drag != 0)
    }

    /// Where a card that was let go ends. With Reduce Motion it fades where it is.
    static func gone(from start: CardSpot, to side: StudySide, width: Double, reduceMotion: Bool,
                     settings s: StudyMotionSettings = StudyMotionSettings()) -> CardSpot {
        var spot = start
        if reduceMotion {
            spot.opacity = 0
        } else {
            spot.x = side.rawValue * width * s.flyShare
            spot.tilt = side.rawValue * s.mostTilt
        }
        return spot
    }

    /// nil: not far enough, it springs back.
    static func thrown(by drag: Double, settings s: StudyMotionSettings = StudyMotionSettings()) -> StudySide? {
        abs(drag) > s.throwAfter ? StudySide(of: drag) : nil
    }

    private static func tilt(_ drag: Double, _ s: StudyMotionSettings) -> Double {
        max(-s.mostTilt, min(s.mostTilt, drag / s.pointsPerDegree))
    }
}

/// Where a cover of the look Recent sets is drawn.
struct CoverSpot: Equatable {
    var x: Double, scale: Double, brightness: Double
}

enum CoverMotion {
    /// `step` 0 is the cover in the middle, 1 the one to the right of it.
    static func spot(step: Int, drag: Double, side: Double, settings s: StudyMotionSettings = StudyMotionSettings()) -> CoverSpot {
        CoverSpot(x: Double(step) * (side + s.gap) + drag, scale: step == 0 ? 1 : s.besideSize, brightness: step == 0 ? 1 : s.besideBrightness)
    }

    /// 1 for the next set, -1 for the one before, 0 for a swipe that was too short. A finger to the left brings the next one in.
    static func change(by drag: Double, settings s: StudyMotionSettings = StudyMotionSettings()) -> Int {
        abs(drag) > s.changeAfter ? (drag < 0 ? 1 : -1) : 0
    }
}

extension StackCard {
    /// What VoiceOver says: the side that shows, never both.
    func spoken(isFlipped: Bool) -> String {
        isFlipped ? "Answer. \(words.back)" : "\(words.type). \(numberWords). \(words.front)"
    }
}
