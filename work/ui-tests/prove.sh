#!/bin/bash
# usage: prove.sh <output folder of a run.sh run>. No Simulator: judges the saved pictures again, then with
# the answers swapped (left for right, lean for turn), which must all fail.
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "${tmp:?}"' EXIT
cat > "$tmp/main.swift" <<'SWIFT'
import AppKit
// Where the Head element is, in pixels. The run wrote it down.
let place = ((try? String(contentsOfFile: CommandLine.arguments[1] + "/head.txt", encoding: .utf8)) ?? "")
    .split(separator: " ").compactMap { Int($0) }
guard place.count == 4 else { print("No head.txt in this folder: run run.sh again"); exit(1) }
func load(_ path: String) -> HeadPicture? {
    guard let data = FileManager.default.contents(atPath: path), let image = NSBitmapImageRep(data: data)?.cgImage,
          let head = image.cropping(to: CGRect(x: place[0], y: place[1], width: place[2], height: place[3])) else { return nil }
    return HeadPicture(head)
}
let cases: [(test: String, right: Pose, swapped: [Pose])] = [
    ("TurnLeft", .left, [.right, .leanLeft]), ("TurnRight", .right, [.left, .leanRight]),
    ("TurnUp", .up, [.down]), ("TurnDown", .down, [.up]),
    ("LeanLeft", .leanLeft, [.leanRight, .left]), ("LeanRight", .leanRight, [.leanLeft, .right]),
    ("LargestDiagonal", .right, [.left, .leanRight]), ("SecondDragInSpringBack", .left, [.right]),
    ("ControlCentreMidDrag", .right, [.left, .leanRight]),
]
var bad = 0
for c in cases {
    let folder = CommandLine.arguments[1]
    guard let held = load("\(folder)/\(c.test)-held.png"),
          // Control Centre has no "after" picture when it did not open; any rest picture of the run will do.
          let rest = load("\(folder)/\(c.test)-after.png") ?? load("\(folder)/Tap-after.png") else {
        print("MISSING \(c.test)"); bad += 1; continue
    }
    let shows = held.pose(from: rest)
    // The diagonal goes right and down: the drop of the head stands for the "down".
    let low = c.test != "LargestDiagonal" || held.drop(from: rest) >= HeadPicture.dropForDown
    let ok = shows == c.right && low && !c.swapped.contains(shows) && rest.pose(from: rest) == .still
    if !ok { bad += 1 }
    print("\(ok ? "ok  " : "BAD ") \(c.test): shows \(shows), expected \(c.right); fails as \(c.swapped.map(\.rawValue).joined(separator: ", "))")
}
exit(bad == 0 ? 0 : 1)
SWIFT
xcrun swiftc "$here/DragUITests/Direction.swift" "$tmp/main.swift" -o "$tmp/prove" && "$tmp/prove" "$1"
