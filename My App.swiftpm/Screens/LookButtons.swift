import SwiftUI

extension EnvironmentValues {
    /// The Vibration setting. The app sets it once at the top: `.environment(\.lookVibration, settings.vibration)`
    @Entry var lookVibration = true
}

/// The buttons of ui-spec 3.7, with the press of 3.8.
///
///     Button("Continue") { start() }.buttonStyle(LookButton(.main))
///     Button("15") { pick(15) }.buttonStyle(LookButton(.choice(isOn: minutes == 15)))
///     Button("Keep going") { go() }.buttonStyle(LookButton(.main, height: 62))
///
/// All of them are as wide as they may be, but Skip is as wide as its word and pause is a square. An icon alone needs an `accessibilityLabel`.
struct LookButton: ButtonStyle {
    enum Kind: Equatable {
        case main, quiet, exit, skip, pause
        case sheetSecond             // the second button on a sheet (3.10)
        case choice(isOn: Bool)
    }

    let kind: Kind
    let height: CGFloat
    let corner: CGFloat
    @Environment(\.isEnabled) private var isEnabled

    /// Leave out height and corner to get the ones of the spec.
    init(_ kind: Kind, height: CGFloat? = nil, corner: CGFloat? = nil) {
        self.kind = kind
        self.height = height ?? kind.height
        self.corner = corner ?? kind.corner
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .look(kind.type)
            .multilineTextAlignment(.center)
            .foregroundStyle(kind.text)
            .padding(.horizontal, kind.sidePadding)
            .frame(minWidth: kind == .pause ? height : nil, maxWidth: kind.fillsWidth ? .infinity : nil, minHeight: height)
            .background { fill }
            .frame(minHeight: LookSpacing.touch)
            .contentShape(Rectangle())
            .opacity(isEnabled ? 1 : 0.4)  // [P] no spec for a button that is off
            .modifier(LookPressEffect(isPressed: configuration.isPressed))
            .accessibilityAddTraits(kind == .choice(isOn: true) ? .isSelected : [])
    }

    @ViewBuilder private var fill: some View {
        let shape = RoundedRectangle(cornerRadius: corner)
        switch kind {
        case .main:
            // The white line inside the top edge: white, with the silver one point lower on top of it.
            shape.fill(LookColors.white)
                .overlay { shape.fill(LookColors.silver).offset(y: 1) }
                .clipShape(shape)
        case .choice(isOn: true):
            shape.fill(LookColors.flatSilver)
        default:
            shape.fill(LookColors.card).strokeBorder(LookColors.strongLine, lineWidth: 1)
        }
    }
}

private extension LookButton.Kind {
    var height: CGFloat {
        switch self {
        case .main: 58
        case .quiet: 52
        case .exit, .sheetSecond: 56
        case .skip: 34    // its touch area is 44
        case .pause: 48
        case .choice: 50  // the break presets
        }
    }

    var corner: CGFloat {
        switch self {
        case .main, .quiet, .exit, .sheetSecond: LookCorner.standard
        case .skip: LookCorner.skip
        case .pause: LookCorner.pause
        case .choice: LookCorner.choice
        }
    }

    var type: LookType {
        switch self {
        case .main: .mainButton
        case .quiet, .exit: .quietButton
        case .sheetSecond, .pause: .sheetButton
        case .skip: .skip
        case .choice: .choice
        }
    }

    var text: Color {
        switch self {
        case .main, .choice(isOn: true): LookColors.background
        case .quiet: LookColors.quietButtonText
        case .exit: LookColors.wrongText
        case .skip, .pause, .sheetSecond: LookColors.white
        case .choice(isOn: false): LookColors.softText
        }
    }

    var sidePadding: CGFloat {
        switch self {
        case .skip: 15
        case .pause, .choice: 0
        default: 12
        }
    }

    var fillsWidth: Bool { self != .skip && self != .pause }
}

/// Only the press of 3.8, for a button with its own looks: a back arrow, a tab, a row.
///
///     Button { back() } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.buttonStyle(LookPress())
struct LookPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .modifier(LookPressEffect(isPressed: configuration.isPressed))
    }
}

/// [P] Shrinks to 97% while held and springs back. A light tap when the finger goes down.
private struct LookPressEffect: ViewModifier {
    let isPressed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lookVibration) private var vibrates

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.spring(duration: 0.25), value: isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: isPressed) { _, isDown in isDown && vibrates }
    }
}
