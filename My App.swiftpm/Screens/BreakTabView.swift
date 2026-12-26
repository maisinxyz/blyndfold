import SwiftUI

/// The numbers of the Break screen (ui-spec 4.15). The ones marked * are only in the drawing Break.
private enum BreakLook {
    static let gap: CGFloat = 24                 // * between the parts, and above the title
    static let widest: CGFloat = 520             // on an iPad (ui-spec 4.23)
    static let titleTrim: CGFloat = -4           // * the drawing has less space above and under the title than SwiftUI
    static let lengthGap: CGFloat = 7            // *
    static let lengthHeight: CGFloat = 50
    static let signWidth: CGFloat = 50           // minus and plus
    static let sign = Font.system(size: 20, weight: .semibold)  // does not grow: its button cannot
    static let addWidth: CGFloat = 92
    static let bigHeight: CGFloat = 58
    static let endHeight: CGFloat = 50
    static let smallestText: CGFloat = 0.4       // words that must stay on one line shrink this far
    static let back = LookFont(19, .semibold, spacing: -0.02)  // *

    static let glowFade = 1.0                    // seconds
    static let glowMiddle: CGFloat = 321         // * from the top of the screen: the middle of the ring, a little lower
    static let glowReach: CGFloat = 558          // *
    static let glow = Gradient(stops: [
        .init(color: LookColors.breakGlow, location: 0),
        .init(color: Color(.sRGB, red: 16 / 255, green: 24 / 255, blue: 63 / 255), location: 0.34),               // * #10183F
        .init(color: Color(.sRGB, red: 10 / 255, green: 10 / 255, blue: 11 / 255, opacity: 0), location: 0.72),  // *
    ])
}

/// The break timer (pictures 21, 22 and 79). Follow the sound comes later.
struct BreakTabView: View {
    let model: TabsModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lookVibration) private var vibrates

    private var breakModel: BreakModel { model.breakModel }
    private var timer: BreakTimer { breakModel.timer }
    private var runner: BreakRunner { breakModel.runner }

    var body: some View {
        VStack(spacing: 0) {
            TopRow(facts: model.topRow)
            ScrollView {
                VStack(spacing: BreakLook.gap) {
                    Text("Break")
                        .look(.screenTitle)
                        .foregroundStyle(LookColors.white)
                        .padding(.vertical, BreakLook.titleTrim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    BreakRing(timer: timer, now: breakModel.now)
                    buttons
                    ForEach(model.problems, id: \.self) { problem in  // [P] no picture shows them
                        Label(problem, systemImage: "exclamationmark.triangle").look(.body).foregroundStyle(LookColors.softText)
                    }
                }
                .padding(BreakLook.gap)
                .frame(maxWidth: BreakLook.widest)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { glow }
        .background { LookBackground() }
        .onChange(of: isOver) { _, isOver in
            // [P] The words change without a touch, so VoiceOver would say nothing.
            if isOver { AccessibilityNotification.Announcement(BreakTimer.notification(set: model.store.currentSetName)).post() }
        }
    }

    // MARK: The glow

    private var glow: some View {
        GeometryReader { space in
            RadialGradient(gradient: BreakLook.glow, center: UnitPoint(x: 0.5, y: BreakLook.glowMiddle / max(1, space.size.height)),
                           startRadius: 0, endRadius: BreakLook.glowReach)
        }
        .ignoresSafeArea()
        .opacity(glows ? 1 : 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: BreakLook.glowFade), value: glows)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var glows: Bool {
        switch timer.phase {
        case .running, .paused: true
        case .ready, .over, .finished: false
        }
    }

    private var isOver: Bool {
        switch timer.phase {
        case .over, .finished: true
        case .ready, .running, .paused: false
        }
    }

    // MARK: The buttons

    @ViewBuilder private var buttons: some View {
        switch timer.phase {
        case .ready:
            lengths
            Button("Start break") { runner.start() }.buttonStyle(LookButton(.main))
        case .running:
            running(main: "Pause") { runner.pause() }
        case .paused:
            running(main: "Keep going") { runner.keepGoing() }
        case .over, .finished:
            back
        }
    }

    private var lengths: some View {
        HStack(spacing: BreakLook.lengthGap) {
            sign("minus", label: "Less time, 2 and a half minutes") { runner.shorter() }
                .disabled(!timer.canBeShorter)
            ForEach(timer.settings.quick, id: \.self) { minutes in
                Button { runner.choose(minutes: minutes) } label: {
                    Text("\(Int(minutes))").lineLimit(1).minimumScaleFactor(BreakLook.smallestText)
                }
                .buttonStyle(LookButton(.choice(isOn: timer.isChosen(minutes: minutes)), height: BreakLook.lengthHeight))
                .accessibilityLabel("\(Int(minutes)) minutes")
            }
            sign("plus", label: "More time, 2 and a half minutes") { runner.longer() }
                .disabled(!timer.canBeLonger)
        }
        // On this row, which is only there before the start: End break also changes the length, and must not tick.
        .sensoryFeedback(trigger: timer.total) { _, _ in
            guard vibrates else { return nil }
            return timer.isAtAnEnd ? .impact(weight: .heavy) : .selection
        }
    }

    private func sign(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(BreakLook.sign).foregroundStyle(LookColors.white) }
            .buttonStyle(LookButton(.quiet, height: BreakLook.lengthHeight))
            .frame(width: BreakLook.signWidth)
            .accessibilityLabel(label)
            .accessibilityValue(timer.spokenClock(at: breakModel.now))  // VoiceOver says it again when it changes
    }

    @ViewBuilder private func running(main: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: LookSpacing.buttons) {
            Button(main, action: action).buttonStyle(LookButton(.main))
            Button { runner.add() } label: {
                Text("+ 2:30").lineLimit(1).minimumScaleFactor(BreakLook.smallestText)
            }
            .buttonStyle(LookButton(.quiet, height: BreakLook.bigHeight))
            .frame(width: BreakLook.addWidth)
            .disabled(!timer.canAdd)
            .accessibilityLabel("Add 2 and a half minutes")
        }
        Button("End break") { runner.end() }.buttonStyle(LookButton(.quiet, height: BreakLook.endHeight))
    }

    /// Only words in the drawing, because the app goes to Study by itself. [P] They can be tapped, and they are a real button
    /// when the break ended during a session: then nothing happens by itself.
    @ViewBuilder private var back: some View {
        let words = BreakTimer.back(to: model.store.currentSetName)
        if breakModel.isWaiting {
            Button(words) { runner.goBack() }.buttonStyle(LookButton(.main))
        } else {
            Button { runner.goBack() } label: {
                Text(words)
                    .look(BreakLook.back)
                    .foregroundStyle(LookColors.white)
                    .frame(maxWidth: .infinity, minHeight: BreakLook.bigHeight)
            }
            .buttonStyle(LookPress())
        }
    }
}
