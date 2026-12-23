extension Gesture {
    /// What the app read, never if the answer was right (ui-spec 4.7).
    var label: String {
        switch self {
        case .nod: "Yes"
        case .shake: "No"
        case .leanLeft: "Lean left"
        case .leanRight: "Lean right"
        case .turnRight: "Next"
        case .turnLeft: "Previous"
        case .headDown: "Repeat"
        }
    }
}
