# 11 Reading movements: fixes from the review (module 2)

**Goal:** a normal thumb drag, slanted or sloppy, gives the answer the user meant. Fewer rules, not more.
**May touch:** `Inputs/`, `Logic/` (not `DragAngle.swift`), `Screens/HeadView.swift`, `Screens/ContentView.swift`, `LogicTests/`, `work/ui-tests/`.

1. **Down or sideways** is decided from the finger's own distances, before `tanh`: sideways under 0.6 of down is down, else it is sideways. The detector gets only that direction, the drawn head keeps both. 250 down and 65 right is Yes. 250 down and 47 right in This or that is nothing. 100 down and 40 right is Yes, and held it is Repeat.
2. **Down and held still for 0.5 s is always Repeat, never Yes**, from the nod limit on: for the finger, `headDownLimit` is the same as `nodLimit` (0.17) [P]. `testCancelledNod` needs a new proof.
3. **Quick down and back** is one rule, judged when the finger lets go: it went past the nod limit, it ends less than half as deep as it went, near the middle sideways too, and it let go within 1 second of passing the limit [P]. No memory after that. Resting in the middle, or sliding away to a side, is not a nod.
4. **The card type changes during a drag:** the drag is forgotten, and that finger counts for nothing until it lifts.
5. **The drag tests must see a movement that fires twice**, also the same one twice.
6. **No ignore time for the finger** (0 s) [P]: its return is clean, and touch works at any moment (3.2). Six quick swipes are six answers. After a hold, the way back to rest is still needed.
7. **A stall is not a hold:** a gap between samples longer than 0.25 s [P] starts the hold time again.
8. Touch counts only once the head is on screen.
9. `ContentView` and `ManualSource` must not keep each other in memory.
10. "Half way back" becomes a named number. `cancel()` keeps the settings. A new question id is tested.

Every number sits in `DetectorSettings`. Each drag the reviewer named is a test, in points, through `ManualSource`.

**Not fixed, logged:** 300 points down in one slow second can read as Repeat, because the angle flattens near its limit. Rare.

**Done when:** all tests pass, no warnings, and the hold and nod rules are shorter or plainer than before.
