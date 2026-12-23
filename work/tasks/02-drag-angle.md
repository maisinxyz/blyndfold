# 02 Drag to angle, and the LogicTests package

**Goal:** pure logic that turns a finger drag into a head angle, tested with `swift test` (T-14, first half).
**Covers:** engineering-spec 3.2 "Drag to angle" [P], 4.2, 4.3 signs and units, 7 "Manual source" (only the angle part), 9 LogicTests. ui-spec 5.4 limits (turn about 52 degrees, nod 29, lean 26).
**May touch:** new files in `My App.swiftpm/Logic/` (remove its `.gitkeep`), new `LogicTests/` package (remove its `.gitkeep`).

1. `Logic/DragAngle.swift`: `angle = L * tanh(d / L)`, d is drag distance divided by the head's width, times 2.8 sideways and 2.6 up and down. L is 0.9 for turning (yaw), 0.5 nodding (pitch), 0.45 leaning (roll). All five numbers in one settings struct. Output in radians with the signs of 4.3: drag down = nod down = pitch plus, drag right = yaw plus (turn right), lean right = roll plus. Sideways goes to yaw or roll depending on a turn/lean input (the engine's hint in 4.2; a switch on screen stands in for it in step 1).
2. No SwiftUI, no UIKit, no sensors. Only Foundation or the standard library.
3. `LogicTests/`: a small Swift package whose target uses the files in `My App.swiftpm/Logic/` without copying them (SwiftPM refuses target paths outside the package root, so a symlink is likely needed; check that git keeps it). Tests: zero drag is zero, signs per axis, never past L however far the drag, monotonic, matches the formula at a few points, turn vs lean input.
4. App code compiles the same files as part of the app module, so do not write `import Logic` anywhere in the app.

**Done when:** `swift test` in `LogicTests/` passes; the playground still builds (if the iOS Simulator platform is not installed yet, say so and do not mark that part done).
