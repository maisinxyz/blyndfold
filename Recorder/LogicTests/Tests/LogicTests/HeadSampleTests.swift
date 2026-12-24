import XCTest
import simd
@testable import Logic

final class HeadSampleTests: XCTestCase {
    /// Core Motion has looking up, turning left and leaning right as plus.
    func testAirPodsSigns() {
        let s = HeadSample.airPods(time: 1, pitch: 0.1, yaw: 0.2, roll: 0.3, rate: [1, 2, 3], accel: [4, 5, 6], gravity: [7, 8, 9])
        XCTAssertEqual([s.pitch, s.yaw, s.roll], [-0.1, -0.2, 0.3])
        XCTAssertEqual(s.rate, [-1, -3, 2])
        XCTAssertEqual(s.accel, [4, 5, 6])
        XCTAssertEqual(s.gravity, [7, 8, 9])
    }

    func testVisionSigns() {
        let s = HeadSample.vision(time: 1, pitch: 0.1, yaw: 0.2, roll: 0.3)
        XCTAssertEqual([s.pitch, s.yaw, s.roll], [0.1, -0.2, 0.3])
    }

    /// A face turned by a known angle: down, right and right must all come out plus.
    func testARKitSigns() {
        func sample(_ angle: Double, _ axis: SIMD3<Double>) -> HeadSample {
            let q = simd_quatd(angle: angle, axis: axis)
            return .arKit(time: 0, x: q.act([1, 0, 0]), y: q.act([0, 1, 0]), z: q.act([0, 0, 1]))
        }
        let down = sample(0.3, [1, 0, 0])    // the nose goes from z toward -y
        XCTAssertEqual([down.pitch, down.yaw, down.roll].map { ($0 * 1000).rounded() }, [300, 0, 0])
        let right = sample(-0.3, [0, 1, 0])  // the nose goes toward -x, the user's own right
        XCTAssertEqual([right.pitch, right.yaw, right.roll].map { ($0 * 1000).rounded() }, [0, 300, 0])
        let lean = sample(0.3, [0, 0, 1])    // the left ear goes up
        XCTAssertEqual([lean.pitch, lean.yaw, lean.roll].map { ($0 * 1000).rounded() }, [0, 0, 300])
    }

    func testUnwrapped() {
        XCTAssertEqual(unwrapped([3.1, -3.1, 3.1]).map { ($0 * 100).rounded() }, [310, 318, 310])
        XCTAssertEqual(unwrapped([0, 0.5, -0.5]), [0, 0.5, -0.5])
        XCTAssertEqual(unwrapped([]), [])
    }
}
