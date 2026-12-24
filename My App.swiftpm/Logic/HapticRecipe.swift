/// Every tunable number for the vibration (ui-spec 4.6 step 5, [P]). Strength and sharpness go from 0 to 1.
struct HapticSettings {
    // Right: one light pop, then tiny ticks like confetti. Both build up a little with answers in a row.
    var popStrength = 0.50
    var popGrowth = 0.07          // more for each answer in a row
    var popSharpness = 0.5
    var tickCount = 2             // and one more for each answer in a row
    var tickStrength = 0.25
    var tickGrowth = 0.05
    var tickDrop = 0.12           // each next tick is this much weaker, as in the sound
    var tickSharpness = 0.9
    var firstTick = 0.05          // seconds: when the ticks in the sound start
    var tickGap = 0.021           // seconds, as in the sound
    var mostInARow = FeltSettings().climb.count  // the same limit as the sound
    // Wrong: one soft buzz.
    var buzzLength = 0.22         // seconds
    var buzzStrength = 0.45
    var buzzSharpness = 0.1
}

/// One moment of vibration.
struct HapticEvent: Equatable {
    var start: Double             // seconds
    var length = 0.0              // seconds. 0 is a single tap
    var strength: Double
    var sharpness: Double
}

enum HapticRecipe {
    static func right(inARow: Int, settings: HapticSettings = HapticSettings()) -> [HapticEvent] {
        let step = min(max(inARow, 1), settings.mostInARow) - 1
        let pop = HapticEvent(start: 0, strength: settings.popStrength + Double(step) * settings.popGrowth, sharpness: settings.popSharpness)
        let ticks = (0..<settings.tickCount + step).map { tick in
            HapticEvent(start: settings.firstTick + Double(tick) * settings.tickGap,
                        strength: (settings.tickStrength + Double(step) * settings.tickGrowth) * (1 - Double(tick) * settings.tickDrop),
                        sharpness: settings.tickSharpness)
        }
        return [pop] + ticks
    }

    static func wrong(settings: HapticSettings = HapticSettings()) -> [HapticEvent] {
        [HapticEvent(start: 0, length: settings.buzzLength, strength: settings.buzzStrength, sharpness: settings.buzzSharpness)]
    }
}
