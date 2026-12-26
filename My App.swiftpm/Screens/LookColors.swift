import SwiftUI

/// Every shared colour of ui-spec 3.1, by its name there.
///
///     Text("6 of 15 done").foregroundStyle(LookColors.mutedText)
enum LookColors {
    static let background = hex(0x0A0A0B)
    static let card = hex(0x131417)
    static let innerTile = hex(0x1A1B20)
    static let raised = hex(0x1C1D22)
    static let smallButton = hex(0x26282E)
    static let selected = hex(0x2B2D34)
    static let line = hex(0x2B2C30)
    static let strongLine = hex(0x33353C)
    static let coverLine = hex(0x3A3C43)
    static let rowDivider = hex(0x26272C)
    static let missedDay = hex(0x3F424B)
    static let mutedText = hex(0xA4A8B2)
    static let softText = hex(0xC9CCD2)
    static let white = hex(0xFFFFFF)
    static let silverTop = hex(0xE9EBEF)
    static let silverBottom = hex(0xC3C7CF)
    static let silver = LinearGradient(colors: [silverTop, silverBottom], startPoint: .top, endPoint: .bottom)
    static let flatSilver = hex(0xE3E5EA)
    static let darkBlue = hex(0x16235A)
    static let cardBack = hex(0x0C101E)
    static let cardBackLine = hex(0x3A4A86)
    static let breakGlow = hex(0x1B2A6B)
    // The reds differ from screen to screen on purpose (ui-spec 3.1).
    static let wrongRing = hex(0xCF5F66)
    static let wrongBars = hex(0xB5545A)
    static let wrongAnswerFill = hex(0x4A2226)
    static let wrongText = hex(0xF0A9AD)
    static let wrongTextStats = hex(0xE79A9E)
    static let skippedRing = hex(0x6D727E)
    static let needsHelpText = hex(0xF3C987)
    static let needsHelpLine = hex(0x8A6A35)

    // From ui-spec 3.7 and 3.2, and the dimmed page in the drawings of the sheets.
    static let quietButtonText = hex(0xE3E5E9)
    static let currentPiece = hex(0x7F8590)
    static let dots = hex(0x54575F)
    static let dimmed = hex(0x050507).opacity(0.62)

    private static func hex(_ value: UInt32) -> Color {
        Color(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}
