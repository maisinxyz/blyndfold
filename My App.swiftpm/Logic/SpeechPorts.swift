// What the session engine says to the microphone and to the matching of speech (engineering-spec 3.3, 4.2, [P]).
// Protocols, so a fake can stand in during tests. The engine decides when to listen and for how long.

// MARK: The microphone

/// If a flashcard can be answered by speaking.
enum ListeningAccess {
    case ready
    case notAsked  // iOS has not asked for the microphone and speech yet
    case no        // refused, or this device cannot turn speech into text
}

enum ListeningEnd {
    case stopped   // by stop(), or by a new listen()
    /// The speech to text ended by itself. What was heard is the answer, so this comes only after a text was reported.
    /// If speech to text gives up in silence, the listener starts it again itself. That is not `failed` either.
    case finished
    case cutOff    // iOS took the microphone: a call, Siri, headphones lost, the app left
    case failed    // listening does not work, though access said ready
}

/// Turns speech into text on the device. The sound is never saved.
/// The engine plays Answer now and calls listen() at the same moment. Opening the microphone may not cut that sound off, the sound
/// may not be heard as speech, and the change of the audio route that we cause ourselves may not pause the session (T-02).
/// So the listener never changes the sound session. `AudioSession` owns it: one setting for play and record, on for as long as
/// flashcards are played. The listener only starts and stops its input. T-02 decides if this works.
@MainActor
protocol Listening: AnyObject {
    var access: ListeningAccess { get }
    /// Makes iOS ask for the microphone and then for speech. `whenDone` is always called exactly once, a moment later, when no
    /// box is on the screen any more. After that `access` is never notAsked.
    func askForAccess(whenDone: @escaping () -> Void)

    /// Opens the microphone. A new listen() stops the one before it.
    /// `whenHeard` gets everything heard since this listen(), not only the new words, each time that text changes.
    /// Never blank, and never after `whenDone`. Apple can start its text again after a short silence: then the pieces are joined here.
    /// The engine takes 1.5 s without a new text as quiet, so the text must come while the user speaks, not only at the end.
    /// `whenDone` is always called exactly once, a moment later: never before listen() or stop() returns. So it can still come
    /// after the next question began, and the engine must ignore one that belongs to an old question.
    func listen(whenHeard: @escaping (_ text: String) -> Void, whenDone: @escaping (ListeningEnd) -> Void)
    /// When it returns the microphone is closed, so the voice may speak at once. Nothing is heard after it.
    /// Does nothing when it is closed already or was never open. The engine calls it often, for every card type.
    func stop()
}

// MARK: Matching

/// One word as it was heard, for the screen.
struct HeardWord: Equatable {
    var text: String
    var matches: Bool  // it matches a word of the card, so it turns white and bold
}

struct SpeechMatch: Equatable {
    var isRight: Bool
    var saysSomething: Bool  // false for blank text and for only filler words, such as "um"
    var words: [HeardWord]   // every heard word, in order
}

protocol SpeechMatching {
    /// `expected` is the side of the card the user must say. `isTerm`: it is the term, not the meaning.
    func match(_ heard: String, with expected: String, isTerm: Bool) -> SpeechMatch
}

// MARK: What Apple's NaturalLanguage knows

enum WordKind { case noun, verb, adjective, number, other }

struct KnownWord: Equatable {
    var text: String  // as written
    var stem: String  // lower case. The word itself when no stem is known
    var kind: WordKind
}

/// Always set English. Never let Apple guess the language: one or two words are too few for that.
protocol WordKnowledge {
    /// The words of a text in order, without spaces and punctuation. Works for every script. "3.5" and "1,000" are one word.
    /// Names of people, places and organisations are nouns.
    func words(in text: String) -> [KnownWord]
    /// How far two lower case words are apart in meaning. 0 is the same. nil when one of them is not known: Apple gives a number
    /// for unknown words too, so ask first if it has them.
    func distance(_ one: String, _ other: String) -> Double?
}
