/// The ways of answering that are there, and which one a session starts with (engineering-spec 3.1, 3.12).
struct AnswerModes {
    var built: [AnswerMode]      // in this version of the app
    var available: [AnswerMode]  // now: AirPods when headphones that report movement are connected, camera unless it is missing or refused

    /// What Settings chose, if it is there now. Else the best available: AirPods, the main way to study, and without them manual.
    /// Never the camera by itself: engineering-spec 3.1 opens in manual and leaves the camera one tap away, because it asks for permission.
    /// Manual needs nothing, so it is always there.
    func toUse(chosen: AnswerMode?) -> AnswerMode {
        let usable = built.filter(available.contains)
        if let chosen, usable.contains(chosen) { return chosen }
        return usable.contains(.airPods) ? .airPods : .manual
    }

    /// The one with the check mark in Settings: what the user chose, also while it is not there, such as AirPods in their case.
    func shown(chosen: AnswerMode?) -> AnswerMode {
        if let chosen, built.contains(chosen) { return chosen }
        return toUse(chosen: nil)
    }
}
