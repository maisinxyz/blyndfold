import Foundation

/// The score of a round (engineering-spec 3.4). It only sees first tries, so practice cannot change it.
struct Score: Equatable {
    var right = 0, wrong = 0, skipped = 0
    var missed: [UUID] = []  // wrong or skipped, in the order asked
    var bestRun = 0          // right answers in a row

    var total: Int { right + wrong + skipped }
    /// Right out of all, rounded. 0 when nothing was answered.
    var percent: Int { total == 0 ? 0 : Int((100 * Double(right) / Double(total)).rounded()) }

    init(_ answers: [AnswerRecord]) {
        var run = 0
        for answer in answers {
            switch answer.result {
            case .right: right += 1
            case .wrong: wrong += 1
            case .skipped: skipped += 1
            }
            if answer.result == .right { run += 1 } else { run = 0; missed.append(answer.card) }
            bestRun = max(bestRun, run)
        }
    }
}
