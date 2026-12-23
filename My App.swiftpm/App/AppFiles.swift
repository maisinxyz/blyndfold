import Foundation

/// The only place a bundle is named. Every file the app ships is found through here.
enum AppFiles {
    /// The URL of a shipped resource, or nil if it is missing.
    static func url(_ name: String, ext: String) -> URL? {
        // Kept in one place so a move to a normal Xcode app changes only this line. Xcode's app playground build copies Resources/ into the main bundle and makes no Bundle.module.
        Bundle.main.url(forResource: name, withExtension: ext)
    }
}
