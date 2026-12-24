import Foundation
import Testing
@testable import Logic

struct FlippingTests {
    // MARK: Time

    @Test func timeRunsBetweenTouchesAndStopsAfterThirtySeconds() {
        var time = FlipTime()
        #expect(time.seconds(at: 500) == 0)
        time.touched(at: 100)
        time.touched(at: 110)
        #expect(time.seconds(at: 115) == 15)
        #expect(time.seconds(at: 140) == 40)
        #expect(time.seconds(at: 9000) == 40)
        time.touched(at: 9000)
        #expect(time.seconds(at: 9000) == 40)
        #expect(time.seconds(at: 9005) == 45)
    }

    @Test func leavingTheCardsStopsTheTime() {
        var time = FlipTime()
        time.touched(at: 100)
        time.stopped(at: 105)
        time.stopped(at: 110)
        #expect(time.seconds(at: 120) == 5)
        time.touched(at: 120)
        #expect(time.seconds(at: 122) == 7)
    }

    @Test func aClockThatJumpsBackTakesNothingAway() {
        var time = FlipTime()
        time.touched(at: 100)
        time.touched(at: 90)
        #expect(time.seconds(at: 80) == 0)
        #expect(time.seconds(at: 95) == 5)
    }

    @Test func damagedNumbersNeverCrash() {
        var time = FlipTime()
        for now in [0, 1e300, -1e300, .infinity, .nan, 5] { time.touched(at: now) }
        #expect(time.seconds(at: 5).isFinite)
        for position in [Int.min, Int.max] {
            for forward in [true, false] { #expect((0...2).contains(place("nn", at: position).flipped(forward: forward).position)) }
            _ = place("nn", at: position).isThrough
        }
    }

    // MARK: Place

    /// n: a new card, p: practice.
    private func place(_ turns: String, at position: Int) -> Place {
        let queue = turns.map { QueuedCard(card: UUID(), isPractice: $0 == "p", shownAnswers: [], termFirst: true, usedPrevious: false) }
        return Place(set: UUID(), kind: .wholeSet, queue: queue, position: position, answers: [], activeSeconds: 0, saved: Date(timeIntervalSince1970: 0))
    }

    @Test(arguments: [("nnn", 0, 1), ("nnn", 2, 3), ("nnn", 3, 3), ("nppn", 0, 3), ("npnn", 1, 3), ("nnp", 1, 3), ("", 0, 0), ("nn", 99, 2), ("nn", -5, 1)])
    func forward(turns: String, from: Int, to: Int) {
        #expect(place(turns, at: from).flipped(forward: true).position == to)
    }

    @Test(arguments: [("nnn", 1, 0), ("nnn", 0, 0), ("nppn", 3, 0), ("nnn", 3, 2), ("", 0, 0), ("nn", 99, 1), ("nn", -5, 0)])
    func back(turns: String, from: Int, to: Int) {
        #expect(place(turns, at: from).flipped(forward: false).position == to)
    }

    @Test func flippingGivesNoAnswers() {
        var place = place("nnn", at: 0)
        place = place.flipped(forward: true).flipped(forward: true)
        #expect(!place.isThrough)
        place = place.flipped(forward: true)
        #expect(place.isThrough && place.answers.isEmpty && Score(place.answers).total == 0)
    }

    @Test func onlyNewCardsKeepASetGoing() {
        #expect(place("nnpp", at: 2).isThrough)
        #expect(!place("nnpn", at: 2).isThrough)
        #expect(!place("n", at: -3).isThrough)
        #expect(place("", at: 0).isThrough)
    }
}
