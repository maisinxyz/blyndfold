import Foundation

/// Every number of the Felt recipe (ui-spec 6, `ui-kit/sounds/sound-recipes.js`). Changing one makes the note differ from the files.
struct FeltSettings {
    var sampleRate = 44_100.0
    // Right: a quick first note, then the one that climbs with answers in a row, D6 to B6.
    var climb = [1174.66, 1318.51, 1479.98, 1760, 1975.53]  // Hz
    var firstNoteShare = 0.75     // its pitch, as a share of the second note
    var firstNote = (start: 0.0, length: 0.10, loudness: 0.40)
    var secondNote = (start: 0.055, length: 0.30, loudness: 0.55)
    // One note is three waves.
    var waves: [(pitch: Double, loudness: Double, ring: Double)] = [(1, 1, 1), (2, 0.16, 0.6), (3.93, 0.20, 0.14)]
    var highestPitch = 16_000.0   // Hz: a wave above this is left out
    var ring = 0.75               // the ring time, as a share of the note's length
    var fall = 4.2                // how fast it gets quieter
    var tail = 1.6                // a wave runs this many ring times
    var fadeIn = 0.004            // seconds
    var fadeOut = 600.0           // samples
    var gain = 0.61
    // The confetti pop: tiny high ticks.
    var tickCount = 6
    var firstTick = 0.05          // seconds
    var tickGap = 0.021
    var tickShift = 0.012         // at most this much later
    var tickPitch = 2_600.0       // Hz, and up to tickRange higher
    var tickRange = 3_200.0
    var tickLength = 420          // samples
    var tickFall = 70.0           // samples
    var tickLoudness = 0.10
    var tickDrop = 0.12           // each next tick is this much quieter
    // The whole sound.
    var shortest = 0.45           // seconds, before the silence at the end
    var silence = 0.35
    var echoes: [(delay: Double, loudness: Double)] = [(0.083, 0.05), (0.137, 0.03)]
    var drive = 1.15
    var loudest = 0.9
}

/// Makes the Right sound for answers in a row (D-171). The other sounds are files.
enum FeltSound {
    static func right(inARow: Int, settings: FeltSettings = FeltSettings()) -> [Float] {
        let step = min(max(inARow, 1), settings.climb.count) - 1
        let pitch = settings.climb[step]
        let notes = [(pitch * settings.firstNoteShare, settings.firstNote), (pitch, settings.secondNote)]
        let end = notes.map { $0.1.start + $0.1.length * settings.ring * settings.tail }.max()!
        var dry = [Double](repeating: 0, count: Int(((max(end, settings.shortest) + settings.silence) * settings.sampleRate).rounded(.up)))
        for (pitch, note) in notes {
            add(pitch, note, to: &dry, settings)
        }
        addConfetti(step: step, to: &dry, settings)

        let echoes = settings.echoes.map { (delay: Int(($0.delay * settings.sampleRate).rounded()), loudness: $0.loudness) }
        return dry.indices.map { i in
            let wet = echoes.reduce(dry[i]) { i > $1.delay ? $0 + dry[i - $1.delay] * $1.loudness : $0 }
            return Float(tanh(wet * settings.drive) * settings.loudest)
        }
    }

    private static func add(_ pitch: Double, _ note: (start: Double, length: Double, loudness: Double), to sound: inout [Double], _ settings: FeltSettings) {
        let first = Int((note.start * settings.sampleRate).rounded())
        for wave in settings.waves where pitch * wave.pitch <= settings.highestPitch {
            let ring = note.length * settings.ring * wave.ring
            let count = min(sound.count - first, Int((ring * settings.tail * settings.sampleRate).rounded(.up)))
            let turn = 2 * Double.pi * pitch * wave.pitch / settings.sampleRate  // per sample
            for i in 0..<count {
                let time = Double(i) / settings.sampleRate
                let shape = min(1, time / settings.fadeIn) * exp(-time * settings.fall / ring) * min(1, Double(count - i) / settings.fadeOut)
                sound[first + i] += sin(turn * Double(i + 1)) * shape * note.loudness * wave.loudness * settings.gain
            }
        }
    }

    private static func addConfetti(step: Int, to sound: inout [Double], _ settings: FeltSettings) {
        // The recipe's own dice, not Swift's: the ticks fall in the same places as in the file.
        var dice = 7 + step
        func roll() -> Double {
            dice = dice * 16_807 % 2_147_483_647
            return abs(Double(dice) / 2_147_483_647 * 2 - 1)
        }
        for tick in 0..<settings.tickCount {
            let first = Int(((settings.firstTick + Double(tick) * settings.tickGap + roll() * settings.tickShift) * settings.sampleRate).rounded())
            let pitch = settings.tickPitch + roll() * settings.tickRange
            let loudness = settings.tickLoudness * (1 - Double(tick) * settings.tickDrop)
            for i in 0..<settings.tickLength {
                sound[first + i] += sin(2 * Double.pi * pitch * Double(i) / settings.sampleRate) * exp(-Double(i) / settings.tickFall) * loudness
            }
        }
    }
}
