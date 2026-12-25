extension Int {
    /// "1 card", "2 cards", "0 cards".
    func counted(_ unit: String) -> String { "\(self) \(unit)\(self == 1 ? "" : "s")" }
}
