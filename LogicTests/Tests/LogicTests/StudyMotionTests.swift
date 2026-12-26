import Foundation
import Testing
@testable import Logic

struct StudyMotionTests {
    // MARK: Cards

    @Test func theCardFollowsAndTiltsUpTo30Degrees() {
        #expect(CardMotion.spot(depth: 0, drag: 0) == CardSpot())
        #expect(CardMotion.spot(depth: 0, drag: 45) == CardSpot(x: 45, tilt: 5))
        #expect(CardMotion.spot(depth: 0, drag: -90) == CardSpot(x: -90, tilt: -10))
        #expect(CardMotion.spot(depth: 0, drag: 270).tilt == 30 && CardMotion.spot(depth: 0, drag: 900).tilt == 30)
        #expect(CardMotion.spot(depth: 0, drag: -900).tilt == -30)
    }

    @Test func theCardsBehindSitLowerAndSmaller() {
        let first = CardMotion.spot(depth: 1, drag: 0), second = CardMotion.spot(depth: 2, drag: 0)
        #expect(first.y == 15 && abs(first.scale - 0.945) < 0.0001 && !first.showsWords)
        #expect(second.y == 30 && abs(second.scale - 0.89) < 0.0001 && !second.showsWords)
    }

    @Test func aDragMovesOnlyTheCardOnTopAndShowsTheWordsOfTheNext() {
        let first = CardMotion.spot(depth: 1, drag: 40)
        #expect(first.x == 0 && first.y == 15 && first.tilt == 0 && first.showsWords)
        #expect(!CardMotion.spot(depth: 2, drag: 40).showsWords)
    }

    @Test func past70ItFliesOffToThatSide() {
        #expect(CardMotion.thrown(by: 71) == .right && CardMotion.thrown(by: -71) == .left)
        #expect(CardMotion.thrown(by: 70) == nil && CardMotion.thrown(by: -70) == nil && CardMotion.thrown(by: 0) == nil)
        let start = CardMotion.spot(depth: 0, drag: -80)
        let end = CardMotion.gone(from: start, to: .left, width: 390, reduceMotion: false)
        #expect(abs(end.x + 468) < 0.001 && end.tilt == -30 && end.opacity == 1)
        // The card is 314 wide: also tilted, nothing of it is left on the screen.
        #expect(abs(end.x) > 390 / 2 + 314 / 2)
    }

    @Test func reduceMotionFadesInstead() {
        let start = CardMotion.spot(depth: 0, drag: 80, reduceMotion: true)
        #expect(start == CardSpot(x: 80))
        #expect(CardMotion.gone(from: start, to: .right, width: 390, reduceMotion: true) == CardSpot(x: 80, opacity: 0))
    }

    @Test func voiceOverHearsOneSide() {
        let card = Card(id: UUID(), kind: .flashcard, prompt: "Osmosis", answer: "Water through a membrane", wrong: [])
        let top = StackCard(id: card.id, words: CardWords(card, shownAnswers: []), number: 7, total: 15, wasMissed: false)
        #expect(top.spoken(isFlipped: false) == "Flashcard. Card 7 of 15. Osmosis")
        #expect(top.spoken(isFlipped: true) == "Answer. Water through a membrane")
    }

    // MARK: Covers

    @Test func theCoversBesideShowAtTheEdges() {
        #expect(CoverMotion.spot(step: 0, drag: 0, side: 290) == CoverSpot(x: 0, scale: 1, brightness: 1))
        #expect(CoverMotion.spot(step: 1, drag: 0, side: 290) == CoverSpot(x: 306, scale: 0.94, brightness: 0.5))
        #expect(CoverMotion.spot(step: -1, drag: -20, side: 290) == CoverSpot(x: -326, scale: 0.94, brightness: 0.5))
    }

    @Test func moreThan50ChangesTheSet() {
        #expect(CoverMotion.change(by: -51) == 1 && CoverMotion.change(by: 51) == -1)
        #expect(CoverMotion.change(by: -50) == 0 && CoverMotion.change(by: 50) == 0)
    }
}
