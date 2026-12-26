import SwiftUI

/// The logo, the last 7 days and the streak (ui-spec 3.5). It stands above the scrolling part of each tab.
///
///     TopRow(facts: model.topRow)
struct TopRow: View {
    private enum Look {
        static let top: CGFloat = 3        // under the status bar
        static let height: CGFloat = 28
        static let line = CGSize(width: 3, height: 14)
        static let lineCorner: CGFloat = 2
        static let lineGap: CGFloat = 4
        static let streakGap: CGFloat = 9  // between the lines and the streak
    }

    let facts: TopRowFacts

    var body: some View {
        // With large text the streak goes under the logo.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                Logo()
                Spacer(minLength: LookSpacing.margin)
                days
            }
            VStack(alignment: .leading) {
                Logo()
                days
            }
        }
        .frame(maxWidth: .infinity, minHeight: Look.height, alignment: .leading)
        .padding(.horizontal, LookSpacing.margin)
        .padding(.top, Look.top)
    }

    private var days: some View {
        HStack(spacing: Look.streakGap) {
            HStack(spacing: Look.lineGap) {
                ForEach(facts.studied.indices, id: \.self) { day in
                    RoundedRectangle(cornerRadius: Look.lineCorner)
                        .fill(facts.studied[day] ? LookColors.white : LookColors.missedDay)
                        .frame(width: Look.line.width, height: Look.line.height)
                }
            }
            Text(facts.streakWords)
                .look(.streak)
                .foregroundStyle(LookColors.softText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(facts.spokenDays). \(facts.streakWords)")
    }
}
