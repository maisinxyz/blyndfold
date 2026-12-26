import SwiftUI

/// The switch of ui-spec 3.7. The words are at the left, the switch at the right, and the whole row can be tapped.
///
///     Toggle(isOn: $vibration) { Text("Vibration").look(.row) }.toggleStyle(LookSwitch())
struct LookSwitch: ToggleStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lookVibration) private var vibrates

    func makeBody(configuration: Configuration) -> some View {
        let isOn = configuration.isOn
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 0)
                Capsule()
                    .fill(isOn ? LookColors.flatSilver : LookColors.strongLine)
                    .frame(width: 52, height: 32)
                    .overlay {
                        Circle()
                            .fill(isOn ? LookColors.background : LookColors.mutedText)
                            .frame(width: 26, height: 26)
                            .offset(x: isOn ? 10 : -10)  // 3 from the edge
                    }
                    .animation(reduceMotion ? nil : .spring(duration: 0.25), value: isOn)
            }
            .frame(minHeight: LookSpacing.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isOn) { _, _ in vibrates }
        // VoiceOver gets a real switch. It needs Apple's style, or it would use this one again without end.
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}
