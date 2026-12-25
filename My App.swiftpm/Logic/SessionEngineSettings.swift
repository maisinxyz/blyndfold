import Foundation

/// Every tunable number of a session (engineering-spec 3.4, [P]).
struct SessionSettings {
    var answerNowDelay = 1.0      // seconds between a statement and Answer now
    var questionToOption = 0.5    // seconds from the last speech of a question to the first of an option. A guess: half of the wait before
    var betweenOptions = 0.3      // the same between the two answers of This or that
    var silence = 8.0             // seconds of nothing: first a repeat, then a pause
    var feedbackTime = 1.1        // seconds until the next question
    var finishedWordsDelay = 1.5  // seconds after Set finished starts, so the voice does not talk over it
}
