import Foundation

/// The ways to say a text of a few words, because the model says "Iron" alone less well than in a sentence.
/// Vince picks one by ear on the voice test page. `PhononSettings.shortWay` chooses.
enum ShortWay: CaseIterable {
    case today         // as it is written
    case calm          // a lower temperature: the model varies less
    case calmest       // no variation at all
    case sentence      // said in a sentence, of which only the word is played
    case calmSentence

    var isSentence: Bool { self == .sentence || self == .calmSentence }

    /// Nil is the model's own.
    func temperature(_ settings: PhononSettings) -> Float? {
        switch self {
        case .today, .sentence: nil
        case .calm, .calmSentence: settings.calm
        case .calmest: settings.calmest
        }
    }

    /// True for a text of a few words. Every other text is always said as `today`.
    static func fits(_ text: String, _ settings: PhononSettings) -> Bool {
        1...settings.shortWords ~= text.split(whereSeparator: \.isWhitespace).count && text.count <= settings.shortText
    }
}
