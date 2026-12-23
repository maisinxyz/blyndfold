# Drag tests

Real touches on the head in the Simulator. Needs Xcode in /Applications.

    work/ui-tests/run.sh ["app folder"] ["simulator name or id"] [output folder]

Defaults: `My App.swiftpm`, `iPhone 18 Pro Max`, a new temporary folder. It shuts that simulator down when done,
and refuses to start while another one is booted.
Output: `<test>-held.png`, `<test>-after.png`, `build.log`, `test.log`.

A test passes if the head area changes while held and matches the picture from before the drag 2 s after release.
It finds controls by label: `Head`, `Turn`, `Lean`.

## Add a drag

One line in `DragUITests/DragTests.swift` (`from` is a fraction of the head area; `dx`, `dy` are points):

    func testMyDrag() { drag(from: (0.5, 0.5), dx: 60, dy: -60) }
