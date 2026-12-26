import SwiftUI

/// The progress bar of ui-spec 3.7. Share goes from 0 to 1.
///
///     LookProgressBar(share: 0.4, label: "Progress through this set")
///     LookProgressBar(share: 0.4, label: "Biology", height: 3, color: LookColors.softText)   // in lists
struct LookProgressBar: View {
    let share: Double
    let label: String
    var height: CGFloat = 5
    var color = LookColors.white
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let done = share > 0 ? min(share, 1) : 0  // also 0 when the share is not a number, as in 0 of 0
        Capsule()
            .fill(LookColors.line)
            .overlay {
                GeometryReader { space in
                    Capsule().fill(color).frame(width: space.size.width * done)
                }
            }
            .frame(height: height)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: done)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue("\(Int((done * 100).rounded())) percent")
    }
}

/// The bar of pieces of ui-spec 3.7: one piece per question, and one plain bar above 30.
///
///     LookPieces(count: 15, done: 6, label: "Question 7 of 15")   // the seventh piece is the current one
struct LookPieces: View {
    static let mostPieces = 30
    let count: Int
    let done: Int
    let label: String

    var body: some View {
        if count > Self.mostPieces {
            LookProgressBar(share: Double(done) / Double(count), label: label)
        } else {
            HStack(spacing: 4) {
                ForEach(0..<max(count, 0), id: \.self) { piece in
                    Capsule().fill(color(of: piece))
                }
            }
            .frame(height: 4)
            .accessibilityElement()
            .accessibilityLabel(label)
        }
    }

    private func color(of piece: Int) -> Color {
        if piece < done { return LookColors.flatSilver }
        return piece == done ? LookColors.currentPiece : LookColors.line
    }
}
