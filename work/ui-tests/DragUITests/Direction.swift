import CoreGraphics

// Which way the head is turned, read from a picture of the head area. No XCTest here, so prove.sh can run
// the same code on saved pictures. Sizes are cells of a 100 x 100 grey copy. Three measurements:
//   lean: the top of the head moves sideways much further than its middle, so the head's line tilts.
//   turn: no tilt, but the top of the outline still shifts sideways.
//   nod:  neither, but the band with the eyes has moved up or down, and the top of the head agrees
//         (it drops a little looking up, about twice as much looking down).

enum Pose: String { case left, right, up, down, leanLeft, leanRight, still }

struct HeadPicture {
    static let tiltForLean = 4.0    // measured: lean 6.1 to 7.5, turn at most 2.9
    static let shiftForTurn = 2.5   // measured: turn 3.8 to 5.3, nod at most 0.1
    static let rowsForNod = 4       // eye band, measured: up 11 to 12 rows, down 8
    static let dropForDown = 3      // top of head, measured: up 2 rows, down 4

    let grey: [UInt8]

    /// `image` is the head area only.
    init(_ image: CGImage) {
        var grey = [UInt8](repeating: 0, count: 100 * 100)
        grey.withUnsafeMutableBytes {
            CGContext(data: $0.baseAddress, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 100,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
                .draw(image, in: CGRect(x: 0, y: 0, width: 100, height: 100))
        }
        self.grey = grey
    }

    /// The columns of row `y` that are brighter than the background (the top left corner).
    private func lit(_ y: Int) -> [Int] { (0..<100).filter { Int(grey[y * 100 + $0]) > Int(grey[0]) + 8 } }

    /// The first row of the head, or nil if there is no head in the picture.
    var top: Int? { (0..<50).first { lit($0).count >= 2 } }

    /// The average column of the outline in these rows.
    private func middle(_ rows: Range<Int>) -> Double {
        let columns = rows.flatMap(lit)
        return Double(columns.reduce(0, +)) / Double(max(1, columns.count))
    }

    /// How many rows the eye band of `rest` must move to fit this picture best. Negative is up.
    private func eyeShift(from rest: HeadPicture, top: Int) -> Int {
        func band(_ p: HeadPicture, _ dy: Int) -> [Double] {
            let cells = (top + 20 + dy..<top + 36 + dy).flatMap { y in
                (38..<62).map { x in Double(p.grey[min(max(y, 0), 99) * 100 + x]) }
            }
            let mean = cells.reduce(0, +) / Double(cells.count)
            return cells.map { $0 - mean }
        }
        let wanted = band(rest, 0)
        func likeness(_ dy: Int) -> Double {
            let found = band(self, dy)
            let dot = zip(wanted, found).reduce(0) { $0 + $1.0 * $1.1 }
            return dot / max(1, found.reduce(0) { $0 + $1 * $1 }.squareRoot())
        }
        return (-14...14).max { likeness($0) < likeness($1) }!
    }

    /// How many rows lower the top of the head is than at rest.
    func drop(from rest: HeadPicture) -> Int { (top ?? 0) - (rest.top ?? 0) }

    func pose(from rest: HeadPicture) -> Pose {
        guard let restTop = rest.top, let top else { return .still }
        func crown(_ p: HeadPicture, _ t: Int) -> Double { p.middle(t..<t + 10) }
        func tilt(_ p: HeadPicture, _ t: Int) -> Double { crown(p, t) - p.middle(t + 22..<t + 44) }
        let lean = tilt(self, top) - tilt(rest, restTop)
        if abs(lean) > Self.tiltForLean { return lean < 0 ? .leanLeft : .leanRight }
        let turn = crown(self, top) - crown(rest, restTop)
        if abs(turn) > Self.shiftForTurn { return turn < 0 ? .left : .right }
        let nod = eyeShift(from: rest, top: restTop)
        // Both clues must agree: the eye match alone can mistake down for up if the lighting changes.
        if nod < -Self.rowsForNod && drop(from: rest) < Self.dropForDown { return .up }
        if nod > Self.rowsForNod && drop(from: rest) >= Self.dropForDown { return .down }
        return .still
    }
}
