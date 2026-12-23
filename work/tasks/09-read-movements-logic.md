# 09 Reading movements, the logic (module 2, first half)

**Goal:** turn the angle the finger asks for into a movement: nod, shake, lean left, lean right, turn right, turn left, head down.
**Covers:** engineering-spec 3.2 "Manual mode and keys", 4.2 `GestureDetector`, 4.3 `HeadSample`, `Gesture`, `GestureEvent`, 4.5 "Reading movements", 4.6 row Manual, 7 "Detector rules" and "Manual source". D-04, D-05, D-06, D-63.
**May touch:** new files in `My App.swiftpm/Logic/` and `LogicTests/Tests/LogicTests/`. Not `DragAngle.swift`, nothing in `Screens/`, `Package.swift` or `App/`.

1. `HeadSample`, `Gesture` and `GestureEvent` as in 4.3.
2. `GestureDetector`: pure code, no clock of its own (time comes from the samples), and it is told which gestures count now. Every number in one `DetectorSettings` struct [P].
3. Rules for the manual source:
   - The finger letting go is told to the detector plainly, not guessed from a jump in the angle. The return to the middle never answers.
   - Down and let go: nod. Down, held still for 0.5 s: head down, once, and the nod that began it is dropped.
   - Sideways past the limit and let go, or held still there for 0.5 s, whichever is first: turn or lean, once. Dragged back to the middle before letting go: nothing.
   - Left and right in one drag: shake, before turn. A drag to one side is never a shake.
   - No speed limits and no confidence check: `confidence` is 1 and `fromTouch` is true.
   - After a hold, nothing counts until the head is back within 0.1 rad of rest. After any movement, 0.4 s is ignored.
4. A finger held still sends no new touch events. Say how the detector still finds a hold (for example, the source repeats the last sample every frame), and test that way.

**Not in this task:** the screen and wiring (next task), strictness, head profile, confidence scores, a rest position that follows, bus mode, dozing, the "Go left and right to shake" hint. Shape the code so camera and AirPods rules can be added in modules 14 and 15 without a rewrite, but write nothing for them now.

**Tests:** every row of the drag table for the gestures above. One side let go at 20, 35 and 52 degrees, slow and fast, is never a shake. A hold fires once. A nod is not a hold. A gesture that does not count now is ignored. Letting go never answers a second time. Just under and just over each limit.

**Done when:** `swift test` passes, old tests included, and each rule can be explained in a sentence.
