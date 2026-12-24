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

    /// Every text the same number of times, mixed.
    static func mixed<R: RandomNumberGenerator>(_ texts: [String], each: Int, pause: ClosedRange<Double>, using random: inout R) -> PromptPlan {
        inOrder(texts.flatMap { Array(repeating: $0, count: each) }.shuffled(using: &random), pause: pause, using: &random)
    }

    /// In the order given, for prompts that only make sense after each other, such as out and back.
    static func inOrder<R: RandomNumberGenerator>(_ says: [String], pause: ClosedRange<Double>, using random: inout R) -> PromptPlan {
        PromptPlan(says: says, pauses: says.map { _ in Double.random(in: pause, using: &random) })
    }
}
