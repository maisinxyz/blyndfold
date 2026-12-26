import SwiftUI

/// The dots of ui-spec 3.2 on the background colour, behind the whole screen.
///
///     VStack { ... }.frame(maxWidth: .infinity, maxHeight: .infinity).background { LookBackground() }
struct LookBackground: View {
    private let first = CGPoint(x: 15, y: 16), gap: CGFloat = 20, width: CGFloat = 2

    var body: some View {
        Canvas { context, size in
            var dots = Path()
            for x in stride(from: first.x, to: size.width + width, by: gap) {
                for y in stride(from: first.y, to: size.height + width, by: gap) {
                    dots.addEllipse(in: CGRect(x: x - width / 2, y: y - width / 2, width: width, height: width))
                }
            }
            context.fill(dots, with: .color(LookColors.dots))
        }
        .mask {
            LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black.opacity(0.5), location: 0.38),
                                   .init(color: .black.opacity(0.12), location: 0.7)], startPoint: .top, endPoint: .bottom)
        }
        .background(LookColors.background)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
