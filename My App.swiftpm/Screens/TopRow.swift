import SwiftUI

/// The logo, the last 7 days and the streak (ui-spec 3.5). `TopRow(facts: model.topRow)` stands above the scrolling part of each tab.
struct TopRow: View {
    let facts: TopRowFacts

    var body: some View {
        HStack {
            Text("Blyndfold").italic().fontWeight(.heavy)  // waits for look-base
            Spacer()
            Text(facts.streakWords).accessibilityLabel(facts.spokenDays + ", " + facts.streakWords)
        }
        .padding(.horizontal, 24)
    }
}
