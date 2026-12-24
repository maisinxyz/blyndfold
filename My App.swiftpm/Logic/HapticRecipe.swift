/// Every tunable number for the vibration (ui-spec 4.6 step 5, [P]). Strength and sharpness go from 0 to 1.
struct HapticSettings {
    // Right, steps 1 to 4: one light pop, then tiny ticks like confetti. Both build up a little with each step.
    var popStrength = 0.50
    var popGrowth = 0.07          // more for each step
    var popSharpness = 0.5
    var tickCount = 2             // and one more for each step
    var tickStrength = 0.25
    var tickGrowth = 0.05
    var tickDrop = 0.12           // each next tick is this much weaker
    var tickSharpness = 0.9
    var firstTick = 0.03          // seconds: when the ticks in the sound start
    var tickGap = 0.021           // seconds, as in the sound
    // Right, step 5, the finale. The times are measured in right-5.wav: a roll, the deep hit, a soft landing.
    var rollCount = 7
    var rollGap = 0.085           // seconds
    var rollStrength = 0.30
    var rollGrowth = 0.05         // each next tap is this much stronger
    var rollSharpness = 0.6
    var hitTime = 0.72            // seconds: when the hit first is at its loudest
    var hitStrength = 1.0
    var hitSharpness = 0.2
    var landingStrength = 0.30    // a hum from the hit to the last note of the tune, and a tap on that note
    var landingSharpness = 0.1
    var lastNote = 1.19           // seconds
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
        let step = RightStep.step(inARow: inARow) - 1  // 0 is the first
        if step == RightStep.count - 1 { return finale(settings) }
        let pop = HapticEvent(start: 0, strength: settings.popStrength + Double(step) * settings.popGrowth, sharpness: settings.popSharpness)
        let ticks = (0..<settings.tickCount + step).map { tick in
            HapticEvent(start: settings.firstTick + Double(tick) * settings.tickGap,
                        strength: (settings.tickStrength + Double(step) * settings.tickGrowth) * (1 - Double(tick) * settings.tickDrop),
                        sharpness: settings.tickSharpness)
        }
        return [pop] + ticks
    }

    private static func finale(_ settings: HapticSettings) -> [HapticEvent] {
        let roll = (0..<settings.rollCount).map { tap in
            HapticEvent(start: Double(tap) * settings.rollGap, strength: settings.rollStrength + Double(tap) * settings.rollGrowth,
                        sharpness: settings.rollSharpness)
        }
        return roll + [
            HapticEvent(start: settings.hitTime, strength: settings.hitStrength, sharpness: settings.hitSharpness),
            HapticEvent(start: settings.hitTime, length: settings.lastNote - settings.hitTime, strength: settings.landingStrength,
                        sharpness: settings.landingSharpness),
            HapticEvent(start: settings.lastNote, strength: settings.landingStrength, sharpness: settings.landingSharpness),
        ]
    }

    static func wrong(settings: HapticSettings = HapticSettings()) -> [HapticEvent] {
        [HapticEvent(start: 0, length: settings.buzzLength, strength: settings.buzzStrength, sharpness: settings.buzzSharpness)]
    }
}
