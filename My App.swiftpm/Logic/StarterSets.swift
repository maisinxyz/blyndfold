import Foundation

/// Reads the sets the app ships with (engineering-spec appendix).
enum StarterSets {
    enum LoadError: LocalizedError {
        case missing
        case broken(any Error)  // the cause, for us and not for the user

        var errorDescription: String? {
            switch self {
            case .missing: "The starter sets are missing."
            case .broken: "The starter sets could not be read."
            }
        }
    }

    /// `url` is nil when the app cannot find the file, so the caller can pass that straight on.
    static func load(from url: URL?) throws -> [StudySet] {
        guard let url else { throw LoadError.missing }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode([StudySet].self, from: Data(contentsOf: url))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            throw LoadError.missing
        } catch {
            throw LoadError.broken(error)
        }
    }
}
