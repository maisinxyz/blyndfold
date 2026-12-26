import SwiftUI

/// The eight white bars under a flashcard (ui-spec 4.25). They move while the microphone is open and are low and still before that.
/// They do not follow the loudness of the voice. VoiceOver skips them, the word "Listening" stands below.
struct ListeningBars: View {
    let isMoving: Bool
    @State private var start: Date? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: !isMoving || reduceMotion)) { time in
            HStack(spacing: FlashcardLook.barGap) {
                ForEach(FlashcardLook.bars.indices, id: \.self) { index in
                    let bar = FlashcardLook.bars[index]
                    Capsule()
                        .fill(LookColors.white)
                        .frame(width: FlashcardLook.barWidth,
                               height: max(FlashcardLook.barWidth, bar.height * share(of: bar, at: time.date)))
                }
            }
        }
        .frame(height: FlashcardLook.statusHeight)
        .onChange(of: isMoving, initial: true) { start = isMoving ? .now : nil }
        .accessibilityHidden(true)
    }

    /// How much of its height a bar has: up and down as a smooth wave that begins low, so the bars start without a jump.
    private func share(of bar: FlashcardLook.Bar, at now: Date) -> Double {
        let low = FlashcardLook.barLow
        guard isMoving else { return low }
        if reduceMotion { return 1 }  // [P] high and still
        guard let start else { return low }
        let seconds = max(0, now.timeIntervalSince(start) - bar.delay)
        return low + (1 - low) * (1 - cos(2 * .pi * seconds / bar.seconds)) / 2
    }
}
