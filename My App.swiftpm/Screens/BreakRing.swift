import SwiftUI

/// The numbers and colours of the ring (ui-spec 4.15). The ones marked * are only in the drawing Break.
private enum RingLook {
    static let box: CGFloat = 292
    static let radius: CGFloat = 132                // to the middle of the line, so 274 across on the outside
    static let line: CGFloat = 10
    static let empty = Color(.sRGB, red: 29 / 255, green: 30 / 255, blue: 34 / 255)  // #1D1E22, only used here
    static let words = LookFont(16, .medium)
    static let wordsGap: CGFloat = 12               // *
    static let clockTrim: CGFloat = -11             // * the drawing has less space above and under the digits than SwiftUI
    static let widestWords: CGFloat = 228           // larger text shrinks to stay inside the ring
    static let smallestText: CGFloat = 0.4

    static let framesASecond = 30.0                 // [P] the ring moves less than 3 points a second, more only costs battery
    static let sparkSize: CGFloat = 52              // *
    static let sparkReach: CGFloat = 36.8           // * where its colours end, past its edge
    static let sparkFlicker = 0.38                  // * seconds
    static let sparkGrows = 0.35                    // *
    static let sparkFades = 0.25                    // *
    static let sparkGoesOut = 0.3                   // * seconds
    static let spark = Gradient(stops: [            // *
        .init(color: .white, location: 0),
        .init(color: .white, location: 0.09),
        .init(color: Color(.sRGB, red: 1, green: 210 / 255, blue: 138 / 255), location: 0.16),
        .init(color: Color(.sRGB, red: 1, green: 140 / 255, blue: 50 / 255, opacity: 0.55), location: 0.30),
        .init(color: Color(.sRGB, red: 1, green: 110 / 255, blue: 30 / 255, opacity: 0.16), location: 0.52),
        .init(color: Color(.sRGB, red: 1, green: 110 / 255, blue: 30 / 255, opacity: 0), location: 0.70),
    ])
}

/// The ring that burns away like a fuse, with the clock in it.
struct BreakRing: View {
    let timer: BreakTimer
    /// The moment of the clock. It changes once a second.
    let now: Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // With Reduce Motion the ring uses the moment of the clock, so it steps once a second.
        let moves = isRunning && !reduceMotion
        ZStack {
            TimelineView(.animation(minimumInterval: 1 / RingLook.framesASecond, paused: !moves)) { frame in
                ring(share: timer.share(at: moves ? frame.date : now), flicker: moves ? flicker(at: frame.date) : 0)
            }
            words
        }
        .frame(width: RingLook.box, height: RingLook.box)
        .accessibilityElement(children: .ignore)
        // A label and not a value: VoiceOver reads a new value aloud by itself, which would be every second.
        .accessibilityLabel(timer.spokenClock(at: now))
    }

    private var isRunning: Bool {
        if case .running = timer.phase { return true }
        return false
    }

    private func ring(share: Double, flicker: Double) -> some View {
        ZStack {
            Circle().stroke(RingLook.empty, lineWidth: RingLook.line)
            // It burns clockwise from the top, so what is left begins at the burning end and stops at the top.
            Circle()
                .trim(from: 1 - share, to: 1)
                .stroke(LookColors.white, lineWidth: RingLook.line)
                .rotationEffect(.degrees(-90))
            spark(flicker: flicker)
                .offset(y: -RingLook.radius)
                .rotationEffect(.degrees(360 * (1 - share)))
        }
        .frame(width: RingLook.radius * 2, height: RingLook.radius * 2)
    }

    private func spark(flicker: Double) -> some View {
        Circle()
            .fill(RadialGradient(gradient: RingLook.spark, center: .center, startRadius: 0, endRadius: RingLook.sparkReach))
            .frame(width: RingLook.sparkSize, height: RingLook.sparkSize)
            .scaleEffect(1 + RingLook.sparkGrows * flicker)
            .opacity(1 - RingLook.sparkFades * flicker)
            .opacity(isRunning ? 1 : 0)
            .animation(reduceMotion ? nil : .easeInOut(duration: RingLook.sparkGoesOut), value: isRunning)
    }

    /// From 0 to 1 and back, once in every flicker.
    private func flicker(at date: Date) -> Double {
        let part = date.timeIntervalSinceReferenceDate / RingLook.sparkFlicker
        return (1 - cos(2 * .pi * part)) / 2
    }

    private var words: some View {
        VStack(spacing: RingLook.wordsGap) {
            Text(timer.clock(at: now))
                .look(.breakClock)
                .foregroundStyle(LookColors.white)
                .padding(.vertical, RingLook.clockTrim)
            Text(timer.line)
                .look(RingLook.words)
                .foregroundStyle(LookColors.mutedText)
        }
        .lineLimit(1)
        .minimumScaleFactor(RingLook.smallestText)
        .frame(maxWidth: RingLook.widestWords)
    }
}
