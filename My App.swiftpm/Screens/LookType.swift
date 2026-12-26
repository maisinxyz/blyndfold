import SwiftUI

/// Every text style of ui-spec 3.3, and the few that 3.5, 3.7, 3.10 and 4.6 add.
///
///     Text(card.question).look(.question).foregroundStyle(LookColors.white)
///     Text("Paused").look(LookFont(72, .heavy, spacing: -0.045))   // a size that only one screen has
enum LookType {
    case heroNumber, coverName, setName, screenTitle, breakClock
    case answer, answerTrueFalse, answerThisThat, flashcardQuestion, question
    case mainButton, quietButton, sheetButton, choice, skip
    case sectionTitle, barTitle, settingsBarTitle, sheetTitle
    case row, rowTitle, body, bodyLarge, label, labelLight, streak, periodSwitch, tabName

    /// [P] The spec asks for weights between the named ones (650, 680, 720, 750, 850). These are the nearest named ones: semibold 600, bold 700, heavy 800.
    var font: LookFont {
        switch self {
        case .heroNumber: LookFont(88, .heavy, spacing: -0.07)
        case .coverName: LookFont(68, .heavy, spacing: -0.045)
        case .setName: LookFont(44, .heavy, spacing: -0.045)
        case .screenTitle: LookFont(40, .heavy, spacing: -0.045)
        case .breakClock: LookFont(76, .bold, spacing: -0.06, equalDigits: true)
        case .answer: LookFont(27, .bold, spacing: -0.04)
        case .answerTrueFalse: LookFont(40, .bold, spacing: -0.04)
        case .answerThisThat: LookFont(26, .bold, spacing: -0.04)
        case .flashcardQuestion: LookFont(27, .semibold, spacing: -0.03)
        case .question: LookFont(24, .bold, spacing: -0.03, lineHeight: 1.16)
        case .mainButton: LookFont(19, .bold, spacing: -0.02)
        case .quietButton: LookFont(17, .semibold, spacing: -0.01)
        case .sheetButton: LookFont(17, .semibold, spacing: -0.02)
        case .choice: LookFont(17, .bold, spacing: -0.02)
        case .skip: LookFont(15, .semibold, spacing: -0.015)
        case .sectionTitle, .settingsBarTitle: LookFont(18, .bold, spacing: -0.02)
        case .barTitle: LookFont(17, .bold, spacing: -0.02)
        case .sheetTitle: LookFont(28, .bold, spacing: -0.045)
        case .row: LookFont(17, .regular, spacing: -0.02)
        case .rowTitle: LookFont(17, .semibold, spacing: -0.02)
        case .body: LookFont(15, .regular, lineHeight: 1.4)
        case .bodyLarge: LookFont(16, .regular, lineHeight: 1.4)
        case .label: LookFont(13, .medium)
        case .labelLight: LookFont(13, .regular)
        case .streak: LookFont(14, .regular)
        case .periodSwitch: LookFont(14, .semibold)
        case .tabName: LookFont(11, .medium)
        }
    }
}

/// The numbers of one text style. Spacing and line height are shares of the text size.
struct LookFont {
    static let naturalLineHeight: CGFloat = 1.193  // of San Francisco
    static let bigFrom: CGFloat = 24               // [P] from this size on, text grows less with the larger text setting

    var size: CGFloat
    var weight: Font.Weight
    var spacing: CGFloat
    var lineHeight: CGFloat
    var equalDigits: Bool

    init(_ size: CGFloat, _ weight: Font.Weight, spacing: CGFloat = 0, lineHeight: CGFloat = LookFont.naturalLineHeight, equalDigits: Bool = false) {
        self.size = size
        self.weight = weight
        self.spacing = spacing
        self.lineHeight = lineHeight
        self.equalDigits = equalDigits
    }
}

extension View {
    func look(_ type: LookType) -> some View { look(type.font) }
    func look(_ font: LookFont) -> some View { modifier(LookFontModifier(font: font)) }
}

private struct LookFontModifier: ViewModifier {
    let font: LookFont
    @ScaledMetric private var size: CGFloat

    init(font: LookFont) {
        self.font = font
        _size = ScaledMetric(wrappedValue: font.size, relativeTo: font.size >= LookFont.bigFrom ? .largeTitle : .body)
    }

    func body(content: Content) -> some View {
        let plain = Font.system(size: size, weight: font.weight)
        content
            .font(font.equalDigits ? plain.monospacedDigit() : plain)
            .tracking(size * font.spacing)
            // SwiftUI can only add space between lines. So 1.16 stays at 1.193, less than 1 point more at 24.
            .lineSpacing(max(0, size * (font.lineHeight - LookFont.naturalLineHeight)))
    }
}
