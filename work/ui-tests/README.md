# Drag tests

Real touches on the head in the Simulator. Needs Xcode in /Applications.

    work/ui-tests/run.sh ["app folder"] ["simulator name or id"] [output folder]

Defaults: `My App.swiftpm`, `iPhone 18 Pro Max`, a new temporary folder. It shuts that simulator down when done,
and refuses to start while another one is booted.
Output: `<test>-held.png`, `<test>-after.png`, `build.log`, `test.log`.

A test passes if the held picture points the way of the drag, 2 s after release the head is back, and the words above
the head showed exactly the expected labels.
`Direction.swift` tells the ways apart; `prove.sh <output folder>` rechecks a run's pictures, right and swapped.
It plays the Biology set: `choose("trueFalse")` skips to the next question of that type, which it knows by the identifier of
the hint under the answers. It finds the head by its label and the words by their identifier,
`Movement,Next,Next`: every label so far, so none is missed on a slow Mac and the same one twice is seen as two.

## Add a drag

One line in `DragUITests/DragTests.swift` (`from` is a fraction of the head area; `dx`, `dy` are points; `reads` is
every label that must show, in order). `drag` holds for 3 s, `quick` lets go after 0.35 s:

    func testMyDrag() { drag(.right, reads: ["Next"], from: (0.5, 0.5), dx: 80, dy: 0) }
