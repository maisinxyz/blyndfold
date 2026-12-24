/// Right answers in a row build up to a finale, then the build-up starts again (ui-spec 6).
enum RightStep {
    static let count = 5  // the sounds right-1 to right-5. The last one is the finale

    /// 1 to 5 are their own step, 6 is step 1 again, 10 is the finale again.
    static func step(inARow: Int) -> Int { (max(inARow, 1) - 1) % count + 1 }
}
