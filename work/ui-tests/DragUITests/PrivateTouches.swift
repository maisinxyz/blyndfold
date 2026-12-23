import XCTest

// XCTest's private event interface (XCSynthesizedEventRecord, XCPointerEventPath). Used only for two
// drags close together and for a second finger. An Xcode update can break it; the other tests would not.

/// One finger: lands at `from` at `start`, takes `move` seconds to travel, lifts at `lift` (all seconds).
/// With `thenBy` it goes on, in another `move` seconds, to that distance from where it landed.
struct Finger {
    var from: CGPoint
    var dx, dy: CGFloat
    var start, move, lift: TimeInterval
    var thenBy: CGVector? = nil
}

private let send = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "objc_msgSend")!

private func alloc(_ name: String) -> AnyObject {
    // Retained once more than Swift knows, because init consumes one.
    Unmanaged.passRetained(class_createInstance(NSClassFromString(name)!, 0) as AnyObject).takeUnretainedValue()
}

func play(_ fingers: [Finger]) {
    typealias Name = @convention(c) (AnyObject, Selector, NSString) -> Unmanaged<AnyObject>
    typealias Down = @convention(c) (AnyObject, Selector, CGPoint, Double) -> Unmanaged<AnyObject>
    typealias Move = @convention(c) (AnyObject, Selector, CGPoint, Double) -> Void
    typealias Lift = @convention(c) (AnyObject, Selector, Double) -> Void
    typealias Add = @convention(c) (AnyObject, Selector, AnyObject) -> Void
    typealias Go = @convention(c) (AnyObject, Selector, UnsafeMutableRawPointer?) -> Bool
    let record = unsafeBitCast(send, to: Name.self)(alloc("XCSynthesizedEventRecord"), NSSelectorFromString("initWithName:"), "drag")
        .takeUnretainedValue()
    for f in fingers {
        let path = unsafeBitCast(send, to: Down.self)(alloc("XCPointerEventPath"), NSSelectorFromString("initForTouchAtPoint:offset:"), f.from, f.start)
            .takeUnretainedValue()
        let steps = max(1, Int(f.move / 0.016))
        let stops = [.zero, CGVector(dx: f.dx, dy: f.dy)] + (f.thenBy.map { [$0] } ?? [])
        for leg in 1..<stops.count {
            let (a, b) = (stops[leg - 1], stops[leg])
            for i in 1...steps {
                let k = Double(i) / Double(steps)
                let point = CGPoint(x: f.from.x + a.dx + (b.dx - a.dx) * k, y: f.from.y + a.dy + (b.dy - a.dy) * k)
                unsafeBitCast(send, to: Move.self)(path, NSSelectorFromString("moveToPoint:atOffset:"), point,
                                                   f.start + f.move * (Double(leg - 1) + k))
            }
        }
        unsafeBitCast(send, to: Lift.self)(path, NSSelectorFromString("liftUpAtOffset:"), f.lift)
        unsafeBitCast(send, to: Add.self)(record, NSSelectorFromString("addPointerEventPath:"), path)
    }
    XCTAssert(unsafeBitCast(send, to: Go.self)(record, NSSelectorFromString("synthesizeWithError:"), nil),
              "The private event interface refused the touches")
}
