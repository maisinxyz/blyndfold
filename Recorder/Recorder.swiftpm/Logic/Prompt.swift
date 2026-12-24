/// One prompt that was spoken. Seconds since the start.
nonisolated struct Prompt: Equatable {
    var say: String
    var time, spokenUntil: Double
}

/// What will be said, in which order, and how long to be quiet before each one.
nonisolated struct PromptPlan {
    static let movements = ["nod", "shake", "lean left", "lean right", "turn left and hold", "turn right and hold", "head down and hold"]
    static let busMovements = movements + ["nod twice", "shake twice"]

    var says: [String]
    var pauses: [Double]

    static let tap = "tap the phone against your head"
    static let lock = "lock the phone", leave = "go to the home screen", reopen = "open the recorder again"
    static let outs = ["take the left one out", "take the right one out"], backs = ["put the left one back", "put the right one back"]   // left first
    static let pressOnce = "press once", pressTwice = "press twice", pressThree = "press three times"

    /// Every text the same number of times, mixed.
    static func mixed<R: RandomNumberGenerator>(_ texts: [String], each: Int, pause: ClosedRange<Double>, using random: inout R) -> PromptPlan {
        inOrder(texts.flatMap { Array(repeating: $0, count: each) }.shuffled(using: &random), pause: pause, using: &random)
    }

    /// In the order given, for prompts that only make sense after each other, such as out and back.
    static func inOrder<R: RandomNumberGenerator>(_ says: [String], pause: ClosedRange<Double>, using random: inout R) -> PromptPlan {
        PromptPlan(says: says, pauses: says.map { _ in Double.random(in: pause, using: &random) })
    }

    /// The tap first, then every movement once.
    static func check<R: RandomNumberGenerator>(_ s: RecorderSettings, using random: inout R) -> PromptPlan {
        inOrder([tap] + movements, pause: s.pause, using: &random)
    }

    /// The long pause comes after a lock and after leaving, because iOS is slow to say that the phone is locked.
    static func lockOrLeave<R: RandomNumberGenerator>(_ s: RecorderSettings, using random: inout R) -> PromptPlan {
        var plan = inOrder((0..<s.lockRounds).flatMap { _ in [lock, reopen, leave, reopen] }, pause: s.swapPause, using: &random)
        for i in plan.says.indices where plan.says[i] == reopen { plan.pauses[i] = .random(in: s.lockPause, using: &random) }
        return plan
    }

    /// Left and right in turn.
    static func oneOut<R: RandomNumberGenerator>(_ s: RecorderSettings, using random: inout R) -> PromptPlan {
        inOrder((0..<s.tries).flatMap { [outs[$0 % 2], backs[$0 % 2]] }, pause: s.swapPause, using: &random)
    }
}
