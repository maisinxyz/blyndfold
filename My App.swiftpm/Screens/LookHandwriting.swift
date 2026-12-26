import CoreText
import UIKit

/// The handwriting of ui-spec 4.25, only for the flashcard in a session: Patrick Hand, or the system's rounded font if its file cannot be loaded.
/// Its size never follows the larger text setting, because the words stand on the printed lines of the card.
///
///     Text("Osmosis").font(Font(LookHandwriting.font(54) as CTFont))
enum LookHandwriting {
    private static let name = "PatrickHand-Regular"
    /// Runs once, at the first card. A second time would fail, because the font is known already.
    private static let isLoaded: Bool = {
        guard let file = AppFiles.url(name, ext: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
    }()

    static func font(_ size: CGFloat) -> UIFont {
        if isLoaded, let font = UIFont(name: name, size: size) { return font }
        let system = UIFont.systemFont(ofSize: size)
        return system.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? system
    }

    /// How wide the text is on one line. Spacing is a share of the size.
    static func width(of text: String, size: CGFloat, spacing: CGFloat) -> CGFloat {
        CTLineGetTypographicBounds(CTLineCreateWithAttributedString(styled(text, size, spacing) as CFAttributedString), nil, nil, nil)
    }

    /// The text cut into lines that fit the width. The card places each one itself: this font is naturally 1.35 high,
    /// and SwiftUI can only put lines further apart, not closer together.
    static func lines(of text: String, size: CGFloat, spacing: CGFloat, width: CGFloat) -> [String] {
        text.components(separatedBy: .newlines).flatMap { paragraph -> [String] in
            let typesetter = CTTypesetterCreateWithAttributedString(styled(paragraph, size, spacing) as CFAttributedString)
            let all = paragraph as NSString
            var lines: [String] = [], start = 0
            while start < all.length {
                let fits = CTTypesetterSuggestLineBreak(typesetter, start, Double(width))
                // Always at least one whole letter, or this would never end.
                let count = fits > 0 ? fits : all.rangeOfComposedCharacterSequence(at: start).length
                let line = all.substring(with: NSRange(location: start, length: count)).trimmingCharacters(in: .whitespaces)
                if !line.isEmpty { lines.append(line) }
                start += count
            }
            return lines
        }
    }

    private static func styled(_ text: String, _ size: CGFloat, _ spacing: CGFloat) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [.font: font(size), .kern: size * spacing])
    }
}
