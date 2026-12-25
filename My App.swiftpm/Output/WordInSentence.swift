import Foundation

/// Lets the maker say a few words in a sentence, and gives back only those words.
@MainActor
enum WordInSentence {
    /// A stream like the maker's own, but its sound comes when all is made. `words`: as spelled for the maker.
    /// Without a safe cut it makes the words alone, at the same temperature.
    static func pieces(of words: String, temperature: Float?, from maker: any SpeechMaking, _ settings: PhononSettings,
                       onNoCut: @escaping () -> Void) -> AsyncThrowingStream<[Float], any Error>? {
        guard let sentence = maker.pieces(of: sentence(with: words, settings), temperature: temperature) else { return nil }
        return AsyncThrowingStream { pieces in
            let making = Task {
                do {
                    var whole: [Float] = []
                    for try await piece in sentence { whole += piece }
                    guard !Task.isCancelled else { return }  // a cancelled loop ends as if all was made
                    if let word = WordCut.word(in: whole, isOneWord: isOneWord(words), settings) {
                        pieces.yield(word)
                    } else {
                        onNoCut()
                        if let alone = maker.pieces(of: words, temperature: temperature) {
                            for try await piece in alone { pieces.yield(piece) }
                        }
                    }
                    pieces.finish()
                } catch {
                    pieces.finish(throwing: error)
                }
            }
            pieces.onTermination = { _ in making.cancel() }
        }
    }

    /// With one end mark: its own or a full stop. A comma after it, as in a list of options, goes.
    private static func sentence(with words: String, _ settings: PhononSettings) -> String {
        let words = words.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",;:")))
        return "\(settings.leadIn) \(words)" + (words.last.map(".?!…".contains) == true ? "" : ".")
    }

    /// Only what is surely said as one word. Not "1945", "TT" or "X-ray": in doubt the cut is more careful.
    private static func isOneWord(_ words: String) -> Bool {
        let word = words.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        return word.first?.isLetter == true && word.dropFirst().allSatisfy { $0.isLowercase || "'’".contains($0) }
    }
}
