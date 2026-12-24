import SwiftUI

/// Study time, streak, this month and the top sets, and Reset stats.
/// shortcut: plain and only right for the day it was opened on, module 9 replaces it with the Stats screen.
struct NumbersView: View {
    let model: SessionModel
    @State private var asksToReset = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let numbers = model.numbers
        NavigationStack {
            PlainPage(problems: model.problems) {
                ForEach(numbers.facts, id: \.name) { fact in
                    VStack(alignment: .leading) {
                        Text(fact.name).font(.subheadline).foregroundStyle(PlainLook.muted)
                        Text(fact.value).font(.title2.bold())
                    }
                    .accessibilityElement(children: .combine)
                }
                heading(numbers.month)
                grid(numbers)
                heading("Top sets")
                ForEach(numbers.topSets, id: \.period) { period, sets in
                    Text(period).font(.headline).accessibilityAddTraits(.isHeader)
                    if sets.isEmpty { Text("Nothing yet").foregroundStyle(PlainLook.muted) }
                    ForEach(sets, id: \.id) { set in
                        VStack(alignment: .leading) {
                            Text(set.name)
                            Text(set.text).font(.subheadline).foregroundStyle(PlainLook.muted)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                PlainButton { asksToReset = true } words: { Text("Reset stats") }
                    .padding(.vertical, PlainLook.gap)
            }
            .background(PlainLook.background)
            .navigationTitle("Numbers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .alert("Start over?", isPresented: $asksToReset) {
                Button("Reset stats", role: .destructive, action: model.resetStats)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This clears your streak, study time, past sessions and your place in each set. Your sets stay. You cannot undo it.")
            }
        }
        .tint(.white)
        .preferredColorScheme(.dark)  // dark only (D-89)
    }

    private func heading(_ words: String) -> some View {
        Text(words).font(.title2.bold()).padding(.top, PlainLook.gap).accessibilityAddTraits(.isHeader)
    }

    private func grid(_ numbers: Numbers) -> some View {
        // No id may come twice in a lazy grid, so the empty squares count below 0 and the days go by their words.
        LazyVGrid(columns: Array(repeating: GridItem(spacing: 0), count: numbers.dayLetters.count), spacing: PlainLook.gap / 2) {
            ForEach(numbers.dayLetters.indices, id: \.self) { column in
                Text(numbers.dayLetters[column])
                    .font(.footnote)
                    .foregroundStyle(PlainLook.muted)
                    .accessibilityHidden(true)  // every day says its own weekday
            }
            ForEach(-numbers.emptyBefore..<0, id: \.self) { _ in Color.clear.accessibilityHidden(true) }
            ForEach(numbers.days, id: \.spoken) { day in
                VStack(spacing: 0) {
                    Text("\(day.number)").fontWeight(day.isToday ? .bold : .regular)
                    Text(day.minutes).font(.caption2).foregroundStyle(PlainLook.muted)
                }
                .frame(maxWidth: .infinity, minHeight: PlainLook.touch)
                .overlay { if day.isToday { RoundedRectangle(cornerRadius: PlainLook.gap / 2).stroke(.white) } }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(day.spoken)
                .accessibilityShowsLargeContentViewer { Text(day.spoken) }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(PlainLook.smallest)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)  // seven columns have no room for more. Holding a day then shows it large
    }
}
