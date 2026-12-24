import SwiftUI

/// Every tunable number for the words above the head (ui-spec 4.8).
struct HeadWordsSettings {
    var size: CGFloat = 21
    var spacing: CGFloat = -0.025    // letter spacing, a share of the size
    var gapToHead: CGFloat = 5       // points
    var labelTime = 1.0              // seconds
    var smallest: CGFloat = 0.5      // very large text shrinks this far before anything is cut off
}

/// The head to drag, and above it what the app read.
struct HeadPanel: View {
    let model: SessionModel
    let size: CGFloat
    private let words = HeadWordsSettings()
    @ScaledMetric(relativeTo: .title3) private var textSize = HeadWordsSettings().size  // grows with the text size

    var body: some View {
        VStack(spacing: words.gapToHead) {
            Text(model.read?.gesture.label ?? "Drag the head")
                .font(.system(size: textSize, weight: .bold))
                .tracking(textSize * words.spacing)
                .foregroundStyle(model.read == nil ? PlainLook.muted : .white)
                .lineLimit(1)  // always one line, so the head never jumps when the words change
                .minimumScaleFactor(words.smallest)
                .accessibilityIdentifier("Movement" + model.history)  // never spoken. The drag tests cannot miss a movement in it
            HeadView(source: model.source, settings: settings)
                .id(size)  // a head of another size is made again, because the touch area keeps the size it began with
        }
        .task(id: model.read?.end) {  // a new movement restarts the second, also when it is the same one again
            guard let label = model.read?.gesture.label else { return }
            var spoken = AttributedString(label)
            spoken.accessibilitySpeechAnnouncementPriority = .high  // or VoiceOver drops it while it is still talking
            AccessibilityNotification.Announcement(spoken).post()
            guard (try? await Task.sleep(for: .seconds(words.labelTime))) != nil else { return }
            model.read = nil
        }
    }

    /// The same head, smaller on a screen with less room.
    private var settings: HeadSettings {
        var settings = HeadSettings()
        settings.drawnWidth *= size / settings.size
        settings.size = size
        return settings
    }
}
