import CoreGraphics

/// Margins and gaps of ui-spec 3.4.
///
///     VStack(spacing: LookSpacing.buttons) { ... }.padding(.horizontal, LookSpacing.margin)
enum LookSpacing {
    static let margin: CGFloat = 24
    static let narrowMargin: CGFloat = 20  // question screens, New set and Settings
    static let buttons: CGFloat = 10       // between stacked buttons
    static let rows: CGFloat = 8           // between rows in a list
    static let setRows: CGFloat = 10       // the same on Sets
    static let touch: CGFloat = 44         // the least size of anything that can be tapped
}

/// Corners of ui-spec 3.4.
///
///     .lookCard(corner: LookCorner.bigCard)
enum LookCorner {
    static let standard: CGFloat = 20      // buttons, cards, covers, answers, list rows
    static let choice: CGFloat = 16        // break presets, result tiles, Set finished buttons, period switch
    static let filter: CGFloat = 14        // One session
    static let period: CGFloat = 12        // inside the switch
    static let modeOuter: CGFloat = 17
    static let modeInner: CGFloat = 14
    static let pause: CGFloat = 17
    static let calendarDay: CGFloat = 13
    static let trueFalse: CGFloat = 14     // New set, and its Save button
    static let save: CGFloat = 14
    static let typeButton: CGFloat = 11
    static let typeMenu: CGFloat = 18
    static let skip: CGFloat = 12
    static let flashcard: CGFloat = 9
    static let sheet: CGFloat = 30
    static let bigCard: CGFloat = 26       // recap card and Set finished card
    static let exitCard: CGFloat = 30
    static let folderCover: CGFloat = 8

    /// The corner of a cover of this size: 10 at 36 and 40, 12 at 48 and 56, 15 at 60, and 20 when big.
    static func cover(size: CGFloat) -> CGFloat {
        switch size {
        case ...40: 10
        case ...56: 12
        case ...60: 15
        default: standard
        }
    }
}
