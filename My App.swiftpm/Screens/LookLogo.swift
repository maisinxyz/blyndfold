import SwiftUI

/// The app name in one place, since it may change (D-52).
enum AppName {
    static let text = "Blyndfold"
}

/// The logo with the mask as the o (ui-spec 5.3). VoiceOver says the app name.
///
///     Logo()             // 19 high, as in the top row
///     Logo(height: 52)   // Welcome
struct Logo: View {
    var height: CGFloat = 19

    var body: some View {
        Image("logo")
            .resizable()
            .frame(width: height * 5.29, height: height)
            .accessibilityLabel(AppName.text)
    }
}
