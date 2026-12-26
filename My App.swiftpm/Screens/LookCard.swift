import SwiftUI

extension View {
    /// A card behind this view: fill, outline and corner (ui-spec 3.1, 3.4). The space inside is up to the screen.
    ///
    ///     Text("Chemistry").padding(16).lookCard()
    ///     answer.lookCard(fill: LookColors.silver, line: LookColors.silverTop)
    func lookCard<Fill: ShapeStyle>(fill: Fill = LookColors.card, line: Color = LookColors.line, corner: CGFloat = LookCorner.standard) -> some View {
        background {
            RoundedRectangle(cornerRadius: corner).fill(fill).strokeBorder(line, lineWidth: 1)
        }
    }
}
