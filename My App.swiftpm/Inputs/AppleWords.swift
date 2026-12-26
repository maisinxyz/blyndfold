import Foundation
import NaturalLanguage

/// What Apple knows about English words, for the matching of speech (engineering-spec 3.3). Everything happens on the device.
struct AppleWords: WordKnowledge {
    /// Loaded once, by whoever needs it first. nil when this device has no English word list: then only the words of the card count.
    private static let embedding = NLEmbedding.wordEmbedding(for: .english)

    /// Loads the word list early and away from the main thread, so the first spoken word does not wait for it.
    static func load() { _ = embedding }
    static var hasDistances: Bool { embedding != nil }

    func words(in text: String) -> [KnownWord] {
        guard !text.isEmpty else { return [] }
        // Tells names from other words too. A new one each time, because a tagger holds its text.
        let tagger = NLTagger(tagSchemes: [.nameTypeOrLexicalClass, .lemma])
        tagger.string = text
        let whole = text.startIndex..<text.endIndex
        tagger.setLanguage(.english, range: whole)  // after the text, or it is forgotten
        return tagger.tags(in: whole, unit: .word, scheme: .nameTypeOrLexicalClass, options: .joinContractions).compactMap { tag, range in
            let word = String(text[range])
            guard word.contains(where: { $0.isLetter || $0.isNumber }) else { return nil }  // a space or a sign
            let stem = tagger.tag(at: range.lowerBound, unit: .word, scheme: .lemma).0?.rawValue ?? ""  // blank when Apple knows none
            return KnownWord(text: word, stem: (stem.isEmpty ? word : stem).lowercased(), kind: kind(tag))
        }
    }

    func distance(_ one: String, _ other: String) -> Double? {
        // Apple gives a number for unknown words too.
        guard let embedding = Self.embedding, embedding.contains(one), embedding.contains(other) else { return nil }
        return embedding.distance(between: one, and: other)
    }

    private func kind(_ tag: NLTag?) -> WordKind {
        guard let tag else { return .other }
        switch tag {
        case .noun, .personalName, .placeName, .organizationName: return .noun
        case .verb: return .verb
        case .adjective: return .adjective
        case .number: return .number
        default: return .other
        }
    }
}
