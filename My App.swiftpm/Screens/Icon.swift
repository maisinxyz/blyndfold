import SwiftUI

/// An icon of ui-kit/icons. It takes the colour of the text around it. VoiceOver skips it: the button or row has the words.
///
///     Icon(.settings).foregroundStyle(LookColors.mutedText)
///     Icon(.mode(.airPods, isOn: true), size: 20)
struct Icon: View {
    /// The names of the files.
    enum Name: String {
        case settings, sets, study, stats
        case breakCup = "break"
        case airPods = "airpods", airPodsFilled = "airpods-filled"
        case camera, cameraFilled = "camera-filled"
        case manual, manualFilled = "manual-filled"
        case pasteNotes = "paste-notes", multipleChoice = "multiple-choice"
        case strictness, redo, sounds, voice, speed, vibration, time, background, about, delete, walkthrough

        /// The mode in use has a filled icon.
        static func mode(_ mode: AnswerMode, isOn: Bool) -> Name {
            switch mode {
            case .airPods: isOn ? .airPodsFilled : .airPods
            case .camera: isOn ? .cameraFilled : .camera
            case .manual: isOn ? .manualFilled : .manual
            }
        }
    }

    let name: Name
    let size: CGFloat

    init(_ name: Name, size: CGFloat = 24) {
        self.name = name
        self.size = size
    }

    var body: some View {
        // "icon-" keeps words like break and delete out of the names Xcode makes from the pictures.
        Image(decorative: "icon-" + name.rawValue)
            .renderingMode(.template)
            .resizable()
            .frame(width: size, height: size)
    }
}
