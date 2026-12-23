import Foundation
import Testing
@testable import Logic

struct DragAngleTests {
    let s = DragAngleSettings()
    let width = 360.0

    @Test func zeroDragIsZero() {
        for mode in [Sideways.turn, .lean] {
            let a = DragAngle.angles(dx: 0, dy: 0, headWidth: width, sideways: mode)
            #expect(a.pitch == 0 && a.yaw == 0 && a.roll == 0)
        }
    }

    @Test func signsPerAxis() {
        let down = DragAngle.angles(dx: 0, dy: 50, headWidth: width, sideways: .turn)
        #expect(down.pitch > 0)
        let up = DragAngle.angles(dx: 0, dy: -50, headWidth: width, sideways: .turn)
        #expect(up.pitch < 0)
        let right = DragAngle.angles(dx: 50, dy: 0, headWidth: width, sideways: .turn)
        #expect(right.yaw > 0 && right.roll == 0)
        let left = DragAngle.angles(dx: -50, dy: 0, headWidth: width, sideways: .turn)
        #expect(left.yaw < 0)
        let leanRight = DragAngle.angles(dx: 50, dy: 0, headWidth: width, sideways: .lean)
        #expect(leanRight.roll > 0 && leanRight.yaw == 0)
        let leanLeft = DragAngle.angles(dx: -50, dy: 0, headWidth: width, sideways: .lean)
        #expect(leanLeft.roll < 0)
    }

    @Test func neverPastLimit() {
        for d in [1e3, 1e6, 1e12, -1e12] {
            let t = DragAngle.angles(dx: d, dy: d, headWidth: width, sideways: .turn)
            #expect(abs(t.yaw) <= s.yawLimit && abs(t.pitch) <= s.pitchLimit)
            let l = DragAngle.angles(dx: d, dy: 0, headWidth: width, sideways: .lean)
            #expect(abs(l.roll) <= s.rollLimit)
        }
    }

    @Test func limitsMatchUISpecDegrees() {
        // ui-spec 5.4: about 52 turn, 29 nod, 26 lean.
        #expect(abs(s.yawLimit * 180 / .pi - 52) < 1)
        #expect(abs(s.pitchLimit * 180 / .pi - 29) < 1)
        #expect(abs(s.rollLimit * 180 / .pi - 26) < 1)
    }

    @Test func monotonic() {
        var last = (pitch: -Double.infinity, yaw: -Double.infinity, roll: -Double.infinity)
        for step in stride(from: -400.0, through: 400, by: 5) {
            let t = DragAngle.angles(dx: step, dy: step, headWidth: width, sideways: .turn)
            let l = DragAngle.angles(dx: step, dy: 0, headWidth: width, sideways: .lean)
            #expect(t.pitch > last.pitch && t.yaw > last.yaw && l.roll > last.roll)
            last = (t.pitch, t.yaw, l.roll)
        }
    }

    @Test(arguments: [10.0, 60, 180, -90])
    func matchesFormula(points: Double) {
        let t = DragAngle.angles(dx: points, dy: points, headWidth: width, sideways: .turn)
        let l = DragAngle.angles(dx: points, dy: 0, headWidth: width, sideways: .lean)
        let side = points / width * 2.8
        let upDown = points / width * 2.6
        #expect(abs(t.yaw - 0.9 * tanh(side / 0.9)) < 1e-12)
        #expect(abs(t.pitch - 0.5 * tanh(upDown / 0.5)) < 1e-12)
        #expect(abs(l.roll - 0.45 * tanh(side / 0.45)) < 1e-12)
    }

    @Test func turnVersusLean() {
        let t = DragAngle.angles(dx: 80, dy: 20, headWidth: width, sideways: .turn)
        let l = DragAngle.angles(dx: 80, dy: 20, headWidth: width, sideways: .lean)
        #expect(t.roll == 0 && t.yaw > 0)
        #expect(l.yaw == 0 && l.roll > 0)
        #expect(t.pitch == l.pitch)
    }

    @Test func zeroOrBadWidthGivesZeroNotNaN() {
        for w in [0.0, -10, .nan] {
            let a = DragAngle.angles(dx: 50, dy: 50, headWidth: w, sideways: .turn)
            #expect(a.pitch == 0 && a.yaw == 0 && a.roll == 0)
        }
    }
}
