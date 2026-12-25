/// The numbers of the rules method (engineering-spec 3.8, [P]).
struct QuestionMakerSettings: Sendable {
    // Reading the notes
    var termWords = 8           // a longer term is no term
    var termLetters = 80        // for alphabets that put no spaces between words
    var meaningWords = 30       // a longer meaning is skipped: it is read aloud and said aloud
    var meaningLetters = 240
    var titleWords = 6          // a longer line above others is no title
    var columnSpaces = 3        // spaces in a row that split a line into two columns
    var wrappedLetters = 50     // text whose longest line is shorter was not broken by a page
    var pageShare = 0.5         // a page if at least this share of its lines is full, and more than this share of those stops inside a sentence
    var tabSpaces = 4           // how far a tab moves a line in
    var endingLetters = 4       // "-ase", "-itis": a dash that touches a word this short is part of an ending
    var years = 1000...2100     // "- 1914" is a bullet and a year, "- 273" can be a minus
    var fullLine = 0.9          // of the longest line: letters differ in width, so full lines differ in length

    // Making the cards
    var turns: [CardKind] = [.multipleChoice, .trueFalse, .thisOrThat, .flashcard]
    var factsForMultipleChoice = 4
    var wrongAnswers = 3        // of a multiple choice card
    var specificWords = 3       // "Water is important": fewer words fit too many things to ask for the term
    var kindWords = 8           // "Sodium is a metal": a shorter meaning with "a" names a kind, and other terms can be of that kind too

    // Wrong answers
    var neighbours = 20         // facts nearby in the notes that are compared: they are about the same topic, and it stays fast
    var meaningsPerTerm = 10    // a term with more, such as a name in a dialogue, is no wrong answer: comparing them all takes too long
    var sameBelow = 0.3         // texts closer than this mean almost the same (0 to 2)
    var lengthWeight = 1.0      // added when one text is much longer than the other
    var numberWeight = 1.0      // added when only one of them has a number, such as a year
    var wordingWeight = 0.5     // added when the notes link the two in another way ("is", "are")
}

/// How words and symbols are told apart ([P]).
struct NoteTextSettings: Sendable {
    var symbolLetters = 2       // "kg", "Tt": in a text this short, capitals mean something
    var pluralLetters = 3       // a longer word loses its last s before comparing
}
