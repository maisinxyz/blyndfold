import SwiftUI

/// The square cover of a set (ui-spec 5.1). The name is `StudySet.cover`. VoiceOver skips it.
///
///     CoverPicture(set.cover, size: 56)
///     CoverPicture(set.cover)                                          // as big as its place
///     CoverPicture(set.cover, size: 560, corner: 0, hasLine: false)    // behind a page
struct CoverPicture: View {
    let name: String
    let size: CGFloat?
    let corner: CGFloat
    let hasLine: Bool
    private static var loaded: [String: UIImage] = [:]  // nine small pictures, read once

    /// Leave out the corner to get the one that ui-spec 3.4 has for this size.
    init(_ name: String, size: CGFloat? = nil, corner: CGFloat? = nil, hasLine: Bool = true) {
        self.name = name
        self.size = size
        self.corner = corner ?? size.map(LookCorner.cover) ?? LookCorner.standard
        self.hasLine = hasLine
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: corner)
        shape
            .fill(LookColors.card)  // what is left if the file is missing
            .overlay {
                if let picture = Self.picture(name) { Image(uiImage: picture).resizable() }
            }
            .clipShape(shape)
            .overlay {
                if hasLine { shape.strokeBorder(LookColors.coverLine, lineWidth: 1) }
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    private static func picture(_ name: String) -> UIImage? {
        if let picture = loaded[name] { return picture }
        let picture = AppFiles.url(name, ext: "webp").flatMap { UIImage(contentsOfFile: $0.path) }
        loaded[name] = picture
        return picture
    }
}
