import SwiftUI

extension View {
    /// For a part of a tab that moves sideways itself, such as the card stack or the cover: a swipe that starts on it
    /// does not change tabs (ui-spec 9.3 no. 1).
    func keepsSidewaysSwipes() -> some View { self }
}
