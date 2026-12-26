import SwiftUI

extension View {
    /// The sheet from the bottom of ui-spec 3.10, over this view. Put it on the whole screen, outside the tab bar. The parts inside are 22 apart.
    ///
    ///     page.lookSheet(isShown: asks) {
    ///         Text("You missed 3 last time").look(.sheetTitle).foregroundStyle(LookColors.white)
    ///         Button("Only the 3 I missed") { start() }.buttonStyle(LookButton(.main))
    ///     }
    func lookSheet<Inside: View>(isShown: Bool, @ViewBuilder content: () -> Inside) -> some View {
        accessibilityHidden(isShown)
            .overlay { LookSheet(isShown: isShown, content: content()) }
    }
}

private struct LookSheet<Inside: View>: View {
    let isShown: Bool
    let content: Inside
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottom) {
            if isShown {
                LookColors.dimmed
                    .ignoresSafeArea()
                    .transition(.opacity)
                panel
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea(.container, edges: .bottom)
        .animation(.easeOut(duration: 0.35), value: isShown)  // [P]
    }

    private var panel: some View {
        ViewThatFits(in: .vertical) {
            parts
            ScrollView { parts }  // with larger text
        }
        .background {
            // The line on top: the line's colour, with the sheet one point lower on top of it.
            let shape = UnevenRoundedRectangle(topLeadingRadius: LookCorner.sheet, topTrailingRadius: LookCorner.sheet)
            shape.fill(LookColors.coverLine)
                .overlay { shape.fill(LookColors.raised).offset(y: 1) }
                .clipShape(shape)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var parts: some View {
        VStack(alignment: .leading, spacing: 22) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 28)
            .padding(.bottom, 42)
    }
}
