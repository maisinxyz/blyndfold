import Foundation

extension String {
    /// Without spaces and new lines at both ends. For names, cards and notes.
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
